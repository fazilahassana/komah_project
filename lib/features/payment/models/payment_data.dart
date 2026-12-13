import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../../../models/order.dart' as app_order;
import '../../order_tracking/models/order.dart' as tracking_order;

enum PaymentMethod { qris, cash }

enum PaymentStatus { pending, verifying, verified }

enum QrChannelCategory { ewallet, bank }

class QrPaymentApp {
  const QrPaymentApp({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.category,
    required this.appScheme,
    required this.fallbackWebUrl,
  });

  final String id;
  final String name;
  final String subtitle;
  final QrChannelCategory category;
  final String appScheme;
  final String fallbackWebUrl;

  static const List<QrPaymentApp> eWallets = [
    QrPaymentApp(
      id: 'gopay',
      name: 'GoPay',
      subtitle: 'Buka aplikasi GoPay / Gojek untuk bayar QRIS',
      category: QrChannelCategory.ewallet,
      appScheme: 'gojek://gopay',
      fallbackWebUrl: 'https://gopay.co.id',
    ),
    QrPaymentApp(
      id: 'dana',
      name: 'DANA',
      subtitle: 'Buka aplikasi DANA untuk bayar QRIS',
      category: QrChannelCategory.ewallet,
      appScheme: 'dana://app',
      fallbackWebUrl: 'https://www.dana.id',
    ),
    QrPaymentApp(
      id: 'ovo',
      name: 'OVO',
      subtitle: 'Buka aplikasi OVO untuk bayar QRIS',
      category: QrChannelCategory.ewallet,
      appScheme: 'ovo://app',
      fallbackWebUrl: 'https://www.ovo.id',
    ),
    QrPaymentApp(
      id: 'shopeepay',
      name: 'ShopeePay',
      subtitle: 'Buka aplikasi ShopeePay untuk bayar QRIS',
      category: QrChannelCategory.ewallet,
      appScheme: 'shopeeid://home',
      fallbackWebUrl: 'https://shopeepay.co.id',
    ),
    QrPaymentApp(
      id: 'linkaja',
      name: 'LinkAja',
      subtitle: 'Buka aplikasi LinkAja untuk bayar QRIS',
      category: QrChannelCategory.ewallet,
      appScheme: 'linkaja://app',
      fallbackWebUrl: 'https://www.linkaja.id',
    ),
  ];

  static const List<QrPaymentApp> banks = [
    QrPaymentApp(
      id: 'bca',
      name: 'BCA Mobile',
      subtitle: 'Buka BCA Mobile / myBCA untuk scan & bayar QRIS',
      category: QrChannelCategory.bank,
      appScheme: 'bca://',
      fallbackWebUrl: 'https://www.bca.co.id',
    ),
    QrPaymentApp(
      id: 'brimo',
      name: 'BRImo',
      subtitle: 'Buka aplikasi BRImo untuk bayar QRIS',
      category: QrChannelCategory.bank,
      appScheme: 'brimo://',
      fallbackWebUrl: 'https://bri.co.id',
    ),
    QrPaymentApp(
      id: 'mandiri',
      name: "Livin' by Mandiri",
      subtitle: 'Buka aplikasi Livin’ by Mandiri untuk bayar QRIS',
      category: QrChannelCategory.bank,
      appScheme: 'livin://',
      fallbackWebUrl: 'https://bankmandiri.co.id',
    ),
    QrPaymentApp(
      id: 'bni',
      name: 'BNI Mobile / wondr',
      subtitle: 'Buka BNI Mobile / wondr untuk bayar QRIS',
      category: QrChannelCategory.bank,
      appScheme: 'bni://',
      fallbackWebUrl: 'https://www.bni.co.id',
    ),
    QrPaymentApp(
      id: 'bsi',
      name: 'BSI Mobile',
      subtitle: 'Buka BSI Mobile untuk bayar QRIS',
      category: QrChannelCategory.bank,
      appScheme: 'bsimobile://',
      fallbackWebUrl: 'https://www.bankbsi.co.id',
    ),
  ];

  static const List<QrPaymentApp> all = [...eWallets, ...banks];
}

String formatRupiahCompact(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}Rp$buffer';
}

