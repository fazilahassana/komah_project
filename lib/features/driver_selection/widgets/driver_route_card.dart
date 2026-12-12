import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_panel.dart';
import 'package:komah_project/features/order_tracking/widgets/route_points.dart';
import 'package:komah_project/models/order.dart';

/// Kartu "Rute pesanan": tipe layanan + titik Jemput dan Tujuan.
/// Memakai [RoutePoints] milik order_tracking supaya tampilannya seragam.
class DriverRouteCard extends StatelessWidget {
  const DriverRouteCard({super.key, required this.order, this.onChange});

  final Order order;

  /// Jika tidak null, tombol "Ubah" ditampilkan (hanya saat pesanan masih bisa diubah).
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    return DriverPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Rute pesanan', style: AppTextStyles.cardTitle),
              if (onChange != null)
                GestureDetector(
                  onTap: onChange,
                  behavior: HitTestBehavior.opaque,
                  child: Text('Ubah', style: AppTextStyles.serviceType),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(order.service, style: AppTextStyles.serviceType),
          const SizedBox(height: AppSpacing.md),
          RoutePoints(pickup: order.pickup, destination: order.destination),
        ],
      ),
    );
  }
}
