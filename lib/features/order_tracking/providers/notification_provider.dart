import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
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
}
