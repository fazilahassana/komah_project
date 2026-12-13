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
  String get selectedChannel => _payment?.selectedChannel ?? 'QRIS';
  int get paidAmount => _payment?.paidAmount ?? _payment?.order.totalCost ?? 0;
  String? get referenceCode => _payment?.referenceCode;
  XFile? get proofImage => _payment?.proofImage;
  Uint8List? get proofBytes => _payment?.proofBytes;
  PaymentStatus? get status => _payment?.status;
  bool get isLoading => _isLoading;

  List<PaymentRecord> get paymentHistory {
    final list = _paidOrders.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(list);
  }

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

  void ensurePayment(
    PaymentOrder order, {
    PaymentMethod defaultMethod = PaymentMethod.qris,
    String? defaultChannel,
    String? referenceCode,
  }) {
    if (_payment != null && _payment!.order.id == order.id) return;
    _payment = PaymentData(
      order: order,
      selectedMethod: defaultMethod,
      selectedChannel:
          defaultChannel ?? (defaultMethod == PaymentMethod.cash ? 'Tunai' : 'QRIS'),
      referenceCode: referenceCode,
    );
    notifyListeners();
  }

  void selectMethod(PaymentMethod method) {
    final payment = _requirePayment();
    _payment = payment.copyWith(
      selectedMethod: method,
      selectedChannel: method == PaymentMethod.cash ? 'Tunai' : 'QRIS',
      clearPaidAmount: true,
      clearReferenceCode: true,
      clearProofImage: true,
      status: PaymentStatus.pending,
    );
    notifyListeners();
  }

  void selectQrChannel(String channelName, {String? referenceCode}) {
    final payment = _requirePayment();
    _payment = payment.copyWith(
      selectedMethod: PaymentMethod.qris,
      selectedChannel: channelName,
      referenceCode: referenceCode ?? payment.referenceCode,
      status: PaymentStatus.pending,
    );
    notifyListeners();
  }

  void setCashDetails({required int paidAmount, String? referenceCode}) {
    final payment = _requirePayment();
    _payment = payment.copyWith(
      selectedMethod: PaymentMethod.cash,
      selectedChannel: 'Tunai',
      paidAmount: paidAmount,
      referenceCode: referenceCode,
      status: PaymentStatus.pending,
    );
    notifyListeners();
  }

  void setProofImage(XFile image, {Uint8List? bytes}) {
    _payment = _requirePayment().copyWith(
      proofImage: image,
      proofBytes: bytes,
      status: PaymentStatus.pending,
    );
    notifyListeners();
  }

  void setProofBytes(Uint8List bytes) {
    _payment = _requirePayment().copyWith(
      proofBytes: bytes,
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

    final isCash = payment.selectedMethod == PaymentMethod.cash;
    final methodKey = isCash ? 'cash' : 'qris';
    final channel = isCash ? 'Tunai' : payment.selectedChannel;
    final total = payment.order.totalCost;
    final paid =
        isCash && payment.paidAmount != null && payment.paidAmount! >= total
            ? payment.paidAmount!
            : total;
    final change = paid - total;
    final rawProofBytes = payment.proofBytes;
    final proofBase64 =
        rawProofBytes != null && rawProofBytes.isNotEmpty
            ? base64Encode(rawProofBytes)
            : null;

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
                'channel': channel,
                'amount': total,
                'paidAmount': paid,
                'referenceCode': payment.referenceCode,
                'proofImage': proofBase64,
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
      channel: channel,
      amount: total,
      paidAmount: paid,
      changeAmount: change,
      referenceCode: payment.referenceCode,
      hasProof: proofBase64 != null,
      proofImageBase64: proofBase64,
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

  Future<void> archivePayment(String paymentCode) async {
    if (enableApi) {
      try {
        await http
            .patch(
              Uri.parse(
                '${ApiConfig.baseUrl}/payments/${Uri.encodeComponent(paymentCode)}/archive',
              ),
            )
            .timeout(_timeout);
      } catch (_) {}
    }
    _paidOrders.removeWhere((_, record) => record.paymentCode == paymentCode);
    notifyListeners();
  }

  PaymentData _requirePayment() {
    final payment = _payment;
    if (payment == null) {
      throw StateError('Data pembayaran belum tersedia.');
    }
    return payment;
  }
}
