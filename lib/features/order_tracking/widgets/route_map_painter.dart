import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'map_marker.dart';

/// Pelukis ilustrasi peta statis dengan jalan, blok hijau, dan garis rute siku (Layar 16).
class RouteMapPainter extends CustomPainter {
  const RouteMapPainter({
    this.originFraction = const Offset(0.24, 0.25),
    this.destinationFraction = const Offset(0.75, 0.35),
  });

  final Offset originFraction;
  final Offset destinationFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = AppColors.mapBackground;
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Blok area kampus/taman hijau muda.
    final parkPaint = Paint()..color = AppColors.mapPark;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.56, size.height * 0.14, size.width * 0.36, size.height * 0.16),
        const Radius.circular(AppRadius.card),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.08, size.height * 0.34, size.width * 0.24, size.height * 0.12),
        const Radius.circular(AppRadius.card),
      ),
      parkPaint,
    );

    // Jalan utama horizontal & vertikal.
    final roadBorderPaint = Paint()
      ..color = AppColors.mapRoadBorder
      ..strokeWidth = 22
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final roadPaint = Paint()
      ..color = AppColors.mapRoad
      ..strokeWidth = 18
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final roadPaths = [
      Path()
        ..moveTo(0, size.height * 0.25)
        ..lineTo(size.width, size.height * 0.25),
      Path()
        ..moveTo(0, size.height * 0.42)
        ..lineTo(size.width, size.height * 0.42),
      Path()
        ..moveTo(size.width * 0.34, 0)
        ..lineTo(size.width * 0.34, size.height * 0.60),
      Path()
        ..moveTo(size.width * 0.75, 0)
        ..lineTo(size.width * 0.75, size.height * 0.60),
    ];

    for (final path in roadPaths) {
      canvas.drawPath(path, roadBorderPaint);
      canvas.drawPath(path, roadPaint);
    }

    // Garis rute ungu tua berbentuk siku (horizontal lalu vertikal).
    final start = Offset(
      size.width * originFraction.dx,
      size.height * originFraction.dy,
    );
    final end = Offset(
      size.width * destinationFraction.dx,
      size.height * destinationFraction.dy,
    );
    final corner = Offset(end.dx, start.dy);

    final routePaint = Paint()
      ..color = AppColors.mapRoute
      ..strokeWidth = AppSpacing.mapRouteWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final routePath = Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(corner.dx, corner.dy)
      ..lineTo(end.dx, end.dy);

    canvas.drawPath(routePath, routePaint);
  }

  @override
  bool shouldRepaint(covariant RouteMapPainter oldDelegate) =>
      oldDelegate.originFraction != originFraction ||
      oldDelegate.destinationFraction != destinationFraction;
}

/// Kanvas peta lengkap beserta label wilayah dan marker asal/tujuan (Layar 16).
class RouteMapCanvas extends StatelessWidget {
  const RouteMapCanvas({super.key});

  static const Offset _origin = Offset(0.24, 0.25);
  static const Offset _destination = Offset(0.75, 0.35);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final halfMarker = AppSizes.mapMarkerSize / 2;

        return Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(
              painter: RouteMapPainter(
                originFraction: _origin,
                destinationFraction: _destination,
              ),
            ),
            Positioned(
              left: width * 0.14,
              top: height * 0.19,
              child: Text('Limau Manis', style: AppTextStyles.mapPlaceLabel),
            ),
            Positioned(
              left: width * 0.57,
              top: height * 0.16,
              child: Text('UNIVERSITAS ANDALAS', style: AppTextStyles.mapPlaceLabel),
            ),
            Positioned(
              left: width * _origin.dx - halfMarker,
              top: height * _origin.dy - halfMarker,
              child: const MapMarker(variant: MapMarkerVariant.origin),
            ),
            Positioned(
              left: width * _destination.dx - halfMarker,
              top: height * _destination.dy - halfMarker,
              child: const MapMarker(variant: MapMarkerVariant.destination),
            ),
          ],
        );
      },
    );
  }
}
