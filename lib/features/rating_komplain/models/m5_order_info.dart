import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';

/// Model pesanan & driver terintegrasi dari endpoint `/m5/user-orders`
/// (menggabungkan pesanan nyata Modul 1 `orders`, driver terpilih Modul 3 `order_drivers`, dan `tracking_orders`).
class M5OrderInfo {
  const M5OrderInfo({
    required this.id,
    this.numericOrderId,
    required this.type,
    required this.dateRaw,
    this.dateLabelOverride,
    required this.pickup,
    required this.destination,
    required this.status,
    required this.driverName,
    required this.driverVehicle,
    required this.driverPlate,
    this.hasReview = false,
  });

  final String id;
  final int? numericOrderId;
  final String type;
  final String dateRaw;
  final String? dateLabelOverride;
  final String pickup;
  final String destination;
  final String status;
  final String driverName;
  final String driverVehicle;
  final String driverPlate;
  final bool hasReview;

  bool get isCompleted => status == 'completed' || status == 'done';

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  String get formattedDateLabel {
    if (dateLabelOverride != null && dateLabelOverride!.trim().isNotEmpty) {
      return dateLabelOverride!.trim();
    }
    final parsed = DateTime.tryParse(dateRaw);
    if (parsed == null) return dateRaw.isEmpty ? '24 Mei 2025' : dateRaw;
    return '${parsed.day} ${_months[parsed.month - 1]} ${parsed.year}';
  }

  String get shortPickup => pickup.split(',').first.trim();

  String get shortDestination => destination.split(',').first.trim();

  String get routeLabel => '$shortPickup → $shortDestination';

  M5OrderInfo copyWith({bool? hasReview}) {
    return M5OrderInfo(
      id: id,
      numericOrderId: numericOrderId,
      type: type,
      dateRaw: dateRaw,
      dateLabelOverride: dateLabelOverride,
      pickup: pickup,
      destination: destination,
      status: status,
      driverName: driverName,
      driverVehicle: driverVehicle,
      driverPlate: driverPlate,
      hasReview: hasReview ?? this.hasReview,
    );
  }

  factory M5OrderInfo.fromJson(Map<String, dynamic> json) {
    final driver = json['driver'] as Map<String, dynamic>?;
    return M5OrderInfo(
      id: (json['id'] as String?) ?? '#KM-02418',
      numericOrderId: (json['numericOrderId'] as num?)?.toInt(),
      type: (json['type'] as String?) ?? 'Antar orang',
      dateRaw: (json['date'] as String?) ?? '',
      dateLabelOverride: json['dateLabel'] as String?,
      pickup: (json['pickup'] as String?) ?? 'Gerbang UNAND, Limau Manis',
      destination:
          (json['destination'] as String?) ?? 'Perpustakaan Pusat UNAND',
      status: (json['status'] as String?) ?? 'completed',
      driverName: (driver?['name'] as String?) ?? 'Budi',
      driverVehicle: (driver?['vehicle'] as String?) ?? 'Honda BeAT',
      driverPlate: (driver?['plate'] as String?) ?? 'BA 2418 XX',
      hasReview: json['hasReview'] == true,
    );
  }
}

/// Helper untuk menyimpan driver yang dipilih di Modul 3 ke tabel MySQL `order_drivers`
/// tanpa mengubah file milik Modul 3.
class M5OrderDriverSync {
  M5OrderDriverSync._();

  static final Map<int, String> _syncedDriverByOrder = {};

  static Future<void> syncAssignedDriver({
    required int numericOrderId,
    required String? orderNumber,
    required String driverId,
    required String driverName,
    required String driverVehicle,
    required String driverPlate,
    required double driverRating,
  }) async {
    final signature = '$driverId|$driverName|$orderNumber';
    if (_syncedDriverByOrder[numericOrderId] == signature) return;
    _syncedDriverByOrder[numericOrderId] = signature;

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/order-drivers');
      await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'userId': ApiConfig.currentUserId,
              'numericId': numericOrderId,
              'orderNumber': orderNumber,
              'driverId': driverId,
              'driverName': driverName,
              'driverVehicle': driverVehicle,
              'driverPlate': driverPlate,
              'driverRating': driverRating,
            }),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      _syncedDriverByOrder.remove(numericOrderId);
    }
  }
}
