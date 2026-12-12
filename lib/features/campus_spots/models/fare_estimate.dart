import 'dart:math' as math;

import 'campus_spot.dart';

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

  int get baseFare => FareEstimator.baseFareFor(service);

  int get distanceFee => math.max(0, estimatedFare - baseFare);

  String get formattedDistance =>
      '${distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km';

  String get formattedFare => FareEstimator.formatRupiah(estimatedFare);

  String get formattedBaseFare => FareEstimator.formatRupiah(baseFare);

  String get formattedDistanceFee => FareEstimator.formatRupiah(distanceFee);

  String get formattedDuration => '$durationMinutes menit';
}

class FareEstimateChange {
  const FareEstimateChange({
    required this.previousFare,
    required this.current,
  });

  final int previousFare;
  final FareEstimate current;
}

class FareEstimateNotice {
  const FareEstimateNotice({
    required this.pickup,
    required this.destination,
    required this.service,
    required this.distanceKm,
    required this.durationMinutes,
    required this.newFare,
    this.oldFare,
  });

  final String pickup;
  final String destination;
  final String service;
  final double distanceKm;
  final int durationMinutes;
  final int newFare;
  final int? oldFare;

  int get baseFare => FareEstimator.baseFareFor(service);

  int get distanceFee => math.max(0, newFare - baseFare);

  int get difference => oldFare == null ? 0 : newFare - oldFare!;

  String get formattedDistance =>
      '${distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km';

  String get formattedDuration => '$durationMinutes menit';

  String get formattedNewFare => FareEstimator.formatRupiah(newFare);

  String get formattedOldFare =>
      oldFare == null ? '-' : FareEstimator.formatRupiah(oldFare!);

  String get formattedBaseFare => FareEstimator.formatRupiah(baseFare);

  String get formattedDistanceFee => FareEstimator.formatRupiah(distanceFee);

  String get formattedDifference {
    if (oldFare == null || difference == 0) return 'Rp0';
    final prefix = difference > 0 ? '+' : '-';
    return '$prefix${FareEstimator.formatRupiah(difference.abs())}';
  }

  static int? _parseRupiah(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
  }

  static FareEstimateNotice? parseFromBody(String body) {
    final match = RegExp(
      r'^Rute\s+(.+?)\s+→\s+(.+?)\s+\(([\d.,]+)\s*km\):\s*(?:tarif\s+(.+?)|estimasi\s+tarif)\s+berubah\s+dari\s+(Rp[\d.]+)\s+menjadi\s+(Rp[\d.]+)',
    ).firstMatch(body.trim());
    if (match == null) return null;

    final pickup = (match.group(1) ?? '').trim();
    final destination = (match.group(2) ?? '').trim();
    final distRaw = (match.group(3) ?? '1.0').replaceAll(',', '.');
    final distanceKm = double.tryParse(distRaw) ?? 1.0;
    final service = (match.group(4) ?? 'Antar Orang').trim();
    final oldFare = _parseRupiah(match.group(5) ?? '');
    final newFare = _parseRupiah(match.group(6) ?? '') ?? 0;

    return FareEstimateNotice(
      pickup: pickup,
      destination: destination,
      service: service.isEmpty ? 'Antar Orang' : service,
      distanceKm: distanceKm,
      durationMinutes: (distanceKm * 4).ceil().clamp(3, 45),
      oldFare: oldFare,
      newFare: newFare,
    );
  }
}

class FareEstimator {
  FareEstimator._();

  static const double _earthRadiusKm = 6371.0;
  static const double _roadFactor = 1.25;

  static int baseFareFor(String service) {
    switch (service) {
      case 'Antar Makanan':
        return 6000;
      case 'Antar Barang':
        return 7000;
      default:
        return 5000;
    }
  }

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
    final steps = 6 + (hash % 25);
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
