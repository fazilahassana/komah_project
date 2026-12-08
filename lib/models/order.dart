import 'dart:convert';
import 'dart:typed_data';

import '../data/service_catalog.dart';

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
  final String pickup; // Orang/Barang: lokasi jemput. Makanan: nama kantin
  final String destination; // tujuan / lokasi pengantaran
  final int passengers; // Antar Orang: tetap 1
  final String note;

  // Field khusus layanan (null jika tidak relevan)
  final String? canteen; // Antar Makanan
  final String? menu; // Antar Makanan
  final int foodEstimate; // Antar Makanan: perkiraan talangan
  final String? itemCategory; // Antar Barang
  final Uint8List? photo; // Antar Barang: foto opsional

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

  // [API] Membuat Order dari JSON server.
  factory Order.fromJson(Map<String, dynamic> j) {
    final photo = j['photo'] as String?;
    return Order(
      id: j['id'] as int?,
      service: j['service'] as String,
      pickup: j['pickup'] as String,
      destination: j['destination'] as String,
      passengers: (j['passengers'] as num?)?.toInt() ?? 1,
      note: (j['note'] as String?) ?? '',
      canteen: j['canteen'] as String?,
      menu: j['menu'] as String?,
      foodEstimate: (j['foodEstimate'] as num?)?.toInt() ?? 0,
      itemCategory: j['itemCategory'] as String?,
      photo: (photo == null || photo.isEmpty) ? null : base64Decode(photo),
      orderNumber: j['orderNumber'] as String?,
      createdAt: DateTime.tryParse(j['createdAt'] ?? '')?.toLocal(),
      updatedAt: DateTime.tryParse(j['updatedAt'] ?? '')?.toLocal(),
      progress: _progressFromApi(j['status'] as String?),
      cancelReason: j['cancelReason'] as String?,
    );
  }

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

// Di luar class agar bisa dipanggil dari factory fromJson.
// Mengubah teks status dari server menjadi enum OrderProgress.
OrderProgress _progressFromApi(String? s) {
  switch (s) {
    case 'driver_found':
      return OrderProgress.driverFound;
    case 'driver_on_the_way':
      return OrderProgress.driverOnTheWay;
    case 'in_progress':
      return OrderProgress.inProgress;
    case 'done':
      return OrderProgress.done;
    case 'cancelled':
      return OrderProgress.cancelled;
    default:
      return OrderProgress.waiting;
  }
}