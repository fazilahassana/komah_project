import 'app_notification.dart';
import 'driver.dart';

/// Status pesanan KOMAH.
enum OrderStatus { inProgress, completed }

/// Model pesanan perjalanan/pengiriman KOMAH.
class Order {
  const Order({
    required this.id,
    required this.type,
    required this.date,
    required this.pickup,
    required this.destination,
    required this.status,
    this.driver,
    required this.durationMinutes,
    required this.distanceKm,
    required this.totalCost,
  });

  final String id;
  final String type;
  final DateTime date;
  final String pickup;
  final String destination;
  final OrderStatus status;
  final Driver? driver;
  final int durationMinutes;
  final double distanceKm;
  final int totalCost;

  factory Order.fromJson(Map<String, dynamic> json) {
    final driverMap = json['driver'];
    return Order(
      id: (json['id'] as String?) ?? '',
      type: (json['type'] as String?) ?? 'Antar orang',
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      pickup: (json['pickup'] as String?) ?? '',
      destination: (json['destination'] as String?) ?? '',
      status: json['status'] == 'completed'
          ? OrderStatus.completed
          : OrderStatus.inProgress,
      driver: driverMap is Map<String, dynamic>
          ? Driver.fromJson(driverMap)
          : null,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      totalCost: (json['totalCost'] as num?)?.toInt() ?? 0,
    );
  }

  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String get formattedDate => '${date.day} ${_months[date.month - 1]} ${date.year}';

  String get formattedDuration => '$durationMinutes menit';

  String get formattedDistance => '${distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km';

  String get formattedTotalCost {
    final digits = totalCost.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return 'Rp$buffer';
  }
}

/// Kumpulan data dummy in-memory untuk fitur Order Tracking & Notifikasi.
class OrderTrackingDummyData {
  OrderTrackingDummyData._();

  /// Ubah ke true untuk menguji state kosong pada layar 15 dan 17.
  static bool showEmpty = false;

  static const Driver defaultDriver = Driver(
    name: 'Budi',
    rating: 4.8,
    affiliation: 'Mahasiswa UNAND',
    vehicle: 'Honda Beat',
    plate: 'BA 2418 XX',
  );

  static List<Order> orders() => [
        Order(
          id: '#KM-02418',
          type: 'Antar orang',
          date: DateTime(2025, 5, 24),
          pickup: 'Kos Yaya, Limau Manis',
          destination: 'Perpustakaan Pusat UNAND',
          status: OrderStatus.inProgress,
          driver: defaultDriver,
          durationMinutes: 12,
          distanceKm: 2.4,
          totalCost: 8000,
        ),
        Order(
          id: '#KM-02417',
          type: 'Antar orang',
          date: DateTime(2025, 5, 23),
          pickup: 'Gerbang UNAND, Limau Manis',
          destination: 'Perpustakaan Pusat UNAND',
          status: OrderStatus.completed,
          driver: defaultDriver,
          durationMinutes: 10,
          distanceKm: 2.0,
          totalCost: 7000,
        ),
      ];

  static List<AppNotification> notifications() => const [
        AppNotification(
          id: 'notif-m2-fare',
          title: 'Estimasi tarif berubah',
          body:
              'Rute Fakultas Teknologi Informasi → Perpustakaan Pusat (1,5 km): estimasi tarif berubah dari Rp8.000 menjadi Rp10.000.',
          timeLabel: 'Baru saja',
          type: NotificationType.fareEstimateChanged,
          orderId: '',
          sourceModule: 'modul_2',
        ),
        AppNotification(
          id: 'notif-1',
          title: 'Driver menuju lokasi jemput',
          body: 'Driver kamu sedang menuju titik jemput.',
          timeLabel: 'Baru saja',
          type: NotificationType.driverHeadingToPickup,
          orderId: '#KM-02418',
        ),
        AppNotification(
          id: 'notif-2',
          title: 'Perjalanan dimulai',
          body: 'Duduk nyaman, perjalananmu dimulai.',
          timeLabel: '10 menit lalu',
          type: NotificationType.tripStarted,
          orderId: '#KM-02418',
        ),
        AppNotification(
          id: 'notif-3',
          title: 'Driver sudah tiba',
          body: 'Driver menunggu di lokasi jemput.',
          timeLabel: '15 menit lalu',
          type: NotificationType.driverArrived,
          orderId: '#KM-02418',
        ),
        AppNotification(
          id: 'notif-4',
          title: 'Pesanan selesai',
          body: 'Terima kasih sudah bepergian bersama KOMah.',
          timeLabel: '1 jam lalu',
          type: NotificationType.orderCompleted,
          orderId: '#KM-02418',
        ),
      ];
}
