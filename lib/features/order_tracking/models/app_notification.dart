/// Jenis notifikasi pesanan KOMAH.
enum NotificationType {
  driverHeadingToPickup,
  tripStarted,
  driverArrived,
  orderCompleted,
  orderCreated,
}

/// Model item notifikasi aplikasi KOMAH.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.type,
    required this.orderId,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final String timeLabel;
  final NotificationType type;
  final String orderId;
  final bool isRead;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      timeLabel: timeLabel,
      type: type,
      orderId: orderId,
      isRead: isRead ?? this.isRead,
    );
  }
}
