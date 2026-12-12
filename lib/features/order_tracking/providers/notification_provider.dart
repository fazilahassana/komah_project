import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
import '../../campus_spots/models/fare_estimate.dart';
import '../models/app_notification.dart';
import '../models/order.dart';

/// Layer interaksi untuk daftar notifikasi pesanan (Layar 15).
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

  List<AppNotification> get items => List<AppNotification>.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  bool get isLoading => _isLoading;
  bool get hasUnread => _items.any((item) => !item.isRead);

  /// Mengambil notifikasi dari backend MySQL (fallback ke data lokal bila offline).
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
      // Tetap gunakan notifikasi lokal saat backend tidak aktif.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menambahkan notifikasi masuk dari FCM ke bagian atas daftar (Layar 15).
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

  /// Notifikasi Modul 2 (Lokasi & Estimasi Tarif): pemberitahuan estimasi tarif berubah.
  AppNotification addFareEstimateChanged({
    required String pickup,
    required String destination,
    required int oldFare,
    required int newFare,
    required double distanceKm,
    String service = 'Antar Orang',
  }) {
    final now = DateTime.now();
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
      // Tetap tersimpan di daftar lokal saat server offline.
    }
  }

  /// Menandai notifikasi sebagai sudah dibaca.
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
      // Abaikan jika backend tidak terjangkau.
    }
  }

  /// Tambah notifikasi baru di urutan teratas.
  void add(AppNotification notification) {
    _items.insert(0, notification);
    notifyListeners();
  }

  /// Notifikasi "pesanan dibuat" (dipanggil Modul Pemesanan).
  void addOrderCreated({
    required String orderId,
    required String orderNumber,
    required String service,
  }) {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    add(AppNotification(
      id: 'created-$orderId-${now.microsecondsSinceEpoch}',
      title: 'Pesanan berhasil dibuat',
      body: '$service $orderNumber sedang mencari driver.',
      timeLabel: '$hh.$mm',
      type: NotificationType.orderCreated,
      orderId: orderId,
    ));
  }
}
