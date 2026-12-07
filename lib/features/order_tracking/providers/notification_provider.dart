import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../models/order.dart';

/// Layer interaksi untuk daftar notifikasi pesanan (Layar 15).
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({
    List<AppNotification>? initialItems,
    bool? showEmpty,
  }) : _items = List<AppNotification>.from(
          (showEmpty ?? OrderTrackingDummyData.showEmpty)
              ? const <AppNotification>[]
              : (initialItems ?? OrderTrackingDummyData.notifications()),
        );

  final List<AppNotification> _items;

  List<AppNotification> get items => List<AppNotification>.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;

  /// Menandai notifikasi sebagai sudah dibaca.
  void markAsRead(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1 || _items[index].isRead) return;
    _items[index] = _items[index].copyWith(isRead: true);
    notifyListeners();
  }
}
