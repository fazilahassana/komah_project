import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/payment_data.dart';

class PaymentProvider extends ChangeNotifier {
  PaymentData? _payment;

  PaymentData? get payment => _payment;
  PaymentMethod? get selectedMethod => _payment?.selectedMethod;
  XFile? get proofImage => _payment?.proofImage;
  PaymentStatus? get status => _payment?.status;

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

  Future<void> verifyPayment() async {
    final payment = _requirePayment();
    if (payment.selectedMethod == PaymentMethod.qris &&
        payment.proofImage == null) {
      throw StateError('Unggah bukti pembayaran sebelum konfirmasi demo.');
    }

    _payment = payment.copyWith(status: PaymentStatus.verifying);
    notifyListeners();
    await Future<void>.delayed(const Duration(seconds: 2));
    _payment = _requirePayment().copyWith(status: PaymentStatus.verified);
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
