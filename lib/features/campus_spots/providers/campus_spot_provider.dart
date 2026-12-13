import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
import '../models/campus_spot.dart';
import '../models/fare_estimate.dart';
import '../models/spot_role.dart';

class CampusSpotProvider extends ChangeNotifier {
  CampusSpotProvider({
    List<CampusSpot>? initialSpots,
    this.enableApi = true,
  }) : _allSpots = List<CampusSpot>.unmodifiable(initialSpots ?? _defaultSpots());

  final bool enableApi;
  static const Duration _timeout = Duration(seconds: 4);

  static List<CampusSpot> _defaultSpots() => const [
        CampusSpot(
          id: 'spot-fti',
          name: 'Fakultas Teknologi Informasi',
          subtitle: 'Gedung FTI – Kampus Limau Manis',
          category: SpotCategory.fakultas,
          distanceKm: 0.6,
          latitude: -0.9144,
          longitude: 100.4608,
        ),
        CampusSpot(
          id: 'spot-ft',
          name: 'Fakultas Teknik',
          subtitle: 'Gedung Teknik – Kampus Limau Manis',
          category: SpotCategory.fakultas,
          distanceKm: 0.8,
          latitude: -0.9122,
          longitude: 100.4622,
        ),
        CampusSpot(
          id: 'spot-fe',
          name: 'Fakultas Ekonomi',
          subtitle: 'Gedung Ekonomi – Kampus Limau Manis',
          category: SpotCategory.fakultas,
          distanceKm: 1.0,
          latitude: -0.9158,
          longitude: 100.4596,
        ),
        CampusSpot(
          id: 'spot-fh',
          name: 'Fakultas Hukum',
          subtitle: 'Gedung Hukum – Kampus Limau Manis',
          category: SpotCategory.fakultas,
          distanceKm: 1.1,
          latitude: -0.9165,
          longitude: 100.4578,
        ),
        CampusSpot(
          id: 'spot-perpus',
          name: 'Perpustakaan Pusat',
          subtitle: 'Gedung Perpustakaan – UNAND',
          category: SpotCategory.perpustakaan,
          distanceKm: 0.9,
          latitude: -0.9147,
          longitude: 100.4586,
        ),
        CampusSpot(
          id: 'spot-kantin-pusat',
          name: 'Kantin Pusat',
          subtitle: 'Area Kantin – UNAND',
          category: SpotCategory.kantin,
          distanceKm: 0.7,
          latitude: -0.9138,
          longitude: 100.4594,
        ),
        CampusSpot(
          id: 'spot-kantin-fti',
          name: 'Kantin FTI',
          subtitle: 'Dekat Gedung FTI – Kampus Limau Manis',
          category: SpotCategory.kantin,
          distanceKm: 0.6,
          latitude: -0.9141,
          longitude: 100.4611,
        ),
        CampusSpot(
          id: 'spot-gerbang-utama',
          name: 'Gerbang Utama UNAND',
          subtitle: 'Jl. Limau Manis',
          category: SpotCategory.gerbang,
          distanceKm: 1.2,
          latitude: -0.9154,
          longitude: 100.4508,
        ),
        CampusSpot(
          id: 'spot-gerbang-belakang',
          name: 'Gerbang Belakang UNAND',
          subtitle: 'Kampus Limau Manis',
          category: SpotCategory.gerbang,
          distanceKm: 1.5,
          latitude: -0.9102,
          longitude: 100.4655,
        ),
      ];

  List<CampusSpot> _allSpots;
  String _query = '';
  SpotCategory? _activeCategory;
  CampusSpot? _selectedSpot;
  SpotRole? _chosenRole;
  CampusSpot? _pickupSpot;
  CampusSpot? _destinationSpot;
  String _activeService = 'Antar Orang';
  FareEstimate? _currentEstimate;
  FareEstimateChange? _pendingEstimateChange;
  FareEstimateNotice? _activeFareNotice;
  String? _fareAlertMessage;
  String? _lastNotifiedFareSignature;
  DateTime? _lastNotifiedFareAt;
  bool _isLoading = false;

  void Function({
    required String notifId,
    required String title,
    required String body,
    required String pickup,
    required String destination,
    required int oldFare,
    required int newFare,
    required double distanceKm,
    required String service,
    required bool sentViaFcm,
  })? onFareChangeDispatched;

