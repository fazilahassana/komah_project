import 'spot_role.dart';

/// Kategori titik populer di lingkungan kampus.
enum SpotCategory { fakultas, perpustakaan, kantin, gerbang }

extension SpotCategoryX on SpotCategory {
  String get label {
    switch (this) {
      case SpotCategory.fakultas:
        return 'Fakultas';
      case SpotCategory.perpustakaan:
        return 'Perpustakaan';
      case SpotCategory.kantin:
        return 'Kantin';
      case SpotCategory.gerbang:
        return 'Gerbang';
    }
  }
}

/// Model titik populer kampus.
class CampusSpot {
  const CampusSpot({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.category,
    required this.distanceKm,
  });

  final String id;
  final String name;
  final String subtitle;
  final SpotCategory category;
  final double distanceKm;

  String get formattedDistance =>
      '${distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km';
}

/// Hasil pemilihan titik populer kampus yang dikembalikan ke layar pemanggil.
class LocationSelectionResult {
  const LocationSelectionResult({
    required this.spot,
    required this.role,
  });

  final CampusSpot spot;
  final SpotRole role;
}
