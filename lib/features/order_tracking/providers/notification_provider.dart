import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
import '../../campus_spots/models/fare_estimate.dart';
import '../models/app_notification.dart';
import '../models/order.dart';

class NotificationProvider extends ChangeNotifier {
  NotificationProvider({
    List<AppNotification>? initialItems,
    bool? showEmpty,
    this.enableApi = true,
  }) : _items = List<AppNotification>.from(
          (showEmpty ?? OrderTrackingDummyData.showEmpty)
              ? const <AppNotification>[]
              : (initialItems ?? OrderTrackingDummyData.notifications()),
        );

  final bool enableApi;
  static const Duration _timeout = Duration(seconds: 4);

  final List<AppNotification> _items;
  bool _isLoading = false;
  String? _lastFareSignature;
  DateTime? _lastFareAt;
  String? _lastDriverFoundSignature;
  DateTime? _lastDriverFoundAt;
  String? _lastPaymentSignature;
  DateTime? _lastPaymentAt;

  List<AppNotification> get items => List<AppNotification>.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  bool get isLoading => _isLoading;
  bool get hasUnread => _items.any((item) => !item.isRead);

  Future<void> loadNotifications() async {
    if (!enableApi || OrderTrackingDummyData.showEmpty) return;
    _isLoading = true;
    notifyListeners();
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/notifications').replace(
        queryParameters: {'userId': ApiConfig.currentUserId},
      );
      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as List<dynamic>;
        _items
          ..clear()
          ..addAll(
            decoded.map((e) => AppNotification.fromJson(e as Map<String, dynamic>)),
          );
      }
    } catch (_) {
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void addIncomingNotification({
    required String id,
    required String title,
    required String body,
    String typeRaw = 'driverHeadingToPickup',
    String orderId = '#KM-02418',
    String timeLabel = 'Baru saja',
    String? sourceModule,
  }) {
    if (_items.any((item) => item.id == id)) return;
    final parsedType = AppNotification.parseType(typeRaw);
    final resolvedModule = (sourceModule != null && sourceModule.trim().isNotEmpty)
        ? sourceModule.trim()
        : (parsedType == NotificationType.fareEstimateChanged
            ? 'modul_2'
            : parsedType == NotificationType.driverFound
                ? 'modul_3'
                : parsedType == NotificationType.paymentStatus
                    ? 'modul_4'
                    : 'modul_1');
    final created = AppNotification(
      id: id,
      title: title,
      body: body,
      timeLabel: timeLabel,
      type: parsedType,
      orderId: orderId,
      sourceModule: resolvedModule,
      isRead: false,
    );
    _items.insert(0, created);
    notifyListeners();
    if (enableApi) {
      unawaited(_saveIncomingRemote(created, typeRaw));
    }
  }

  AppNotification addFareEstimateChanged({
    required String pickup,
    required String destination,
    required int oldFare,
    required int newFare,
    required double distanceKm,
    String service = 'Antar Orang',
  }) {
    final now = DateTime.now();
    final signature = '$pickup|$destination|$oldFare|$newFare|$service';
    if (_lastFareSignature == signature &&
        _lastFareAt != null &&
        now.difference(_lastFareAt!).inSeconds < 3 &&
        _items.isNotEmpty) {
      return _items.first;
    }
    _lastFareSignature = signature;
    _lastFareAt = now;

    final distanceLabel = distanceKm.toStringAsFixed(1).replaceAll('.', ',');
    final created = AppNotification(
      id: 'fare-${now.microsecondsSinceEpoch}',
      title: 'Estimasi tarif berubah',
      body:
          'Rute $pickup → $destination ($distanceLabel km): tarif $service berubah dari ${FareEstimator.formatRupiah(oldFare)} menjadi ${FareEstimator.formatRupiah(newFare)}.',
      timeLabel: 'Baru saja',
      type: NotificationType.fareEstimateChanged,
      orderId: '',
      sourceModule: 'modul_2',
      isRead: false,
    );
    _items.insert(0, created);
    notifyListeners();
    if (enableApi) {
      unawaited(_saveIncomingRemote(created, 'fareEstimateChanged'));
    }
    return created;
  }

  Future<void> _saveIncomingRemote(AppNotification item, String typeRaw) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/notifications');
      await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'id': item.id,
              'userId': ApiConfig.currentUserId,
              'sourceModule': item.sourceModule,
              'modul_asal': item.sourceModule,
              'title': item.title,
              'body': item.body,
              'timeLabel': item.timeLabel,
              'type': typeRaw,
              'orderId': item.orderId,
            }),
          )
          .timeout(_timeout);
    } catch (_) {
    }
  }

  void markAllAsRead() {
    var changed = false;
    for (var i = 0; i < _items.length; i++) {
      if (!_items[i].isRead) {
        _items[i] = _items[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (!changed) return;
    notifyListeners();
    if (enableApi) {
      unawaited(_markAllAsReadRemote());
    }
  }

  Future<void> _markAllAsReadRemote() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/notifications/read-all')
          .replace(queryParameters: {'userId': ApiConfig.currentUserId});
      await http.patch(uri).timeout(_timeout);
    } catch (_) {
    }
  }

  void markAsRead(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1 || _items[index].isRead) return;
    _items[index] = _items[index].copyWith(isRead: true);
    notifyListeners();
    if (enableApi) {
      unawaited(_markAsReadRemote(id));
    }
  }

  Future<void> _markAsReadRemote(String id) async {
    try {
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/notifications/${Uri.encodeComponent(id)}/read',
      );
      await http.patch(uri).timeout(_timeout);
    } catch (_) {
    }
  }

  void add(AppNotification notification) {
    _items.insert(0, notification);
    notifyListeners();
  }

  AppNotification addOrderCreated({
    required String orderId,
    required String orderNumber,
    required String service,
  }) {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final created = AppNotification(
      id: 'created-$orderId-${now.microsecondsSinceEpoch}',
      title: 'Pesanan berhasil dibuat',
      body: '$service $orderNumber sedang mencari driver.',
      timeLabel: '$hh.$mm',
      type: NotificationType.orderCreated,
      orderId: orderId,
      sourceModule: 'modul_1',
      isRead: false,
    );
    _items.insert(0, created);
    notifyListeners();
    if (enableApi) {
      unawaited(_saveIncomingRemote(created, 'orderCreated'));
    }
    return created;
  }
  AppNotification _orderEvent({
    required String prefix,
    required String title,
    required String body,
    required String orderId,
    String typeRaw = 'orderCreated',
  }) {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final n = AppNotification(
      id: '$prefix-$orderId-${now.microsecondsSinceEpoch}',
      title: title,
      body: body,
      timeLabel: '$hh.$mm',
      type: NotificationType.orderCreated, // tap -> buka detail pesanan Modul 1
      orderId: orderId,
      sourceModule: 'modul_1',
      isRead: false,
    );
    add(n);
    if (enableApi) {
      unawaited(_saveIncomingRemote(n, typeRaw));
    }
    return n;
  }

  AppNotification addOrderCancelled({
    required String orderId,
    required String orderNumber,
    required String service,
  }) =>
      _orderEvent(
        prefix: 'cancelled',
        title: 'Pesanan dibatalkan',
        body: '$service $orderNumber berhasil dibatalkan.',
        orderId: orderId,
        typeRaw: 'orderCancelled',
      );

  AppNotification addDriverFound({
    required String orderId,
    required String orderNumber,
    required String driverName,
    required String service,
    String etaText = '3–5 menit',
  }) {
    final now = DateTime.now();
    final signature = '$orderId|$driverName';
    if (_lastDriverFoundSignature == signature &&
        _lastDriverFoundAt != null &&
        now.difference(_lastDriverFoundAt!).inSeconds < 5 &&
        _items.isNotEmpty) {
      return _items.first;
    }
    _lastDriverFoundSignature = signature;
    _lastDriverFoundAt = now;

    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final created = AppNotification(
      id: 'driver-found-$orderId-${now.microsecondsSinceEpoch}',
      title: 'Driver Ditemukan!',
      body:
          '$driverName menerima pesanan $service ($orderNumber) dan akan tiba dalam $etaText.',
      timeLabel: '$hh.$mm',
      type: NotificationType.driverFound,
      orderId: orderId,
      sourceModule: 'modul_3',
      isRead: false,
    );
    _items.insert(0, created);
    notifyListeners();
    if (enableApi) {
      unawaited(_saveIncomingRemote(created, 'driver_found'));
    }
    return created;
  }

  AppNotification addOrderFinished({
    required String orderId,
    required String orderNumber,
    required String service,
  }) =>
      _orderEvent(
        prefix: 'finished',
        title: 'Pesanan selesai',
        body: '$service $orderNumber sudah selesai. Terima kasih!',
        orderId: orderId,
        typeRaw: 'orderCompleted',
      );

  AppNotification addOrderStatusChanged({
    required String orderId,
    required String title,
    required String body,
    String typeRaw = 'orderStatusChanged',
  }) =>
      _orderEvent(
        prefix: 'status',
        title: title,
        body: body,
        orderId: orderId,
        typeRaw: typeRaw,
      );

  AppNotification addPaymentStatus({
    required String orderId,
    required String formattedAmount,
    required String methodLabel,
    String status = 'verified',
  }) {
    final normalizedStatus = status.trim().toLowerCase();
    final now = DateTime.now();
    final signature = '$orderId|$normalizedStatus|$methodLabel';
    if (_lastPaymentSignature == signature &&
        _lastPaymentAt != null &&
        now.difference(_lastPaymentAt!).inSeconds < 5 &&
        _items.isNotEmpty) {
      return _items.first;
    }
    _lastPaymentSignature = signature;
    _lastPaymentAt = now;

    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');

    String title = 'Pembayaran Berhasil!';
    String body =
        'Pembayaran $methodLabel pesanan $orderId sebesar $formattedAmount telah dikonfirmasi (Lunas).';
    String typeRaw = 'payment_verified';

    if (normalizedStatus == 'verifying') {
      title = 'Pembayaran Sedang Diverifikasi';
      body =
          'Pembayaran $methodLabel pesanan $orderId sebesar $formattedAmount sedang diverifikasi.';
      typeRaw = 'payment_verifying';
    } else if (normalizedStatus == 'pending') {
      title = 'Menunggu Pembayaran';
      body =
          'Selesaikan pembayaran $methodLabel pesanan $orderId sebesar $formattedAmount.';
      typeRaw = 'payment_pending';
    } else if (normalizedStatus == 'failed') {
      title = 'Verifikasi Pembayaran Tertunda';
      body =
          'Pembayaran $methodLabel pesanan $orderId sebesar $formattedAmount belum dapat diverifikasi. Silakan coba lagi.';
      typeRaw = 'payment_failed';
    }

    final created = AppNotification(
      id: 'payment-$orderId-$normalizedStatus-${now.microsecondsSinceEpoch}',
      title: title,
      body: body,
      timeLabel: '$hh.$mm',
      type: NotificationType.paymentStatus,
      orderId: orderId,
      sourceModule: 'modul_4',
      isRead: false,
    );
    _items.insert(0, created);
    notifyListeners();
    if (enableApi) {
      unawaited(_saveIncomingRemote(created, typeRaw));
    }
    return created;
  }

  AppNotification addPaymentSuccess({
    required String orderId,
    required String formattedAmount,
    required String methodLabel,
  }) =>
      addPaymentStatus(
        orderId: orderId,
        formattedAmount: formattedAmount,
        methodLabel: methodLabel,
        status: 'verified',
      );
}
