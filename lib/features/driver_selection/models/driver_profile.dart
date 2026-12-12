enum DriverAvailability { available, busy }

/// Profil driver yang ditampilkan di modul "Pilih Driver".
/// (Berbeda dengan `Driver` di order_tracking, yang hanya data ringkas.)
class DriverProfile {
  final String id;
  final String name;
  final double rating;
  final String campus;
  final String vehicle;
  final String plate;
  final int experienceYears;
  final double distanceKm;
  final int etaMin;
  final int etaMax;
  final String review;
  final DriverAvailability availability;

  const DriverProfile({
    required this.id,
    required this.name,
    required this.rating,
    required this.campus,
    required this.vehicle,
    required this.plate,
    required this.experienceYears,
    required this.distanceKm,
    required this.etaMin,
    required this.etaMax,
    required this.review,
    this.availability = DriverAvailability.available,
  });

  bool get isAvailable => availability == DriverAvailability.available;

  String get vehicleLine => '$vehicle • $plate';
  String get ratingLine => '$rating • $campus';
  String get experienceText => '$experienceYears tahun';
  String get distanceText => '${distanceKm.toString().replaceAll('.', ',')} km';
  String get etaText => '$etaMin–$etaMax menit';
}
