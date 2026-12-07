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
}
