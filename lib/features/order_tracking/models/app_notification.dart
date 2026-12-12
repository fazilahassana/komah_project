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

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      timeLabel: (json['timeLabel'] as String?) ?? '',
      type: parseType((json['type'] as String?) ?? ''),
      orderId: (json['orderId'] as String?) ?? '',
      isRead: json['isRead'] == true || json['isRead'] == 1,
    );
  }

  static NotificationType parseType(String raw) {
    switch (raw) {
      case 'tripStarted':
        return NotificationType.tripStarted;
      case 'driverArrived':
        return NotificationType.driverArrived;
      case 'orderCompleted':
      case 'order_completed':
      case 'completed':
        return NotificationType.orderCompleted;
      case 'orderCreated':
        return NotificationType.orderCreated;
      case 'driverHeadingToPickup':
      case 'driverOnTheWay':
      default:
        return NotificationType.driverHeadingToPickup;
    }
  }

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
