/// Data pengemudi KOMAH.
class Driver {
  const Driver({
    required this.name,
    required this.rating,
    required this.affiliation,
    required this.vehicle,
    required this.plate,
  });

  final String name;
  final double rating;
  final String affiliation;
  final String vehicle;
  final String plate;

  factory Driver.fromJson(Map<String, dynamic> json) {
    return Driver(
      name: (json['name'] as String?) ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      affiliation: (json['affiliation'] as String?) ?? '',
      vehicle: (json['vehicle'] as String?) ?? '',
      plate: (json['plate'] as String?) ?? '',
    );
  }
}
