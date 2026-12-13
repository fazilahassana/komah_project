import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/services/api_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../routes/app_routes.dart';
import 'order_notification_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Pesan background diterima: ${message.messageId}');
  debugPrint('Data: ${message.data}');
  final title = message.notification?.title ??
      (message.data['title'] as String?) ??
      'Notifikasi baru KOMAH';
  final body = message.notification?.body ??
      (message.data['body'] as String?) ??
      'Ada pembaruan untuk pesanan kamu.';
  final type = (message.data['type'] as String?) ?? 'driverHeadingToPickup';
  final orderId =
      ((message.data['orderId'] ?? message.data['itemId']) as String?) ??
          (type == 'fareEstimateChanged' ? '' : '#KM-02418');
  final sourceModule =
      (message.data['modul_asal'] ?? message.data['sourceModule']) as String? ??
          (type == 'fareEstimateChanged'
              ? 'modul_2'
              : (type.startsWith('payment') || type.startsWith('pembayaran'))
                  ? 'modul_4'
                  : (type == 'driver_found' || type == 'driverFound')
                      ? 'modul_3'
                      : 'modul_1');
  final id = (message.data['notifId'] as String?) ??
      message.messageId ??
      'fcm-${DateTime.now().millisecondsSinceEpoch}';
  try {
    await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/notifications'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'id': id,
            'userId': 'all',
            'sourceModule': sourceModule,
            'modul_asal': sourceModule,
            'title': title,
            'body': body,
            'timeLabel': 'Baru saja',
            'type': type,
            'orderId': orderId,
          }),
        )
        .timeout(const Duration(seconds: 4));
  } catch (_) {
  }
}

class NotificationService {
  NotificationService(
    this.navigatorKey, {
    this.onMessageReceived,
    this.onOrderSelected,
    this.onCampusSpotPayload,
  });

  static const String fareUpdatesTopic = 'komah_fare_updates';
  static const String driverFoundTopic = 'komah_driver_found';
  static const String orderUpdatesTopic = 'komah_order_updates';
  static const String paymentUpdatesTopic = 'komah_payment_updates';
  static const MethodChannel _soundChannel = MethodChannel(
    'com.example.komah_project/notification_sound',
  );

  final GlobalKey<NavigatorState> navigatorKey;
  final void Function(RemoteMessage message)? onMessageReceived;
  final void Function(String orderId)? onOrderSelected;
  final void Function(Map<String, dynamic> data)? onCampusSpotPayload;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  final ValueNotifier<String?> installationId = ValueNotifier<String?>(null);

  final ValueNotifier<AuthorizationStatus?> authorizationStatus =
      ValueNotifier<AuthorizationStatus?>(null);

  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;
  RemoteMessage? _pendingInitialMessage;
  Map<String, dynamic>? _pendingNativeTapPayload;
  OverlayEntry? _activeBannerEntry;
  Timer? _bannerTimer;
  bool _initialized = false;
  String? _lastDriverFoundSignature;
  DateTime? _lastDriverFoundAt;
  final Set<String> _receivedFcmIds = <String>{};
  String? _lastPaymentSignature;
  DateTime? _lastPaymentAt;

  bool get hasPendingInitialMessage =>
      _pendingInitialMessage != null || _pendingNativeTapPayload != null;

  void consumePendingInitialMessage() {
    final pending = _pendingInitialMessage;
    if (pending != null) {
      _pendingInitialMessage = null;
      _handleMessageTap(pending);
      return;
    }
    final pendingPayload = _pendingNativeTapPayload;
    if (pendingPayload != null) {
      _pendingNativeTapPayload = null;
      _handlePayloadTap(pendingPayload);
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _initialized = true;

    try {
      _soundChannel.setMethodCallHandler(_handleNativeMethodCall);
      await _requestPermission();
      _listenRegistration();
      await _messaging.register();
      await _subscribeDefaultTopics();
      _listenMessages();
      await _handleInitialMessage();
      await _checkPendingNativeTap();
    } catch (e) {
      debugPrint('Inisialisasi FCM gagal: $e');
    }
  }

  Future<void> _subscribeDefaultTopics() async {
    for (final topic in const [
      fareUpdatesTopic,
      driverFoundTopic,
      orderUpdatesTopic,
      paymentUpdatesTopic,
    ]) {
      try {
        await _messaging.subscribeToTopic(topic);
        debugPrint('Terdaftar topik FCM: $topic');
      } catch (e) {
        debugPrint('Gagal daftar topik FCM ($topic): $e');
      }
    }
  }

  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    authorizationStatus.value = settings.authorizationStatus;
    debugPrint('Status izin: ${settings.authorizationStatus}');
  }

