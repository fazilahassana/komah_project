import '../data/service_catalog.dart';
import 'dart:typed_data';

// [MODEL] Status tampilan form/proses.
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
        return 'Sedang Diantar';
      case OrderProgress.done:
        return 'Selesai';
      case OrderProgress.cancelled:
        return 'Dibatalkan';
    }
  }
}

// [MODEL] Data pesanan. Immutable: perubahan lewat copyWith.
class Order {
  final int? id;
  final String service;
  final String pickup;        // Orang/Barang: lokasi jemput. Makanan: lokasi kantin
  final String destination;   // tujuan / lokasi pengantaran
  final int passengers;       // Antar Orang: tetap 1
  final String note;

  // Field khusus layanan (null jika tidak relevan)
  final String? canteen;      // Antar Makanan
  final String? menu;         // Antar Makanan
  final int foodEstimate;     // Antar Makanan: perkiraan talangan
  final String? itemCategory; // Antar Barang
  final Uint8List? photo; // Antar Barang: foto opsional
  final String? photoPath;    // Antar Barang: foto opsional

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
    this.canteen,
    this.menu,
    this.foodEstimate = 0,
    this.itemCategory,
    this.photo,
    this.photoPath,
    this.orderNumber,
    this.createdAt,
    this.updatedAt,
    this.progress = OrderProgress.waiting,
    this.cancelReason,
  });

  bool get isFood => service == 'Antar Makanan';
  bool get isItem => service == 'Antar Barang';

  // [VALIDATION] Aturan bisnis, satu tempat untuk diubah.
  // FR-02: hanya boleh diubah saat masih menunggu driver.
  bool get canEdit => progress == OrderProgress.waiting;

  // FR-03: boleh dibatalkan selama belum dalam perjalanan.
  bool get canCancel =>
      progress == OrderProgress.waiting ||
      progress == OrderProgress.driverFound ||
      progress == OrderProgress.driverOnTheWay;

  // Biaya (statis): ongkos + talangan makanan.
  int get fare => ServiceCatalog.baseFare(service);
  int get total => fare + foodEstimate;

  Order copyWith({
    int? id,
    String? pickup,
    String? destination,
    String? note,
    String? canteen,
    String? menu,
    int? foodEstimate,
    String? itemCategory,
    Uint8List? photo,
    String? photoPath,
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
      canteen: canteen ?? this.canteen,
      menu: menu ?? this.menu,
      foodEstimate: foodEstimate ?? this.foodEstimate,
      itemCategory: itemCategory ?? this.itemCategory,
      photo: photo ?? this.photo,
      photoPath: photoPath ?? this.photoPath,
      orderNumber: orderNumber ?? this.orderNumber,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      progress: progress ?? this.progress,
      cancelReason: cancelReason ?? this.cancelReason,
    );
  }

  // Contoh: "5 Okt 2026, 14.20"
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