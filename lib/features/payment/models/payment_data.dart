import 'package:image_picker/image_picker.dart';

import '../../../models/order.dart' as app_order;
import '../../order_tracking/models/order.dart' as tracking_order;

enum PaymentMethod { qris, cash }

enum PaymentStatus { pending, verifying, verified }

class PaymentRecord {
  const PaymentRecord({
    required this.paymentCode,
    required this.orderId,
    required this.method,
    required this.amount,
    required this.status,
    required this.createdAt,
  });

  final String paymentCode;
  final String orderId;
  final String method;
  final int amount;
  final String status;
  final DateTime createdAt;

  String get methodLabel => method.toLowerCase() == 'cash' ? 'Cash' : 'QRIS';

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    return PaymentRecord(
      paymentCode: (json['paymentCode'] as String?) ?? '-',
      orderId: (json['orderId'] as String?) ?? '',
      method: (json['method'] as String?) ?? 'qris',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? 'verified',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class PaymentOrder {
  const PaymentOrder({
    required this.id,
    required this.type,
    required this.date,
    required this.pickup,
    required this.destination,
    required this.totalCost,
    this.driverName,
    this.paymentMethod,
    this.paymentCode,
  });

  final String id;
  final String type;
  final DateTime date;
  final String pickup;
  final String destination;
  final int totalCost;
  final String? driverName;
  final String? paymentMethod;
  final String? paymentCode;

  factory PaymentOrder.fromArgument(Object? argument) {
    if (argument is PaymentOrder) return argument;
    if (argument is tracking_order.Order) {
      return PaymentOrder(
        id: argument.id,
        type: argument.type,
        date: argument.date,
        pickup: argument.pickup,
        destination: argument.destination,
        totalCost: argument.totalCost,
        driverName: argument.driver?.name,
      );
    }
    if (argument is app_order.Order && argument.id != null) {
      return PaymentOrder(
        id: argument.orderNumber ?? '#${argument.id}',
        type: argument.service,
        date: argument.createdAt ?? DateTime.now(),
        pickup: argument.pickup,
        destination: argument.destination,
        totalCost: argument.total,
      );
    }
    if (argument is Map) {
      return PaymentOrder.fromNotificationPayload(argument);
    }
    if (argument is String && argument.trim().isNotEmpty) {
      return PaymentOrder.fromNotificationPayload({'orderId': argument.trim()});
    }
    throw ArgumentError.value(
      argument,
      'argument',
      'Data pesanan tidak valid.',
    );
  }

  factory PaymentOrder.fromNotificationPayload(
    Object? raw, {
    Iterable<app_order.Order>? knownOrders,
  }) {
    String? orderId;
    String? service;
    String? pickup;
    String? destination;
    String? driverName;
    String? method;
    String? paymentCode;
    String? bodyText;
    int? amount;

    if (raw is PaymentOrder) return raw;
    if (raw is Map) {
      orderId =
          (raw['orderId'] ?? raw['order_id'] ?? raw['itemId'])?.toString().trim();
      service = (raw['service'] ?? raw['orderType'])?.toString().trim();
      pickup = raw['pickup']?.toString().trim();
      destination = raw['destination']?.toString().trim();
      driverName = (raw['driverName'] ?? raw['driver_name'])?.toString().trim();
      method = (raw['method'] ?? raw['paymentMethod'])?.toString().trim();
      paymentCode = (raw['paymentCode'] ?? raw['payment_code'])?.toString().trim();
      bodyText = raw['body']?.toString();
      final rawAmount = raw['amount'] ?? raw['totalCost'];
      if (rawAmount is num) {
        amount = rawAmount.toInt();
      } else if (rawAmount != null) {
        final digitsOnly = rawAmount.toString().replaceAll(RegExp(r'[^0-9]'), '');
        amount = int.tryParse(digitsOnly);
      }
    } else if (raw is String && raw.trim().isNotEmpty) {
      orderId = raw.trim();
    }

    if ((method == null || method.isEmpty) && bodyText != null) {
      final lower = bodyText.toLowerCase();
      if (lower.contains('cash') || lower.contains('tunai')) {
        method = 'cash';
      } else if (lower.contains('qris')) {
        method = 'qris';
      }
    }

    if (amount == null && bodyText != null) {
      final rpMatch = RegExp(r'Rp\s*([0-9.]+)').firstMatch(bodyText);
      if (rpMatch != null) {
        amount = int.tryParse(rpMatch.group(1)!.replaceAll('.', ''));
      }
    }

    app_order.Order? matched;
    if (knownOrders != null) {
      for (final o in knownOrders) {
        if (orderId != null &&
            orderId.isNotEmpty &&
            ('${o.id}' == orderId || o.orderNumber == orderId)) {
          matched = o;
          break;
        }
      }
      matched ??= knownOrders.isNotEmpty ? knownOrders.first : null;
    }

    return PaymentOrder(
      id: (orderId != null && orderId.isNotEmpty)
          ? orderId
          : (matched?.orderNumber ?? '#KM-02418'),
      type: (service != null && service.isNotEmpty)
          ? service
          : (matched?.service ?? 'Antar Orang'),
      date: matched?.createdAt ?? DateTime.now(),
      pickup: (pickup != null && pickup.isNotEmpty)
          ? pickup
          : (matched?.pickup ?? 'Fakultas Teknologi Informasi'),
      destination: (destination != null && destination.isNotEmpty)
          ? destination
          : (matched?.destination ?? 'Gerbang Utama UNAND'),
      totalCost: (amount != null && amount > 0) ? amount : (matched?.total ?? 8000),
      driverName: (driverName != null && driverName.isNotEmpty) ? driverName : null,
      paymentMethod: (method != null && method.isNotEmpty) ? method : null,
      paymentCode:
          (paymentCode != null && paymentCode.isNotEmpty) ? paymentCode : null,
    );
  }

  String get formattedDate {
    const months = [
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String get formattedTotalCost {
    final digits = totalCost.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return 'Rp$buffer';
  }
}

class PaymentData {
  const PaymentData({
    required this.order,
    this.selectedMethod = PaymentMethod.qris,
    this.proofImage,
    this.status = PaymentStatus.pending,
  });

  final PaymentOrder order;
  final PaymentMethod selectedMethod;
  final XFile? proofImage;
  final PaymentStatus status;

  PaymentData copyWith({
    PaymentMethod? selectedMethod,
    XFile? proofImage,
    bool clearProofImage = false,
    PaymentStatus? status,
  }) {
    return PaymentData(
      order: order,
      selectedMethod: selectedMethod ?? this.selectedMethod,
      proofImage: clearProofImage ? null : proofImage ?? this.proofImage,
      status: status ?? this.status,
    );
  }
}