  void _listenRegistration() {
    _registrationSubscription?.cancel();
    _registrationSubscription = _messaging.onRegistered.listen(
      (String id) {
        installationId.value = id;
        debugPrint('Firebase Installation ID: $id');
      },
      onError: (Object error) {
        debugPrint('Gagal registrasi ke FCM: $error');
      },
    );
  }

  void _listenMessages() {
    _messageSubscription?.cancel();
    _messageSubscription = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Pesan foreground: ${message.messageId}');
      debugPrint('Data pesan: ${message.data}');
      _recordReceivedFcm(message);
      onMessageReceived?.call(message);
      unawaited(_handleForegroundMessage(message));
    });

    _openedAppSubscription?.cancel();
    _openedAppSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _recordReceivedFcm(message);
      onMessageReceived?.call(message);
      _handleMessageTap(message);
    });
  }

  void _recordReceivedFcm(RemoteMessage message) {
    final notifId = message.data['notifId']?.toString().trim();
    if (notifId != null && notifId.isNotEmpty) {
      _receivedFcmIds.add(notifId);
    }
    final msgId = message.messageId?.trim();
    if (msgId != null && msgId.isNotEmpty) {
      _receivedFcmIds.add(msgId);
    }
  }

  bool _isModul1OrderMessage(Map<String, dynamic> data, String? type) {
    final source =
        (data['modul_asal'] ?? data['sourceModule'])?.toString().trim();
    if (source == 'modul_1') return true;
    return type == 'orderCreated' ||
        type == 'order_created' ||
        type == 'created' ||
        type == 'orderCancelled' ||
        type == 'order_cancelled' ||
        type == 'cancelled' ||
        type == 'orderDriverFound' ||
        type == 'orderStatusChanged' ||
        type == 'order_status_changed' ||
        type == 'pesanan';
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final type = message.data['type']?.toString();
    if (_isDriverFoundType(type)) {
      final orderId = (message.data['orderId'] ?? message.data['itemId'] ?? '').toString();
      final driverId = (message.data['driverId'] ?? '').toString();
      final sig = '$orderId|$driverId';
      final now = DateTime.now();
      if (_lastDriverFoundSignature == sig &&
          _lastDriverFoundAt != null &&
          now.difference(_lastDriverFoundAt!).inSeconds < 5) {
        return;
      }
      _lastDriverFoundSignature = sig;
      _lastDriverFoundAt = now;
      await _showNativeSystemNotification(message);
      return;
    }
    if (_isPaymentType(type)) {
      final orderId =
          (message.data['orderId'] ?? message.data['itemId'] ?? '').toString();
      final payStatus = (message.data['paymentStatus'] ?? type ?? '').toString();
      final method = (message.data['method'] ?? '').toString();
      final sig = '$orderId|$payStatus|$method';
      final now = DateTime.now();
      if (_lastPaymentSignature == sig &&
          _lastPaymentAt != null &&
          now.difference(_lastPaymentAt!).inSeconds < 5) {
        return;
      }
      _lastPaymentSignature = sig;
      _lastPaymentAt = now;
      await _showNativeSystemNotification(message);
      return;
    }
    if (_isModul1OrderMessage(message.data, type)) {
      final title = message.notification?.title ??
          (message.data['title'] as String?) ??
          'Pembaruan Pesanan KOMah';
      final body =
          message.notification?.body ?? (message.data['body'] as String?) ?? '';
      final orderRef =
          (message.data['orderId'] ??
                  message.data['orderNumber'] ??
                  message.data['itemId'] ??
                  '')
              .toString();
      await OrderNotificationService.instance.showIncomingFcmOrderPopup(
        title: title,
        body: body,
        orderRef: orderRef,
        eventKey: message.data['eventKey']?.toString(),
      );
      return;
    }
    await _showNativeSystemNotification(message);
  }

  Future<void> _showNativeSystemNotification(RemoteMessage message) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final title = message.notification?.title ??
        (message.data['title'] as String?) ??
        'Notifikasi baru KOMAH';
    final body =
        message.notification?.body ?? (message.data['body'] as String?) ?? '';
    final type = message.data['type']?.toString();
    final data = <String, dynamic>{
      ...message.data,
      'title': title,
      'body': body,
    };
    try {
      await _soundChannel.invokeMethod<void>('showSystemNotification', {
        'title': title,
        'body': body,
        'data': data,
      });
    } catch (_) {
      unawaited(_playNotificationSound());
      if (!_isDriverFoundType(type) && !_isPaymentType(type)) {
        _showInAppBanner(message);
      }
    }
  }

  Future<void> _handleNativeMethodCall(MethodCall call) async {
    if (call.method != 'onNativeNotificationTap') return;
    final raw = call.arguments;
    if (raw is! Map) return;
    final payload = <String, dynamic>{};
    raw.forEach((key, value) {
      if (key != null && value != null) {
        payload[key.toString()] = value;
      }
    });
    _handlePayloadTap(payload);
  }

  Future<void> _checkPendingNativeTap() async {
    try {
      final raw = await _soundChannel.invokeMethod<dynamic>(
        'consumePendingTapPayload',
      );
      if (raw is Map && raw.isNotEmpty) {
        final payload = <String, dynamic>{};
        raw.forEach((key, value) {
          if (key != null && value != null) {
            payload[key.toString()] = value;
          }
        });
        _pendingNativeTapPayload = payload;
      }
    } catch (_) {
    }
  }

  Future<void> _playNotificationSound() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _soundChannel.invokeMethod<void>('playDefaultSound');
    } catch (_) {
    }
  }

  Future<void> _handleInitialMessage() async {
    final RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      onMessageReceived?.call(initialMessage);
      _pendingInitialMessage = initialMessage;
    }
  }

  /// Menampilkan notifikasi "Driver Ditemukan!" secara otomatis (banner in-app +
  /// popup heads-up sistem Android bersuara + pemicu endpoint FCM backend) tanpa
  /// perlu input manual di Firebase Console.
  Future<void> notifyDriverFoundAutomatically({
    BuildContext? context,
    required String orderId,
    required String orderNumber,
    required String driverId,
    required String driverName,
    required String service,
    String etaText = '3–5 menit',
    String pickup = '',
    String destination = '',
    String? title,
    String? body,
  }) async {
    final now = DateTime.now();
    final sig = '$orderId|$driverId';
    if (_lastDriverFoundSignature == sig &&
        _lastDriverFoundAt != null &&
        now.difference(_lastDriverFoundAt!).inSeconds < 3) {
      return;
    }
    _lastDriverFoundSignature = sig;
    _lastDriverFoundAt = now;

    final resolvedTitle = title ?? 'Driver Ditemukan!';
    final resolvedBody = body ??
        '$driverName menerima pesanan $service ($orderNumber) dan akan tiba dalam $etaText.';
    final payload = <String, dynamic>{
      'type': 'driver_found',
      'modul_asal': 'modul_3',
      'orderId': orderId,
      'orderNumber': orderNumber,
      'driverId': driverId,
      'driverName': driverName,
      'service': service,
      'etaText': etaText,
      if (pickup.isNotEmpty) 'pickup': pickup,
      if (destination.isNotEmpty) 'destination': destination,
    };

    // Hanya tampilkan popup notifikasi sistem Android / Firebase (tanpa banner UI
    // tambahan di dalam aplikasi KOMah) persis seperti Modul 5 (ulasan & komplain).
    unawaited(
      showLocalSystemNotification(
        title: resolvedTitle,
        body: resolvedBody,
        data: payload,
      ),
    );

    unawaited(
      _triggerBackendDriverFoundFcm(
        orderId: orderId,
        orderNumber: orderNumber,
        driverId: driverId,
        driverName: driverName,
        service: service,
        etaText: etaText,
        pickup: pickup,
        destination: destination,
      ),
    );
  }

  Future<void> _triggerBackendDriverFoundFcm({
    required String orderId,
    required String orderNumber,
    required String driverId,
    required String driverName,
    required String service,
    required String etaText,
    required String pickup,
    required String destination,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/fcm/driver-found');
      await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'orderId': orderId,
              'orderNumber': orderNumber,
              'driverId': driverId,
              'driverName': driverName,
              'service': service,
              'etaText': etaText,
              'pickup': pickup,
              'destination': destination,
            }),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {
    }
  }

  /// Menampilkan notifikasi Status Pembayaran (Modul 4) secara otomatis melalui
  /// popup heads-up sistem Android / Firebase bersuara + pemicu endpoint FCM backend
  /// (tanpa banner UI tambahan di dalam layar aplikasi KOMah).
  Future<void> notifyPaymentStatusAutomatically({
    BuildContext? context,
    required String orderId,
    required String method,
    required int amount,
    required String formattedAmount,
    String status = 'verified',
    String paymentCode = '',
    String service = 'Antar Orang',
    String pickup = '',
    String destination = '',
    String? driverName,
    String? title,
    String? body,
    bool enableRemoteFcmTrigger = true,
  }) async {
    final normalizedMethod =
        method.trim().toLowerCase() == 'cash' ? 'cash' : 'qris';
    final methodLabel = normalizedMethod == 'cash' ? 'Cash' : 'QRIS';
    final normalizedStatus = status.trim().toLowerCase();

    String type = 'payment_verified';
    String defaultTitle = 'Pembayaran Berhasil!';
    String defaultBody =
        'Pembayaran $methodLabel pesanan $orderId sebesar $formattedAmount telah dikonfirmasi (Lunas).';

    if (normalizedStatus == 'verifying') {
      type = 'payment_verifying';
      defaultTitle = 'Pembayaran Sedang Diverifikasi';
      defaultBody =
          'Pembayaran $methodLabel pesanan $orderId sebesar $formattedAmount sedang diverifikasi.';
    } else if (normalizedStatus == 'pending') {
      type = 'payment_pending';
      defaultTitle = 'Menunggu Pembayaran';
      defaultBody =
          'Selesaikan pembayaran $methodLabel pesanan $orderId sebesar $formattedAmount.';
    } else if (normalizedStatus == 'failed') {
      type = 'payment_failed';
      defaultTitle = 'Verifikasi Pembayaran Tertunda';
      defaultBody =
          'Pembayaran $methodLabel pesanan $orderId sebesar $formattedAmount belum dapat diverifikasi. Silakan coba lagi.';
    }

    final now = DateTime.now();
    final sig = '$orderId|$type|$normalizedMethod';
    if (_lastPaymentSignature == sig &&
        _lastPaymentAt != null &&
        now.difference(_lastPaymentAt!).inSeconds < 3) {
      return;
    }
    _lastPaymentSignature = sig;
    _lastPaymentAt = now;

    final resolvedTitle = title ?? defaultTitle;
    final resolvedBody = body ?? defaultBody;
    final payload = <String, dynamic>{
      'type': type,
      'paymentStatus': normalizedStatus,
      'modul_asal': 'modul_4',
      'orderId': orderId,
      'method': normalizedMethod,
      'amount': '$amount',
      'formattedAmount': formattedAmount,
      'service': service,
      if (paymentCode.isNotEmpty) 'paymentCode': paymentCode,
      if (pickup.isNotEmpty) 'pickup': pickup,
      if (destination.isNotEmpty) 'destination': destination,
      if (driverName != null && driverName.isNotEmpty) 'driverName': driverName,
    };

    unawaited(
      showLocalSystemNotification(
        title: resolvedTitle,
        body: resolvedBody,
        data: payload,
      ),
    );

    if (enableRemoteFcmTrigger) {
      unawaited(
        _triggerBackendPaymentStatusFcm(
          orderId: orderId,
          paymentCode: paymentCode,
          method: normalizedMethod,
          amount: amount,
          formattedAmount: formattedAmount,
          status: normalizedStatus,
          service: service,
          pickup: pickup,
          destination: destination,
          driverName: driverName,
        ),
      );
    }
  }

  Future<void> _triggerBackendPaymentStatusFcm({
    required String orderId,
    required String paymentCode,
    required String method,
    required int amount,
    required String formattedAmount,
    required String status,
    required String service,
    required String pickup,
    required String destination,
    String? driverName,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/fcm/payment-status');
      await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'orderId': orderId,
              'paymentCode': paymentCode,
              'method': method,
              'amount': amount,
              'formattedAmount': formattedAmount,
              'status': status,
              'service': service,
              'pickup': pickup,
              'destination': destination,
              'driverName': driverName ?? '',
            }),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {
    }
  }

  Future<bool> showLocalSystemNotification({
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      await _soundChannel.invokeMethod<void>('showSystemNotification', {
        'title': title,
        'body': body,
        'data': {
          ...data,
          'title': title,
          'body': body,
        },
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> notifyFareChangedAutomatically({
    required String notifId,
    required String title,
    required String body,
    required String pickup,
    required String destination,
    required int oldFare,
    required int newFare,
    required double distanceKm,
    required String service,
    required bool sentViaFcm,
    void Function()? onLocalPersist,
  }) async {
    Future<void> triggerLocalFallback() async {
      onLocalPersist?.call();
      final payload = <String, dynamic>{
        'notifId': notifId,
        'type': 'fareEstimateChanged',
        'modul_asal': 'modul_2',
        'pickup': pickup,
        'destination': destination,
        'oldFare': oldFare > 0 ? oldFare.toString() : '',
        'newFare': newFare.toString(),
        'distanceKm': distanceKm.toString(),
        'service': service,
      };
      final shownSystem = await showLocalSystemNotification(
        title: title,
        body: body,
        data: payload,
      );
      if (!shownSystem) {
        showLocalNotificationBanner(
          title: title,
          body: body,
          type: 'fareEstimateChanged',
          data: payload,
        );
      }
    }

    if (!sentViaFcm || kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      await triggerLocalFallback();
      return;
    }

    await Future<void>.delayed(const Duration(seconds: 4));
    if (_receivedFcmIds.contains(notifId)) return;
    await triggerLocalFallback();
  }

  bool _isDriverFoundType(String? type) {
    return type == 'driverFound' ||
        type == 'driver_found' ||
        type == 'driverDitemukan' ||
        type == 'driver_ditemukan';
  }

  bool _isPaymentType(String? type) {
    return type == 'paymentStatus' ||
        type == 'payment_status' ||
        type == 'paymentStatusChanged' ||
        type == 'payment_status_changed' ||
        type == 'paymentVerified' ||
        type == 'payment_verified' ||
        type == 'paymentSuccess' ||
        type == 'payment_success' ||
        type == 'paymentVerifying' ||
        type == 'payment_verifying' ||
        type == 'paymentPending' ||
        type == 'payment_pending' ||
        type == 'paymentFailed' ||
        type == 'payment_failed' ||
        type == 'pembayaran' ||
        type == 'pembayaran_berhasil';
  }

  bool _isFareChangeType(String? type) {
    return type == 'fareEstimateChanged' ||
        type == 'fare_estimate_changed' ||
        type == 'estimasi_tarif_berubah' ||
        type == 'fare_changed' ||
        type == 'tarif_berubah';
  }

  void _showInAppBanner(RemoteMessage message) {
    final overlayContext = navigatorKey.currentState?.overlay?.context;
    if (overlayContext == null) return;

    final title = message.notification?.title ??
        (message.data['title'] as String?) ??
        'Notifikasi baru KOMAH';
    final body =
        message.notification?.body ?? (message.data['body'] as String?) ?? '';
    final type = message.data['type'] as String?;

    _showBannerInternal(
      overlayContext: overlayContext,
      title: title,
      body: body,
      icon: _isFareChangeType(type)
          ? Icons.price_change_outlined
          : _isDriverFoundType(type)
              ? Icons.two_wheeler_rounded
              : _isPaymentType(type)
                  ? Icons.payments_outlined
                  : Icons.notifications_active_outlined,
      onTapAction: () => _handleMessageTap(message),
    );
  }

  void _dismissActiveBanner() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
    _activeBannerEntry?.remove();
    _activeBannerEntry = null;
  }

  void showLocalNotificationBanner({
    BuildContext? context,
    required String title,
    required String body,
    String? type,
    String? orderId,
    Map<String, dynamic>? data,
    bool openNotificationsOnTap = false,
  }) {
    final overlayContext =
        context ?? navigatorKey.currentState?.overlay?.context;
    if (overlayContext == null) return;
    _showBannerInternal(
      overlayContext: overlayContext,
      title: title,
      body: body,
      icon: _isFareChangeType(type)
          ? Icons.price_change_outlined
          : _isDriverFoundType(type)
              ? Icons.two_wheeler_rounded
              : _isPaymentType(type)
                  ? Icons.payments_outlined
                  : Icons.notifications_active_outlined,
      onTapAction: () {
        if (openNotificationsOnTap) {
          navigatorKey.currentState?.pushNamed(AppRoutes.notifications);
          return;
        }
        _navigateByType(
          type: type,
          orderId: orderId,
          data: data,
        );
      },
    );
  }

  void _showBannerInternal({
    required BuildContext overlayContext,
    required String title,
    required String body,
    required IconData icon,
    required VoidCallback onTapAction,
  }) {
    final overlay =
        Overlay.maybeOf(overlayContext, rootOverlay: true) ??
        navigatorKey.currentState?.overlay;
    if (overlay == null) return;

    _dismissActiveBanner();

    final bannerKey = ValueKey<String>(
      'top-notif-${DateTime.now().microsecondsSinceEpoch}',
    );
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: TweenAnimationBuilder<Offset>(
              tween: Tween<Offset>(
                begin: const Offset(0, -1),
                end: Offset.zero,
              ),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              builder: (context, offset, child) {
                return FractionalTranslation(
                  translation: offset,
                  child: child,
                );
              },
              child: Dismissible(
                key: bannerKey,
                direction: DismissDirection.up,
                onDismissed: (_) {
                  if (_activeBannerEntry == entry) {
                    _bannerTimer?.cancel();
                    _bannerTimer = null;
                    _activeBannerEntry = null;
                  }
                  entry.remove();
                },
                child: Material(
                  color: AppColors.transparent,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _dismissActiveBanner();
                      onTapAction();
                    },
                    child: Container(
                      padding: AppSpacing.summaryCardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(AppRadius.floatingBar),
                        border: Border.all(
                          color: AppColors.border,
                          width: AppSpacing.borderThin,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.floatingShadow,
                            blurRadius: AppSpacing.floatingShadowBlur,
                            offset: Offset(0, AppSpacing.floatingShadowOffsetY),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: AppSizes.pinCircleSm,
                            height: AppSizes.pinCircleSm,
                            decoration: const BoxDecoration(
                              color: AppColors.peach,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              icon,
                              color: AppColors.purpleDark,
                              size: AppSizes.iconMd,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text('KOMah', style: AppTextStyles.spotSectionHeader),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text('• Baru saja', style: AppTextStyles.notificationTime),
                                    const Spacer(),
                                    Text('Lihat', style: AppTextStyles.bannerUndo),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  title,
                                  maxLines: AppSizes.singleLine,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.cardTitle,
                                ),
                                if (body.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    body,
                                    maxLines: AppSizes.addressMaxLines,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.cardSubtitle,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    _activeBannerEntry = entry;
    void insertNow() {
      if (_activeBannerEntry != entry) return;
      overlay.insert(entry);
      _bannerTimer = Timer(const Duration(seconds: 8), _dismissActiveBanner);
    }

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => insertNow());
    } else {
      insertNow();
    }
  }

  void _handleMessageTap(RemoteMessage message) {
    final payload = <String, dynamic>{
      ...message.data,
      if (message.notification?.title != null && !message.data.containsKey('title'))
        'title': message.notification!.title,
      if (message.notification?.body != null && !message.data.containsKey('body'))
        'body': message.notification!.body,
    };
    _handlePayloadTap(payload);
  }

  void _handlePayloadTap(Map<String, dynamic> payload) {
    final String? type = payload['type']?.toString();
    final String? orderId =
        (payload['orderId'] ?? payload['itemId'])?.toString();
    _navigateByType(type: type, orderId: orderId, data: payload);
  }

  void _navigateByType({
    String? type,
    String? orderId,
    Map<String, dynamic>? data,
  }) {
    if (orderId != null && orderId.trim().isNotEmpty) {
      onOrderSelected?.call(orderId.trim());
    }

    final nav = navigatorKey.currentState;
    if (nav == null) return;

    switch (type) {
      case 'fareEstimateChanged':
      case 'fare_estimate_changed':
      case 'estimasi_tarif_berubah':
      case 'fare_changed':
      case 'tarif_berubah':
        if (data != null) {
          onCampusSpotPayload?.call(data);
        }
        nav.pushNamed(AppRoutes.fareEstimate);
      case 'campusSpot':
      case 'campus_spot':
      case 'titik_populer':
        if (data != null) {
          onCampusSpotPayload?.call(data);
        }
        nav.pushNamed(AppRoutes.campusSpots);
      case 'favoriteAddress':
      case 'favorite_address':
      case 'alamat_favorit':
        nav.pushNamed(AppRoutes.favoriteAddresses);
      case 'orderCompleted':
      case 'order_completed':
      case 'completed':
        if (data != null && _isModul1OrderMessage(data, type)) {
          final ref =
              (orderId ?? data['orderNumber']?.toString() ?? '').trim();
          unawaited(OrderNotificationService.instance.openOrderDetailByRef(ref));
        } else {
          nav.pushNamed(AppRoutes.orderCompleted);
        }
      case 'driverFound':
      case 'driver_found':
      case 'driverDitemukan':
      case 'driver_ditemukan':
        nav.pushNamed(
          AppRoutes.driverFound,
          arguments: <String, dynamic>{
            if (data != null) ...data,
            if (orderId != null && orderId.trim().isNotEmpty)
              'orderId': orderId.trim(),
          },
        );
      case 'paymentPending':
      case 'payment_pending':
      case 'paymentFailed':
      case 'payment_failed':
        nav.pushNamed(
          AppRoutes.paymentMethod,
          arguments: <String, dynamic>{
            if (data != null) ...data,
            if (orderId != null && orderId.trim().isNotEmpty)
              'orderId': orderId.trim(),
          },
        );
      case 'paymentVerifying':
      case 'payment_verifying':
        nav.pushNamed(
          AppRoutes.paymentVerification,
          arguments: <String, dynamic>{
            if (data != null) ...data,
            if (orderId != null && orderId.trim().isNotEmpty)
              'orderId': orderId.trim(),
          },
        );
      case 'paymentStatus':
      case 'payment_status':
      case 'paymentStatusChanged':
      case 'payment_status_changed':
      case 'paymentVerified':
      case 'payment_verified':
      case 'paymentSuccess':
      case 'payment_success':
      case 'pembayaran':
      case 'pembayaran_berhasil':
        final rawPayStatus =
            data?['paymentStatus']?.toString().trim().toLowerCase();
        final targetRoute = (rawPayStatus == 'pending' || rawPayStatus == 'failed')
            ? AppRoutes.paymentMethod
            : (rawPayStatus == 'verifying')
                ? AppRoutes.paymentVerification
                : AppRoutes.paymentSuccess;
        nav.pushNamed(
          targetRoute,
          arguments: <String, dynamic>{
            if (data != null) ...data,
            if (orderId != null && orderId.trim().isNotEmpty)
              'orderId': orderId.trim(),
          },
        );
      case 'orderCreated':
      case 'order_created':
      case 'created':
      case 'orderCancelled':
      case 'order_cancelled':
      case 'cancelled':
      case 'orderDriverFound':
      case 'orderStatusChanged':
      case 'order_status_changed':
      case 'pesanan':
        final ref = (orderId ?? data?['orderNumber']?.toString() ?? '').trim();
        unawaited(OrderNotificationService.instance.openOrderDetailByRef(ref));
      case 'driverHeadingToPickup':
      case 'driverArrived':
      case 'tripStarted':
      case 'tracking':
      case 'order_tracking':
        if (data != null && _isModul1OrderMessage(data, type)) {
          final ref =
              (orderId ?? data['orderNumber']?.toString() ?? '').trim();
          unawaited(OrderNotificationService.instance.openOrderDetailByRef(ref));
        } else {
          nav.pushNamed(AppRoutes.orderTracking);
        }
      case 'orderHistory':
      case 'order_history':
        nav.pushNamed(AppRoutes.orderHistory);
      case 'komplain':
      case 'complaint':
      case 'complaintStatusChanged':
        final targetComplaint =
            (data?['complaintId'] ?? data?['itemId'] ?? orderId)
                ?.toString()
                .trim();
        if (targetComplaint != null && targetComplaint.isNotEmpty) {
          nav.pushNamed(AppRoutes.complaintDetail, arguments: targetComplaint);
        } else {
          nav.pushNamed(AppRoutes.complaints);
        }
      case 'ulasan':
      case 'review':
      case 'reviewSaved':
        nav.pushNamed(AppRoutes.reviews);
      default:
        nav.pushNamed(AppRoutes.notifications);
    }
  }

  void dispose() {
    _dismissActiveBanner();
    _registrationSubscription?.cancel();
    _messageSubscription?.cancel();
    _openedAppSubscription?.cancel();
    installationId.dispose();
    authorizationStatus.dispose();
  }
}
