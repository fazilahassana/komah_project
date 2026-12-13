import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../../core/services/api_config.dart';
import '../models/payment_data.dart';

class PaymentProvider extends ChangeNotifier {
  PaymentProvider({this.enableApi = true});

  final bool enableApi;
  static const Duration _timeout = Duration(seconds: 6);

  PaymentData? _payment;
  final Map<String, PaymentRecord> _paidOrders = {};
  bool _isLoading = false;

  PaymentData? get payment => _payment;
  PaymentMethod? get selectedMethod => _payment?.selectedMethod;
  XFile? get proofImage => _payment?.proofImage;
  PaymentStatus? get status => _payment?.status;
  bool get isLoading => _isLoading;

  bool isOrderPaid(String? orderId) {
    if (orderId == null || orderId.trim().isEmpty) return false;
    return _paidOrders.containsKey(orderId.trim());
  }

  PaymentRecord? paymentForOrder(String? orderId) {
    if (orderId == null || orderId.trim().isEmpty) return null;
    return _paidOrders[orderId.trim()];
  }

  void resetSession() {
    _payment = null;
    _paidOrders.clear();
    notifyListeners();
  }

  Future<void> loadPayments() async {
    if (!enableApi) return;
    _isLoading = true;
    notifyListeners();
    try {
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/payments',
      ).replace(queryParameters: {'userId': ApiConfig.currentUserId});
      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as List<dynamic>;
        _paidOrders.clear();
        for (final item in decoded) {
          final record = PaymentRecord.fromJson(item as Map<String, dynamic>);
          if (record.orderId.isNotEmpty) {
            _paidOrders[record.orderId] = record;
          }
        }
      }
    } catch (_) {
      // Abaikan gangguan jaringan agar mode demo lokal tetap berjalan.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void beginPayment(PaymentData payment) {
    _payment = payment;
    notifyListeners();
  }

  void selectMethod(PaymentMethod method) {
    final payment = _requirePayment();
    _payment = payment.copyWith(
      selectedMethod: method,
      clearProofImage: true,
      status: PaymentStatus.pending,
    );
    notifyListeners();
  }

  void setProofImage(XFile image) {
    _payment = _requirePayment().copyWith(
      proofImage: image,
      status: PaymentStatus.pending,
    );
    notifyListeners();
  }

  void clearProofImage() {
    _payment = _requirePayment().copyWith(clearProofImage: true);
    notifyListeners();
  }

  Future<PaymentRecord> verifyAndRecordPayment() async {
    final payment = _requirePayment();
    _payment = payment.copyWith(status: PaymentStatus.verifying);
    notifyListeners();

    await Future<void>.delayed(const Duration(seconds: 2));

    final methodKey =
        payment.selectedMethod == PaymentMethod.cash ? 'cash' : 'qris';

    PaymentRecord? saved;
    if (enableApi) {
      try {
        final res = await http
            .post(
              Uri.parse('${ApiConfig.baseUrl}/payments'),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({
                'userId': ApiConfig.currentUserId,
                'orderId': payment.order.id,
                'method': methodKey,
                'amount': payment.order.totalCost,
              }),
            )
            .timeout(_timeout);
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          saved = PaymentRecord.fromJson(
            decoded['payment'] as Map<String, dynamic>,
          );
        }
      } catch (_) {
        // Fallback lokal jika server offline saat mode demo.
      }
    }

    saved ??= PaymentRecord(
      paymentCode: 'INV-${DateTime.now().millisecondsSinceEpoch % 100000}',
      orderId: payment.order.id,
      method: methodKey,
      amount: payment.order.totalCost,
      status: 'verified',
      createdAt: DateTime.now(),
    );

    _paidOrders[payment.order.id] = saved;
    _payment = _requirePayment().copyWith(status: PaymentStatus.verified);
    notifyListeners();
    return saved;
  }

  Future<void> verifyPayment() async {
    await verifyAndRecordPayment();
  }

  PaymentData _requirePayment() {
    final payment = _payment;
    if (payment == null) {
      throw StateError('Data pembayaran belum tersedia.');
    }
    return payment;
  }
}
