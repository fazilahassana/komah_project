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
  });

  final String id;
  final String type;
  final DateTime date;
  final String pickup;
  final String destination;
  final int totalCost;
  final String? driverName;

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
    throw ArgumentError.value(
      argument,
      'argument',
      'Data pesanan tidak valid.',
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
