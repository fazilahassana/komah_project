import 'package:flutter/material.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/main.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/info_banner.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/komah_inputs.dart';
import '../widgets/primary_button.dart';

// [FR-03] Menerima Order, mengembalikan Order berstatus Dibatalkan.
class OrderCancelPage extends StatefulWidget {
  const OrderCancelPage({super.key, required this.order});

  final Order order;

  @override
  State<OrderCancelPage> createState() => _OrderCancelPageState();
}

class _OrderCancelPageState extends State<OrderCancelPage> {
  // Daftar alasan: ubah di sini jika PRD menentukan lain.
  static const _reasons = [
    'Salah lokasi jemput/tujuan',
    'Berubah pikiran',
    'Driver terlalu lama',
    'Lainnya',
  ];
  static const _other = 'Lainnya';

  final _otherController = TextEditingController();

  // [STATE]
  String? _selected;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  // [VALIDATION] Alasan wajib dipilih; "Lainnya" wajib diisi teksnya.
  String? _validate() {
    if (_selected == null) return 'Pilih alasan pembatalan dulu, ya.';
    if (_selected == _other && _otherController.text.trim().length < 3) {
      return 'Tulis alasan pembatalan (minimal 3 karakter), ya.';
    }
    return null;
  }

  // [INPUT/EVENT] Tombol "Batalkan Pesanan".
  Future<void> _cancel() async {
    FocusScope.of(context).unfocus();
    final error = _validate();
    if (error != null) {
      setState(() => _error = error); // [FEEDBACK] pengguna tetap di halaman
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });
    final reason =
        _selected == _other ? _otherController.text.trim() : _selected!;

    try {
      // [ASYNC/AWAIT] Soft delete: status jadi Dibatalkan, data tetap ada.
      final cancelled =
          await OrderRepository().cancelOrder(widget.order.id!, reason);
      if (!mounted) return;
      // [NOTIFICATION] Pesanan berhasil dibatalkan.
      final notification =
          context.read<NotificationProvider>().addOrderCancelled(
                orderId: '${cancelled.id}',
                orderNumber: cancelled.orderNumber ?? '-',
                service: cancelled.service,
              );
      notificationService.showLocalNotificationBanner(
        title: notification.title,
        body: notification.body,
        type: 'orderCreated',
        orderId: notification.orderId,
        openNotificationsOnTap: true,
      );
      // [NAVIGATION/RESULT] Kembalikan Order yang sudah dibatalkan.
      Navigator.pop(context, cancelled);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: KomahHeaderPage(
        title: 'Batalkan pesanan',
        subtitle:
            '${widget.order.orderNumber ?? ''} · ${widget.order.service}',
        onBack: _saving ? () {} : null,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FieldLabel('Pilih alasan pembatalan', required: true),
            for (final r in _reasons) ...[
              InkWell(
                borderRadius: BorderRadius.circular(12),
                // [INPUT/EVENT] Memilih alasan.
                onTap: _saving
                    ? null
                    : () => setState(() {
                          _selected = r;
                          _error = null;
                        }),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selected == r
                          ? AppColors.orange
                          : AppColors.border,
                      width: _selected == r ? 1.5 : 1,
                    ),
                  ),
                  child: Row(children: [
                    Expanded(child: Text(r, style: AppTextStyles.fieldLabel)),
                    Icon(
                      _selected == r
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: _selected == r
                          ? AppColors.orange
                          : AppColors.border,
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_selected == _other) ...[
              const SizedBox(height: 4),
              KomahTextField(
                controller: _otherController,
                hint: 'Tulis alasanmu',
                maxLines: 3,
                maxLength: 100,
                enabled: !_saving,
              ),
            ],
            // [FEEDBACK] Pesan error validasi / gagal.
            if (_error != null) ...[
              const SizedBox(height: 6),
              Text(_error!, style: AppTextStyles.errorText),
            ],
            const SizedBox(height: 16),
            const InfoBanner(
              text: 'Pesanan yang dibatalkan tetap tersimpan '
                  'di riwayat pesananmu.',
            ),
          ],
        ),
        bottom: PrimaryButton(
          text: 'Batalkan Pesanan',
          icon: null,
          isLoading: _saving,
          onPressed: _cancel,
        ),
      ),
    );
  }
}