  List<CampusSpot> get allSpots => _allSpots;
  String get query => _query;
  SpotCategory? get activeCategory => _activeCategory;
  CampusSpot? get selectedSpot => _selectedSpot;
  SpotRole? get chosenRole => _chosenRole;
  CampusSpot? get pickupSpot => _pickupSpot;
  CampusSpot? get destinationSpot => _destinationSpot;
  String get activeService => _activeService;
  FareEstimate? get currentEstimate => _currentEstimate;
  FareEstimateNotice? get activeFareNotice => _activeFareNotice;
  String? get fareAlertMessage => _fareAlertMessage;
  bool get hasQuery => _query.isNotEmpty;
  bool get canConfirm => _selectedSpot != null;
  bool get isLoading => _isLoading;

  void setFareNotice(FareEstimateNotice? notice) {
    _activeFareNotice = notice;
    if (notice != null) {
      _activeService = notice.service;
      _pickupSpot = _findMatchingSpot(notice.pickup) ??
          CampusSpot(
            id: 'notice-pickup',
            name: notice.pickup,
            subtitle: 'Lokasi jemput',
            category: SpotCategory.gerbang,
            distanceKm: 0.6,
          );
      _destinationSpot = _findMatchingSpot(notice.destination) ??
          CampusSpot(
            id: 'notice-dest',
            name: notice.destination,
            subtitle: 'Lokasi tujuan',
            category: SpotCategory.gerbang,
            distanceKm: notice.distanceKm,
          );
      _currentEstimate = FareEstimate(
        distanceKm: notice.distanceKm,
        estimatedFare: notice.newFare,
        durationMinutes: notice.durationMinutes,
        service: notice.service,
        pickupName: notice.pickup,
        destinationName: notice.destination,
      );
    }
    notifyListeners();
  }

  FareEstimateChange? changeServiceForEstimate(String service) {
    final prevFare = _activeFareNotice?.newFare ?? _currentEstimate?.estimatedFare;
    _activeService = service;
    if (_pickupSpot != null && _destinationSpot != null) {
      _currentEstimate = FareEstimator.calculate(
        pickup: _pickupSpot!,
        destination: _destinationSpot!,
        service: _activeService,
      );
      if (_activeFareNotice != null && _currentEstimate != null) {
        _activeFareNotice = FareEstimateNotice(
          pickup: _currentEstimate!.pickupName,
          destination: _currentEstimate!.destinationName,
          service: _currentEstimate!.service,
          distanceKm: _currentEstimate!.distanceKm,
          durationMinutes: _currentEstimate!.durationMinutes,
          oldFare: prevFare,
          newFare: _currentEstimate!.estimatedFare,
        );
      }
    }
    notifyListeners();
    if (prevFare != null &&
        _currentEstimate != null &&
        prevFare != _currentEstimate!.estimatedFare) {
      notifyFareChangeToBackend(
        pickup: _currentEstimate!.pickupName,
        destination: _currentEstimate!.destinationName,
        oldFare: prevFare,
        newFare: _currentEstimate!.estimatedFare,
        distanceKm: _currentEstimate!.distanceKm,
        service: _currentEstimate!.service,
      );
      return FareEstimateChange(
        previousFare: prevFare,
        current: _currentEstimate!,
      );
    }
    return null;
  }

  void clearFareAlert() {
    if (_fareAlertMessage == null) return;
    _fareAlertMessage = null;
    notifyListeners();
  }

