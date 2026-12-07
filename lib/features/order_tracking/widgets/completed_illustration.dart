import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';

/// Ilustrasi Pesanan Selesai (Layar 18): gedung kampus, matahari, motor, dan centang hijau.
/// TODO: Dapat diganti Image.asset('assets/images/order_completed.png') bila aset final tersedia.
class CompletedIllustration extends StatelessWidget {
  const CompletedIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSizes.illustrationWidth,
      height: AppSizes.illustrationHeight,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _CompletedScenePainter()),
          ),
          const Positioned(
            bottom: AppSpacing.sm,
            child: Icon(
              Icons.two_wheeler_rounded,
              size: AppSizes.pinCircleLg,
              color: AppColors.purpleDark,
            ),
          ),
          Positioned(
            right: AppSpacing.xl,
            bottom: AppSpacing.sm,
            child: Container(
              width: AppSizes.completedBadgeSize,
              height: AppSizes.completedBadgeSize,
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.white,
                  width: AppSpacing.borderBadge,
                ),
              ),
              child: const Icon(
                Icons.check_rounded,
                size: AppSizes.completedBadgeIcon,
                color: AppColors.green,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletedScenePainter extends CustomPainter {
  const _CompletedScenePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Latar jalan lembut.
    final roadPaint = Paint()..color = AppColors.illustrationRoad;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.08, size.height * 0.72, size.width * 0.84, size.height * 0.18),
        const Radius.circular(AppRadius.pill),
      ),
      roadPaint,
    );

    // Gedung kampus ungu di latar belakang.
    final buildingLight = Paint()..color = AppColors.illustrationBuilding;
    final buildingDark = Paint()..color = AppColors.illustrationBuildingDark;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.16, size.height * 0.28, size.width * 0.22, size.height * 0.48),
        const Radius.circular(AppRadius.input),
      ),
      buildingLight,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.34, size.height * 0.16, size.width * 0.28, size.height * 0.60),
        const Radius.circular(AppRadius.input),
      ),
      buildingDark,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.60, size.height * 0.34, size.width * 0.20, size.height * 0.42),
        const Radius.circular(AppRadius.input),
      ),
      buildingLight,
    );

    // Matahari oranye hangat.
    final sunPaint = Paint()..color = AppColors.amber;
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.22),
      size.height * 0.10,
      sunPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
