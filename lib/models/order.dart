// [MODEL] Status alur form pesanan (state tampilan form/proses).
enum OrderStatus { initial, filled, loading, success, error }

// [MODEL] Status siklus hidup pesanan (FR-04).
enum OrderProgress {
  waiting,
  driverFound,
  driverOnTheWay,
  inProgress,
  done,
  cancelled,
}

extension OrderProgressLabel on OrderProgress {
  String get label {
    switch (this) {
      case OrderProgress.waiting:
        return 'Menunggu Driver';
      case OrderProgress.driverFound:
        return 'Driver Ditemukan';
      case OrderProgress.driverOnTheWay:
        return 'Driver Menuju Lokasi';
      case OrderProgress.inProgress:
        return 'Dalam Perjalanan';
      case OrderProgress.done:
        return 'Selesai';
      case OrderProgress.cancelled:
        return 'Dibatalkan';
    }
  }
}

class Order {
  final int? id;
  final String service;
  final String pickup;
  final String destination;
  final int passengers;
  final String note;
  final String? orderNumber;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final OrderProgress progress;
  final String? cancelReason;

  const Order({
    this.id,
    this.service = 'Antar Orang',
    required this.pickup,
    required this.destination,
    this.passengers = 1,
    this.note = '',
    this.orderNumber,
    this.createdAt,
    this.updatedAt,
    this.progress = OrderProgress.waiting,
    this.cancelReason,
  });

  // [VALIDATION] FR-02: hanya boleh diubah saat menunggu driver.
  bool get canEdit => progress == OrderProgress.waiting;

  // FR-03: boleh dibatalkan selama belum dalam perjalanan.
  bool get canCancel =>
      progress == OrderProgress.waiting ||
      progress == OrderProgress.driverFound ||
      progress == OrderProgress.driverOnTheWay;

  Order copyWith({
    int? id,
    String? pickup,
    String? destination,
    String? note,
    String? orderNumber,
    DateTime? createdAt,
    DateTime? updatedAt,
    OrderProgress? progress,
    String? cancelReason,
  }) {
    return Order(
      id: id ?? this.id,
      service: service,
      pickup: pickup ?? this.pickup,
      destination: destination ?? this.destination,
      passengers: passengers,
      note: note ?? this.note,
      orderNumber: orderNumber ?? this.orderNumber,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      progress: progress ?? this.progress,
      cancelReason: cancelReason ?? this.cancelReason,
    );
  }

  String get createdAtLabel {
    final d = createdAt;
    if (d == null) return '-';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '${d.day} ${months[d.month - 1]} ${d.year}, $hh.$mm';
  }
}