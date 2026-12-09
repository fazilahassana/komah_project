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
    this.latitude,
    this.longitude,
    this.source = 'campus_spot',
  });

  final String id;
  final String name;
  final String subtitle;
  final SpotCategory category;
  final double distanceKm;
  final double? latitude;
  final double? longitude;
  final String source;

  factory CampusSpot.fromJson(Map<String, dynamic> json) {
    return CampusSpot(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      subtitle: (json['subtitle'] as String?) ?? '',
      category: _parseCategory((json['category'] as String?) ?? ''),
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      source: (json['source'] as String?) ?? 'campus_spot',
    );
  }

  static SpotCategory _parseCategory(String raw) {
    switch (raw.toLowerCase()) {
      case 'perpustakaan':
        return SpotCategory.perpustakaan;
      case 'kantin':
        return SpotCategory.kantin;
      case 'gerbang':
        return SpotCategory.gerbang;
      case 'fakultas':
      default:
        return SpotCategory.fakultas;
    }
  }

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
