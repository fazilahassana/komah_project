import 'package:flutter/material.dart';
import 'package:komah_project/models/order.dart';
import 'package:komah_project/routes/app_routes.dart';

/// Nama route alur pilih driver (didaftarkan di AppRoutes).
const String driverSelectionRoute = '/driver-selection';

/// Jembatan ke layar Modul 1 (ubah, batal, detail pesanan).
class DriverFlow {
  DriverFlow._();

  /// FR-02: ubah pesanan. Mengembalikan Order hasil edit (null jika dibatalkan).
  static Future<Order?> editOrder(BuildContext context, Order order) {
    return Navigator.pushNamed<Order>(
      context,
      AppRoutes.orderEdit,
      arguments: order,
    );
  }

  /// FR-03: batalkan pesanan. Jika berhasil, seluruh alur driver ditutup dan
  /// Order yang sudah dibatalkan dikembalikan ke layar pemanggil.
  static Future<void> cancelOrder(BuildContext context, Order order) async {
    final nav = Navigator.of(context);
    final cancelled = await nav.pushNamed<Order>(
      AppRoutes.orderCancel,
      arguments: order,
    );
    if (cancelled == null) return;

    nav.popUntil((r) => r.settings.name == driverSelectionRoute || r.isFirst);
    if (nav.canPop()) nav.pop(cancelled);
  }

  /// FR-04: buka detail/status pesanan dan tutup seluruh alur driver.
  static void openOrderDetail(BuildContext context, Order order) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.orderDetail,
      (r) =>
          r.settings.name == AppRoutes.orders ||
          r.settings.name == AppRoutes.home ||
          r.isFirst,
      arguments: order,
    );
  }
}
