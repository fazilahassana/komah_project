import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../features/order_tracking/providers/notification_provider.dart';
import '../main.dart' show notificationService;
import '../features/rating_komplain/services/m5_notification_service.dart';
import '../models/order.dart';
import '../repositories/auth_repository.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';

/// Layanan Notifikasi Popup Sistem Android Bersuara + Integrasi FCM untuk Modul 1.
/// Mencakup seluruh event sesuai PRD Modul 1:
/// 1. Pesanan dibuat (FR-01)
/// 2. Pesanan dibatalkan (FR-03)
/// 3. Perubahan status pesanan: Driver Ditemukan, Driver Menuju Lokasi,
///    Sedang Diantar / Perjalanan Dimulai, hingga Selesai (FR-04 & NFR-08).
class OrderNotificationService {
  OrderNotificationService._();

  static final OrderNotificationService instance = OrderNotificationService._();

  static const String _m1ChannelId = 'komah_m1_order_popup_v1';

  static const AndroidNotificationChannel _modul1Channel =
      AndroidNotificationChannel(
    _m1ChannelId,
    'Popup Status Pesanan KOMah',
    description:
        'Notifikasi popup bersuara saat pesanan dibuat, dibatalkan, dan status pesanan berubah.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _permissionGranted = false;

  NotificationProvider? _notificationProvider;
  GlobalKey<NavigatorState>? _navigatorKey;

  /// Catat eventKey yang baru saja ditampilkan agar tidak muncul popup ganda
  /// antara pemicu lokal, polling server, dan push topik FCM.
  final Map<String, DateTime> _recentEventKeys = <String, DateTime>{};

  /// Snapshot status pesanan terakhir untuk mendeteksi perubahan status dari server (NFR-08).
  final Map<int, OrderProgress> _knownProgressById = <int, OrderProgress>{};
  String? _trackedUserId;
  bool _hasInitialSnapshot = false;
  Timer? _pollTimer;
  bool _isPolling = false;

  /// Callback opsional agar layar Detail Pesanan yang sedang terbuka ikut menyegarkan status.
  final ValueNotifier<Order?> latestUpdatedOrder = ValueNotifier<Order?>(null);

  bool get _isSupportedPlatform =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  void attach({
    required NotificationProvider notificationProvider,
    required GlobalKey<NavigatorState> navigatorKey,
  }) {
    _notificationProvider = notificationProvider;
    _navigatorKey = navigatorKey;
  }

  Future<void> initialize() async {
    if (_initialized || !_isSupportedPlatform) return;

    try {
      final ok = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          ),
        ),
        onDidReceiveNotificationResponse: (details) {
          handlePayloadTap(details.payload ?? '');
        },
      );
      if (ok != true) return;

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.createNotificationChannel(_modul1Channel);
      }

      _initialized = true;
      await requestPermission();
    } on PlatformException catch (e) {
      debugPrint('Inisialisasi OrderNotificationService gagal: $e');
    } on MissingPluginException catch (e) {
      debugPrint('Plugin notifikasi lokal Modul 1 tidak tersedia: $e');
    } on UnsupportedError catch (e) {
      debugPrint('Platform tidak mendukung notifikasi lokal Modul 1: $e');
    }
  }

  Future<bool> requestPermission() async {
    if (!_initialized) return false;
    try {
      bool? granted;
      if (kIsWeb) {
        final webPlugin = _plugin.resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin>();
        if (webPlugin == null) return false;
        granted =
            webPlugin.permissionStatus == WebNotificationPermission.granted
                ? true
                : await webPlugin.requestNotificationsPermission();
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        granted = await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        granted = await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }
      _permissionGranted = granted ?? true;
      return _permissionGranted;
    } catch (_) {
      return false;
    }
  }

  /// Router saat popup notifikasi lokal ditekan (mendukung Modul 1 & meneruskan Modul 5).
  bool handlePayloadTap(String payload) {
    if (M5NotificationService.instance.handlePayloadTap(payload)) {
      return true;
    }

    if (payload.startsWith('order:')) {
      final orderRef = payload.substring('order:'.length).trim();
      unawaited(openOrderDetailByRef(orderRef));
      return true;
    }
    return false;
  }

  /// Buka layar Detail Pesanan (Modul 1) berdasarkan ID numerik atau nomor pesanan (#KMH...).
  Future<void> openOrderDetailByRef(String? orderRef) async {
    final nav = _navigatorKey?.currentState;
    if (nav == null) return;

    final cleaned = (orderRef ?? '').trim();
    final repo = OrderRepository();

    Order? match = _findOrderInList(repo.orders, cleaned);
    if (match == null) {
      try {
        await repo.loadOrders();
      } catch (_) {}
      match = _findOrderInList(repo.orders, cleaned);
    }

    if (match != null) {
      nav.pushNamed(AppRoutes.orderDetail, arguments: match);
      return;
    }

    // Fallback bila ID tidak ditemukan atau tidak dikirim: buka daftar Pesanan Modul 1.
    nav.pushNamed(AppRoutes.orders);
  }

  Order? _findOrderInList(List<Order> orders, String ref) {
    if (orders.isEmpty) return null;
    if (ref.isEmpty) return orders.first;
    final lower = ref.toLowerCase();
    for (final o in orders) {
      if ('${o.id}' == ref) return o;
      if ((o.orderNumber ?? '').trim().toLowerCase() == lower) return o;
    }
    return null;
  }

  /// Tandai & cek apakah event pesanan yang sama baru saja ditampilkan (mencegah duplikasi dengan FCM).
  bool markEventIfFresh(String? eventKey) {
    if (eventKey == null || eventKey.trim().isEmpty) return true;
    final now = DateTime.now();
    _recentEventKeys.removeWhere(
      (_, ts) => now.difference(ts).inSeconds > 15,
    );
    final prev = _recentEventKeys[eventKey];
    if (prev != null && now.difference(prev).inSeconds <= 15) {
      return false;
    }
    _recentEventKeys[eventKey] = now;
    return true;
  }

  void _recordSnapshot(Order order) {
    if (order.id != null) {
      _knownProgressById[order.id!] = order.progress;
    }
  }

  /// 1. Event PRD Modul 1: Pesanan Berhasil Dibuat (FR-01).
  Future<void> notifyOrderCreated(Order order) async {
    _recordSnapshot(order);
    final orderIdStr = '${order.id ?? ''}';
    final orderNum = order.orderNumber ?? '-';
    final eventKey = '${order.id}:created:waiting';

    final created = _notificationProvider?.addOrderCreated(
      orderId: orderIdStr,
      orderNumber: orderNum,
      service: order.service,
    );

    if (!markEventIfFresh(eventKey)) return;

    // Jika backend sudah mengirim push FCM asli via Firebase Admin SDK, biarkan FCM yang menampilkan popup.
    if (order.fcmSent) return;

    await _showSystemHeadsUpWithSound(
      id: 10000 + ((order.id ?? 1) % 9000),
      title: created?.title ?? 'Pesanan berhasil dibuat',
      body: created?.body ?? '${order.service} $orderNum sedang mencari driver.',
      payload: 'order:$orderIdStr',
    );
  }

  /// 2. Event PRD Modul 1: Pesanan Dibatalkan (FR-03).
  Future<void> notifyOrderCancelled(Order order) async {
    _recordSnapshot(order);
    final orderIdStr = '${order.id ?? ''}';
    final orderNum = order.orderNumber ?? '-';
    final eventKey = '${order.id}:cancelled:cancelled';

    final cancelled = _notificationProvider?.addOrderCancelled(
      orderId: orderIdStr,
      orderNumber: orderNum,
      service: order.service,
    );

    if (!markEventIfFresh(eventKey)) return;
    if (order.fcmSent) return;

    await _showSystemHeadsUpWithSound(
      id: 20000 + ((order.id ?? 1) % 9000),
      title: cancelled?.title ?? 'Pesanan dibatalkan',
      body: cancelled?.body ?? '${order.service} $orderNum berhasil dibatalkan.',
      payload: 'order:$orderIdStr',
    );
  }

  /// 3. Event PRD Modul 1: Perubahan Status Pesanan (FR-04).
  /// Mencakup Driver Ditemukan, Driver Menuju Lokasi, Perjalanan Dimulai, hingga Pesanan Selesai.
  Future<void> notifyOrderStatusChanged(Order order) async {
    _recordSnapshot(order);
    if (order.progress == OrderProgress.waiting) return;
    if (order.progress == OrderProgress.cancelled) {
      await notifyOrderCancelled(order);
      return;
    }

    final orderIdStr = '${order.id ?? ''}';
    final apiStatus = _apiStatusName(order.progress);
    final eventKey = '${order.id}:status_changed:$apiStatus';

    final meta = _statusMetaFor(order);
    _notificationProvider?.addOrderStatusChanged(
      orderId: orderIdStr,
      title: meta.title,
      body: meta.body,
      typeRaw: meta.typeRaw,
    );

    if (!markEventIfFresh(eventKey)) return;
    if (order.fcmSent) return;

    await _showSystemHeadsUpWithSound(
      id: 30000 + (((order.id ?? 1) * 10 + order.progress.index) % 9000),
      title: meta.title,
      body: meta.body,
      payload: 'order:$orderIdStr',
    );
  }

  /// Tampilkan popup sistem Android bersuara saat pesan FCM Modul 1 masuk di foreground
  /// (misalnya dikirim dari Firebase Console atau dari topik FCM `komah_order_updates`).
  Future<void> showIncomingFcmOrderPopup({
    required String title,
    required String body,
    required String orderRef,
    String? eventKey,
  }) async {
    if (!markEventIfFresh(eventKey)) return;
    await _showSystemHeadsUpWithSound(
      id: 40000 + (DateTime.now().millisecondsSinceEpoch % 9000),
      title: title,
      body: body,
      payload: 'order:$orderRef',
    );
  }

  /// Polling ringan setiap 5 detik (sesuai NFR-08 <= 10 detik) agar jika status pesanan
  /// diubah lewat database/server/endpoint demo, popup notifikasi otomatis muncul di HP.
  void startOrderStatusPolling({
    Duration interval = const Duration(seconds: 5),
  }) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(interval, (_) {
      unawaited(_pollOrdersFromServer());
    });
  }

  void stopOrderStatusPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _pollOrdersFromServer() async {
    if (_isPolling) return;
    final currentUser = AuthRepository.instance.currentUser?.identifier;
    if (currentUser == null || currentUser.trim().isEmpty) return;

    if (_trackedUserId != currentUser) {
      _trackedUserId = currentUser;
      _knownProgressById.clear();
      _hasInitialSnapshot = false;
    }

    _isPolling = true;
    try {
      final repo = OrderRepository();
      await repo.loadOrders();
      final orders = repo.orders;

      if (!_hasInitialSnapshot) {
        for (final o in orders) {
          if (o.id != null) {
            _knownProgressById[o.id!] = o.progress;
          }
        }
        _hasInitialSnapshot = true;
        return;
      }

      for (final o in orders) {
        final id = o.id;
        if (id == null) continue;
        final prev = _knownProgressById[id];
        _knownProgressById[id] = o.progress;
        if (prev != null && prev != o.progress) {
          latestUpdatedOrder.value = o;
          // Tahap `driverFound` ditangani oleh notifikasi Modul 3, Modul 1 menangani tahap lainnya.
          if (o.progress != OrderProgress.driverFound) {
            await notifyOrderStatusChanged(o);
          }
        }
      }
    } catch (_) {
    } finally {
      _isPolling = false;
    }
  }

  ({String title, String body, String typeRaw}) _statusMetaFor(Order order) {
    final num = order.orderNumber ?? '#KMH-${order.id ?? 0}';
    switch (order.progress) {
      case OrderProgress.driverFound:
        return (
          title: 'Driver ditemukan',
          body: 'Driver telah menerima pesanan $num (${order.service}).',
          typeRaw: 'orderDriverFound',
        );
      case OrderProgress.driverOnTheWay:
        return (
          title: 'Driver menuju lokasi jemput',
          body: 'Driver pesanan $num sedang bergerak ke ${order.pickup}.',
          typeRaw: 'driverHeadingToPickup',
        );
      case OrderProgress.inProgress:
        return (
          title: 'Perjalanan dimulai',
          body:
              '${order.service} $num sedang diantar menuju ${order.destination}.',
          typeRaw: 'tripStarted',
        );
      case OrderProgress.done:
        return (
          title: 'Pesanan selesai',
          body: '${order.service} $num sudah selesai. Terima kasih!',
          typeRaw: 'orderCompleted',
        );
      case OrderProgress.cancelled:
        return (
          title: 'Pesanan dibatalkan',
          body: '${order.service} $num berhasil dibatalkan.',
          typeRaw: 'orderCancelled',
        );
      case OrderProgress.waiting:
        return (
          title: 'Pesanan berhasil dibuat',
          body: '${order.service} $num sedang mencari driver.',
          typeRaw: 'orderCreated',
        );
    }
  }

  String _apiStatusName(OrderProgress progress) {
    switch (progress) {
      case OrderProgress.waiting:
        return 'waiting';
      case OrderProgress.driverFound:
        return 'driver_found';
      case OrderProgress.driverOnTheWay:
        return 'driver_on_the_way';
      case OrderProgress.inProgress:
        return 'in_progress';
      case OrderProgress.done:
        return 'done';
      case OrderProgress.cancelled:
        return 'cancelled';
    }
  }

  Future<void> _showSystemHeadsUpWithSound({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    // Android: pakai jalur notifikasi native yang sama dengan modul lain,
    // supaya muncul di bar atas & panel notifikasi HP.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final ref =
          payload.startsWith('order:') ? payload.substring('order:'.length) : payload;
      await notificationService.showLocalSystemNotification(
        title: title,
        body: body,
        data: <String, dynamic>{
          'type': 'orderCreated',
          'modul_asal': 'modul_1',
          'sourceModule': 'modul_1',
          'orderId': ref,
        },
      );
      return;
    }

    if (!_initialized) await initialize();

    try {
      await SystemSound.play(SystemSoundType.alert);
      await HapticFeedback.mediumImpact();
    } catch (_) {}

    if (!_initialized) return;
    if (!_permissionGranted) await requestPermission();

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: payload,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _m1ChannelId,
            'Popup Status Pesanan KOMah',
            channelDescription:
                'Notifikasi popup bersuara saat pesanan dibuat, dibatalkan, dan status pesanan berubah.',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            visibility: NotificationVisibility.public,
            ticker: 'Notifikasi Pesanan KOMah',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
          web: WebNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('Gagal menampilkan popup notifikasi Modul 1: $e');
    }
  }
}