class PaymentRecord {
  const PaymentRecord({
    required this.paymentCode,
    required this.orderId,
    required this.method,
    required this.channel,
    required this.amount,
    this.paidAmount,
    this.changeAmount = 0,
    this.referenceCode,
    this.hasProof = false,
    this.proofImageBase64,
    required this.status,
    required this.createdAt,
  });

  final String paymentCode;
  final String orderId;
  final String method;
  final String channel;
  final int amount;
  final int? paidAmount;
  final int changeAmount;
  final String? referenceCode;
  final bool hasProof;
  final String? proofImageBase64;
  final String status;
  final DateTime createdAt;

  Uint8List? get proofBytes {
    final raw = proofImageBase64;
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final clean = raw.contains(',') ? raw.split(',').last : raw;
      return base64Decode(clean);
    } catch (_) {
      return null;
    }
  }

  bool get isQris => method.toLowerCase() == 'qris';
  String get methodLabel => isQris ? 'QRIS' : 'Cash';
  String get fullMethodLabel {
    final c = channel.trim();
    if (c.isEmpty ||
        c.toLowerCase() == method.toLowerCase() ||
        (!isQris && c.toLowerCase() == 'tunai')) {
      return methodLabel;
    }
    return '$methodLabel • $c';
  }

  String get formattedAmount => formatRupiahCompact(amount);
  String get formattedPaidAmount => formatRupiahCompact(paidAmount ?? amount);
  String get formattedChangeAmount => formatRupiahCompact(changeAmount);

  String get formattedDateTime {
    const months = [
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
    final local = createdAt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]} ${local.year}, $hh.$mm';
  }

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    final rawMethod = (json['method'] as String?) ?? 'qris';
    final amount = (json['amount'] as num?)?.toInt() ?? 0;
    return PaymentRecord(
      paymentCode: (json['paymentCode'] as String?) ?? '-',
      orderId: (json['orderId'] as String?) ?? '',
      method: rawMethod,
      channel:
          (json['channel'] as String?) ??
          (rawMethod == 'cash' ? 'Tunai' : 'QRIS'),
      amount: amount,
      paidAmount: (json['paidAmount'] as num?)?.toInt() ?? amount,
      changeAmount: (json['changeAmount'] as num?)?.toInt() ?? 0,
      referenceCode: json['referenceCode'] as String?,
      hasProof: json['hasProof'] == true ||
          ((json['proofImage'] as String?)?.isNotEmpty ?? false),
      proofImageBase64: json['proofImage'] as String?,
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

  String get formattedTotalCost => formatRupiahCompact(totalCost);
}

class PaymentData {
  const PaymentData({
    required this.order,
    this.selectedMethod = PaymentMethod.qris,
    this.selectedChannel = 'QRIS',
    this.paidAmount,
    this.referenceCode,
    this.proofImage,
    this.proofBytes,
    this.status = PaymentStatus.pending,
  });

  final PaymentOrder order;
  final PaymentMethod selectedMethod;
  final String selectedChannel;
  final int? paidAmount;
  final String? referenceCode;
  final XFile? proofImage;
  final Uint8List? proofBytes;
  final PaymentStatus status;

  PaymentData copyWith({
    PaymentMethod? selectedMethod,
    String? selectedChannel,
    int? paidAmount,
    bool clearPaidAmount = false,
    String? referenceCode,
    bool clearReferenceCode = false,
    XFile? proofImage,
    Uint8List? proofBytes,
    bool clearProofImage = false,
    PaymentStatus? status,
  }) {
    return PaymentData(
      order: order,
      selectedMethod: selectedMethod ?? this.selectedMethod,
      selectedChannel: selectedChannel ?? this.selectedChannel,
      paidAmount: clearPaidAmount ? null : paidAmount ?? this.paidAmount,
      referenceCode:
          clearReferenceCode ? null : referenceCode ?? this.referenceCode,
      proofImage: clearProofImage ? null : proofImage ?? this.proofImage,
      proofBytes: clearProofImage ? null : proofBytes ?? this.proofBytes,
      status: status ?? this.status,
    );
  }
}