  CampusSpot? _findMatchingSpot(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final spot in _allSpots) {
      if (spot.id.toLowerCase() == normalized ||
          spot.name.toLowerCase() == normalized) {
        return spot;
      }
    }
    return null;
  }

  void applyNotificationPayload(Map<String, dynamic> data) {
    final rawSpotKey = (data['spotId'] ?? data['itemId'])?.toString().trim();
    if (rawSpotKey != null && rawSpotKey.isNotEmpty) {
      final matched = _findMatchingSpot(rawSpotKey);
      if (matched != null) {
        _selectedSpot = matched;
      }
    }

    final rawService = data['service']?.toString().trim();
    if (rawService != null && rawService.isNotEmpty) {
      _activeService = rawService;
    }

    final rawPickup = data['pickup']?.toString().trim();
    if (rawPickup != null && rawPickup.isNotEmpty) {
      _pickupSpot = _findMatchingSpot(rawPickup) ??
          CampusSpot(
            id: 'notif-pickup-${DateTime.now().millisecondsSinceEpoch}',
            name: rawPickup,
            subtitle: 'Dari notifikasi Firebase',
            category: SpotCategory.gerbang,
            distanceKm: 0.8,
          );
    }

    final rawDestination = data['destination']?.toString().trim();
    if (rawDestination != null && rawDestination.isNotEmpty) {
      _destinationSpot = _findMatchingSpot(rawDestination) ??
          CampusSpot(
            id: 'notif-dest-${DateTime.now().millisecondsSinceEpoch}',
            name: rawDestination,
            subtitle: 'Dari notifikasi Firebase',
            category: SpotCategory.gerbang,
            distanceKm: 1.0,
          );
    }

    _recalculateEstimate(trackChange: false);

    final oldFareNum = int.tryParse(data['oldFare']?.toString().trim() ?? '');
    final newFareNum = int.tryParse(data['newFare']?.toString().trim() ?? '');
    final distanceNum = double.tryParse(
      (data['distanceKm']?.toString().trim() ?? '').replaceAll(',', '.'),
    );
    final rawBody = data['body']?.toString().trim();

    if (oldFareNum != null && newFareNum != null) {
      _fareAlertMessage =
          'Estimasi tarif berubah dari ${FareEstimator.formatRupiah(oldFareNum)} menjadi ${FareEstimator.formatRupiah(newFareNum)}.';
    } else if (newFareNum != null) {
      _fareAlertMessage =
          'Estimasi tarif diperbarui menjadi ${FareEstimator.formatRupiah(newFareNum)}.';
    } else if (rawBody != null && rawBody.isNotEmpty) {
      _fareAlertMessage = rawBody;
    }

    final parsedBodyNotice =
        rawBody != null ? FareEstimateNotice.parseFromBody(rawBody) : null;
    if (rawPickup != null &&
        rawPickup.isNotEmpty &&
        rawDestination != null &&
        rawDestination.isNotEmpty) {
      final est = _currentEstimate;
      final effectiveDistance = distanceNum ?? est?.distanceKm ?? 1.2;
      final effectiveFare = newFareNum ?? est?.estimatedFare ?? 8000;
      _activeFareNotice = FareEstimateNotice(
        pickup: rawPickup,
        destination: rawDestination,
        service: _activeService,
        distanceKm: effectiveDistance,
        durationMinutes: est?.durationMinutes ??
            (effectiveDistance * 4).ceil().clamp(3, 45),
        oldFare: oldFareNum,
        newFare: effectiveFare,
      );
    } else if (parsedBodyNotice != null) {
      setFareNotice(parsedBodyNotice);
      return;
    } else if (_currentEstimate != null) {
      _activeFareNotice = FareEstimateNotice(
        pickup: _currentEstimate!.pickupName,
        destination: _currentEstimate!.destinationName,
        service: _currentEstimate!.service,
        distanceKm: _currentEstimate!.distanceKm,
        durationMinutes: _currentEstimate!.durationMinutes,
        oldFare: oldFareNum,
        newFare: newFareNum ?? _currentEstimate!.estimatedFare,
      );
    } else if (newFareNum != null) {
      _activeFareNotice = FareEstimateNotice(
        pickup: _pickupSpot?.name ?? 'Lokasi Jemput',
        destination: _destinationSpot?.name ?? 'Lokasi Tujuan',
        service: _activeService,
        distanceKm: distanceNum ?? 1.2,
        durationMinutes: ((distanceNum ?? 1.2) * 4).ceil().clamp(3, 45),
        oldFare: oldFareNum,
        newFare: newFareNum,
      );
    }

    notifyListeners();
  }

  void setActiveService(String service) {
    if (_activeService == service) return;
    _activeService = service;
    _recalculateEstimate(trackChange: false);
    notifyListeners();
  }

  FareEstimateChange? consumeEstimateChange() {
    final pending = _pendingEstimateChange;
    _pendingEstimateChange = null;
    return pending;
  }

  void _recalculateEstimate({required bool trackChange}) {
    final prev = _currentEstimate;
    if (_pickupSpot == null || _destinationSpot == null) {
      _currentEstimate = null;
      return;
    }
    if (_pickupSpot!.name.trim().toLowerCase() ==
        _destinationSpot!.name.trim().toLowerCase()) {
      _currentEstimate = null;
      return;
    }
    final next = FareEstimator.calculate(
      pickup: _pickupSpot!,
      destination: _destinationSpot!,
      service: _activeService,
    );
    _currentEstimate = next;
    if (trackChange && prev != null && prev.estimatedFare != next.estimatedFare) {
      _pendingEstimateChange = FareEstimateChange(
        previousFare: prev.estimatedFare,
        current: next,
      );
      notifyFareChangeToBackend(
        pickup: next.pickupName,
        destination: next.destinationName,
        oldFare: prev.estimatedFare,
        newFare: next.estimatedFare,
        distanceKm: next.distanceKm,
        service: next.service,
      );
    }
  }

  void notifyFareChangeToBackend({
    required String pickup,
    required String destination,
    required int oldFare,
    required int newFare,
    required double distanceKm,
    required String service,
  }) {
    if (!enableApi || oldFare == newFare) return;
    final now = DateTime.now();
    final signature = '$pickup|$destination|$oldFare|$newFare|$service';
    if (_lastNotifiedFareSignature == signature &&
        _lastNotifiedFareAt != null &&
        now.difference(_lastNotifiedFareAt!).inSeconds < 4) {
      return;
    }
    _lastNotifiedFareSignature = signature;
    _lastNotifiedFareAt = now;
    unawaited(
      _postFareChangedFcm(
        pickup: pickup,
        destination: destination,
        oldFare: oldFare,
        newFare: newFare,
        distanceKm: distanceKm,
        service: service,
      ),
    );
  }

  Future<void> _postFareChangedFcm({
    required String pickup,
    required String destination,
    required int oldFare,
    required int newFare,
    required double distanceKm,
    required String service,
  }) async {
    final distanceLabel = distanceKm.toStringAsFixed(1).replaceAll('.', ',');
    String notifId = 'fare-${DateTime.now().microsecondsSinceEpoch}';
    String title = 'Estimasi tarif berubah';
    String body =
        'Rute $pickup → $destination ($distanceLabel km): tarif $service berubah dari ${FareEstimator.formatRupiah(oldFare)} menjadi ${FareEstimator.formatRupiah(newFare)}.';
    bool sentViaFcm = false;

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/fcm/fare-changed');
      final res = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'userId': ApiConfig.currentUserId,
              'pickup': pickup,
              'destination': destination,
              'oldFare': oldFare,
              'newFare': newFare,
              'distanceKm': distanceKm,
              'service': service,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          sentViaFcm = decoded['sentViaFcm'] == true;
          final serverId = decoded['notifId']?.toString().trim();
          final serverTitle = decoded['title']?.toString().trim();
          final serverBody = decoded['body']?.toString().trim();
          if (serverId != null && serverId.isNotEmpty) notifId = serverId;
          if (serverTitle != null && serverTitle.isNotEmpty) title = serverTitle;
          if (serverBody != null && serverBody.isNotEmpty) body = serverBody;
        }
      }
    } catch (_) {
      sentViaFcm = false;
    }

    onFareChangeDispatched?.call(
      notifId: notifId,
      title: title,
      body: body,
      pickup: pickup,
      destination: destination,
      oldFare: oldFare,
      newFare: newFare,
      distanceKm: distanceKm,
      service: service,
      sentViaFcm: sentViaFcm,
    );
  }

  Future<void> loadSpots() async {
    if (!enableApi) return;
    _isLoading = true;
    notifyListeners();
    try {
      final spotsUri = Uri.parse('${ApiConfig.baseUrl}/campus-spots');
      final selUri = Uri.parse('${ApiConfig.baseUrl}/campus-spots/selection').replace(
        queryParameters: {'userId': ApiConfig.currentUserId},
      );
      final responses = await Future.wait([
        http.get(spotsUri).timeout(_timeout),
        http.get(selUri).timeout(_timeout),
      ]);

      final spotsRes = responses[0];
      if (spotsRes.statusCode == 200) {
        final decoded = jsonDecode(spotsRes.body) as List<dynamic>;
        if (decoded.isNotEmpty) {
          _allSpots = List<CampusSpot>.unmodifiable(
            decoded.map((e) => CampusSpot.fromJson(e as Map<String, dynamic>)),
          );
        }
      }

      final selRes = responses[1];
      if (selRes.statusCode == 200) {
        final map = jsonDecode(selRes.body) as Map<String, dynamic>;
        if (map['pickupSpot'] is Map<String, dynamic>) {
          _pickupSpot = CampusSpot.fromJson(map['pickupSpot'] as Map<String, dynamic>);
        }
        if (map['destinationSpot'] is Map<String, dynamic>) {
          _destinationSpot =
              CampusSpot.fromJson(map['destinationSpot'] as Map<String, dynamic>);
        }
        _recalculateEstimate(trackChange: false);
      }
    } catch (_) {
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<CampusSpot> get filteredSpots {
    final normalizedQuery = _query.trim().toLowerCase();
    return List<CampusSpot>.unmodifiable(
      _allSpots.where((spot) {
        if (_activeCategory != null && spot.category != _activeCategory) {
          return false;
        }
        if (normalizedQuery.isEmpty) return true;
        return spot.name.toLowerCase().contains(normalizedQuery) ||
            spot.subtitle.toLowerCase().contains(normalizedQuery) ||
            spot.category.label.toLowerCase().contains(normalizedQuery);
      }),
    );
  }

  Map<SpotCategory, List<CampusSpot>> get groupedSpots {
    final filtered = filteredSpots;
    final grouped = <SpotCategory, List<CampusSpot>>{};
    for (final category in SpotCategory.values) {
      final items = filtered.where((s) => s.category == category).toList();
      if (items.isNotEmpty) {
        grouped[category] = List<CampusSpot>.unmodifiable(items);
      }
    }
    return Map<SpotCategory, List<CampusSpot>>.unmodifiable(grouped);
  }

  bool get isNotFound => filteredSpots.isEmpty;

  void _clearSelectionIfFilteredOut() {
    if (_selectedSpot == null) return;
    final stillVisible = filteredSpots.any((s) => s.id == _selectedSpot!.id);
    if (!stillVisible) {
      _selectedSpot = null;
    }
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    _clearSelectionIfFilteredOut();
    notifyListeners();
  }

  void clearQuery() {
    if (_query.isEmpty) return;
    _query = '';
    _clearSelectionIfFilteredOut();
    notifyListeners();
  }

  void setCategory(SpotCategory? category) {
    if (_activeCategory == category) return;
    _activeCategory = category;
    _clearSelectionIfFilteredOut();
    notifyListeners();
  }

  void selectSpot(CampusSpot spot) {
    if (_selectedSpot?.id == spot.id) {
      _selectedSpot = null;
    } else {
      _selectedSpot = spot;
    }
    notifyListeners();
  }

  LocationSelectionResult? confirmRole(SpotRole role) {
    final spot = _selectedSpot;
    if (spot == null) return null;
    _chosenRole = role;
    if (role == SpotRole.pickup) {
      _pickupSpot = spot;
    } else {
      _destinationSpot = spot;
    }
    _recalculateEstimate(trackChange: true);
    notifyListeners();
    if (enableApi) {
      unawaited(_saveSelectionRemote(spot, role));
    }
    return LocationSelectionResult(spot: spot, role: role);
  }

  LocationSelectionResult confirmCustomLocation({
    required String name,
    required SpotRole role,
    required String source,
    double? latitude,
    double? longitude,
    String? subtitle,
  }) {
    final cleanedName = name.trim();
    final effectiveSubtitle = (subtitle != null && subtitle.trim().isNotEmpty)
        ? subtitle.trim()
        : (source == 'gps' ? 'Lokasi GPS saat ini' : 'Pin pada Peta');
    final spot = CampusSpot(
      id: '$source-${DateTime.now().millisecondsSinceEpoch}',
      name: cleanedName,
      subtitle: effectiveSubtitle,
      category: SpotCategory.gerbang,
      distanceKm: 0.0,
      latitude: latitude,
      longitude: longitude,
      source: source,
    );
    _chosenRole = role;
    if (role == SpotRole.pickup) {
      _pickupSpot = spot;
    } else {
      _destinationSpot = spot;
    }
    _recalculateEstimate(trackChange: true);
    notifyListeners();
    if (enableApi) {
      unawaited(_saveSelectionRemote(spot, role));
    }
    return LocationSelectionResult(spot: spot, role: role);
  }

  Future<void> _saveSelectionRemote(CampusSpot spot, SpotRole role) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/campus-spots/selection');
      await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'userId': ApiConfig.currentUserId,
              'spotId': spot.id,
              'role': role.name,
              'name': spot.name,
              'subtitle': spot.subtitle,
              'latitude': spot.latitude,
              'longitude': spot.longitude,
              'source': spot.source,
            }),
          )
          .timeout(_timeout);
    } catch (_) {
    }
  }

  void resetBrowsingState() {
    _query = '';
    _activeCategory = null;
    _selectedSpot = null;
    _chosenRole = null;
    _fareAlertMessage = null;
    notifyListeners();
  }
}
