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
  bool get hasUnread => _items.any((item) => !item.isRead);

  /// Menandai notifikasi sebagai sudah dibaca.
  void markAsRead(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1 || _items[index].isRead) return;
    _items[index] = _items[index].copyWith(isRead: true);
    notifyListeners();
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