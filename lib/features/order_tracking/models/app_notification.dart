enum NotificationType {
  driverFound,
  driverHeadingToPickup,
  tripStarted,
  driverArrived,
  orderCompleted,
  orderCreated,
  fareEstimateChanged,
  paymentStatus,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.type,
    required this.orderId,
    this.sourceModule = 'modul_1',
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final String timeLabel;
  final NotificationType type;
  final String orderId;
  final String sourceModule;
  final bool isRead;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final parsedType = parseType((json['type'] as String?) ?? '');
    final rawModule =
        (json['sourceModule'] as String?) ?? (json['modul_asal'] as String?);
    final resolvedModule = (rawModule != null && rawModule.trim().isNotEmpty)
        ? rawModule.trim()
        : (parsedType == NotificationType.fareEstimateChanged
            ? 'modul_2'
            : parsedType == NotificationType.driverFound
                ? 'modul_3'
                : parsedType == NotificationType.paymentStatus
                    ? 'modul_4'
                    : 'modul_1');
    return AppNotification(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      timeLabel: (json['timeLabel'] as String?) ?? '',
      type: parsedType,
      orderId: (json['orderId'] as String?) ?? '',
      sourceModule: resolvedModule,
      isRead: json['isRead'] == true || json['isRead'] == 1,
    );
  }

  static NotificationType parseType(String raw) {
    switch (raw) {
      case 'driverFound':
      case 'driver_found':
      case 'driverDitemukan':
      case 'driver_ditemukan':
        return NotificationType.driverFound;
      case 'tripStarted':
        return NotificationType.tripStarted;
      case 'driverArrived':
        return NotificationType.driverArrived;
      case 'orderCompleted':
      case 'order_completed':
      case 'completed':
        return NotificationType.orderCompleted;
      case 'orderCreated':
      case 'order_created':
      case 'orderCancelled':
      case 'order_cancelled':
      case 'cancelled':
      case 'orderDriverFound':
      case 'orderStatusChanged':
      case 'order_status_changed':
      case 'pesanan':
        return NotificationType.orderCreated;
      case 'fareEstimateChanged':
      case 'fare_estimate_changed':
      case 'estimasi_tarif_berubah':
      case 'fare_changed':
      case 'tarif_berubah':
        return NotificationType.fareEstimateChanged;
      case 'paymentStatus':
      case 'payment_status':
      case 'paymentStatusChanged':
      case 'payment_status_changed':
      case 'paymentVerified':
      case 'payment_verified':
      case 'paymentSuccess':
      case 'payment_success':
      case 'paymentVerifying':
      case 'payment_verifying':
      case 'paymentPending':
      case 'payment_pending':
      case 'paymentFailed':
      case 'payment_failed':
      case 'pembayaran':
      case 'pembayaran_berhasil':
        return NotificationType.paymentStatus;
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
      sourceModule: sourceModule,
      isRead: isRead ?? this.isRead,
    );
  }
}
