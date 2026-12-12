import 'dart:math' as math;

import 'campus_spot.dart';

/// Hasil estimasi jarak, durasi, dan tarif berdasarkan rute Modul 2 (FR-07).
class FareEstimate {
  const FareEstimate({
    required this.distanceKm,
    required this.estimatedFare,
    required this.durationMinutes,
    required this.service,
    required this.pickupName,
    required this.destinationName,
  });

  final double distanceKm;
  final int estimatedFare;
  final int durationMinutes;
  final String service;
  final String pickupName;
  final String destinationName;

  String get formattedDistance =>
      '${distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km';

  String get formattedFare => FareEstimator.formatRupiah(estimatedFare);

  String get formattedDuration => '$durationMinutes menit';
}

/// Perubahan estimasi tarif yang memicu notifikasi Modul 2.
class FareEstimateChange {
  const FareEstimateChange({
    required this.previousFare,
    required this.current,
  });

  final int previousFare;
  final FareEstimate current;
}

/// Kalkulator estimasi jarak dan tarif per layanan (Layer B, pure Dart).
class FareEstimator {
  FareEstimator._();

  static const double _earthRadiusKm = 6371.0;
  static const double _roadFactor = 1.25;

  static String formatRupiah(int amount) {
    final s = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) {
        buf.write('.');
      }
      buf.write(s[i]);
    }
    return '${amount < 0 ? '-' : ''}Rp$buf';
  }

  static FareEstimate calculate({
    required CampusSpot pickup,
    required CampusSpot destination,
    String service = 'Antar Orang',
  }) {
    final double rawDistance;
    if (pickup.latitude != null &&
        pickup.longitude != null &&
        destination.latitude != null &&
        destination.longitude != null) {
      final straight = _haversineKm(
        pickup.latitude!,
        pickup.longitude!,
        destination.latitude!,
        destination.longitude!,
      );
      rawDistance = math.max(0.4, straight * _roadFactor);
    } else {
      rawDistance = (pickup.distanceKm + destination.distanceKm).clamp(0.5, 15.0);
    }

    final distanceKm = (rawDistance * 10).round() / 10.0;
    return FareEstimate(
      distanceKm: distanceKm,
      estimatedFare: _fareFor(distanceKm, service),
      durationMinutes: (distanceKm * 4).ceil().clamp(3, 45),
      service: service,
      pickupName: pickup.name,
      destinationName: destination.name,
    );
  }

  /// Menghitung estimasi rute dari nama lokasi (dengan dukungan koordinat spot jika cocok).
  static FareEstimate? estimateFromRoute({
    required String pickupName,
    required String destinationName,
    CampusSpot? pickupSpot,
    CampusSpot? destinationSpot,
    String service = 'Antar Orang',
  }) {
    final cleanPickup = pickupName.trim();
    final cleanDest = destinationName.trim();
    if (cleanPickup.isEmpty || cleanDest.isEmpty) return null;
    if (cleanPickup.toLowerCase() == cleanDest.toLowerCase()) return null;

    final pSpot = (pickupSpot != null &&
            pickupSpot.name.trim().toLowerCase() == cleanPickup.toLowerCase())
        ? pickupSpot
        : null;
    final dSpot = (destinationSpot != null &&
            destinationSpot.name.trim().toLowerCase() == cleanDest.toLowerCase())
        ? destinationSpot
        : null;

    if (pSpot != null && dSpot != null) {
      return calculate(pickup: pSpot, destination: dSpot, service: service);
    }

    final distanceKm = _estimateTextDistance(cleanPickup, cleanDest);
    return FareEstimate(
      distanceKm: distanceKm,
      estimatedFare: _fareFor(distanceKm, service),
      durationMinutes: (distanceKm * 4).ceil().clamp(3, 45),
      service: service,
      pickupName: cleanPickup,
      destinationName: cleanDest,
    );
  }

  static int _fareFor(double distanceKm, String service) {
    final double raw;
    final int minFare;
    switch (service) {
      case 'Antar Makanan':
        raw = 6000 + distanceKm * 2500;
        minFare = 7000;
      case 'Antar Barang':
        raw = 7000 + distanceKm * 2500;
        minFare = 8000;
      default:
        raw = 5000 + distanceKm * 2000;
        minFare = 6000;
    }
    final rounded = ((raw / 500).round()) * 500;
    return math.max(minFare, rounded);
  }

  static double _estimateTextDistance(String pickup, String destination) {
    final combined = '${pickup.toLowerCase()}|${destination.toLowerCase()}';
    var hash = 0;
    for (final unit in combined.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    final steps = 6 + (hash % 25); // 0.6 km .. 3.0 km
    return steps / 10.0;
  }

  static double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);
}
