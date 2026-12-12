import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
import '../models/campus_spot.dart';
import '../models/fare_estimate.dart';
import '../models/spot_role.dart';

/// Layer interaksi fitur Titik Populer Kampus (09b & 09c).
class CampusSpotProvider extends ChangeNotifier {
  CampusSpotProvider({
    List<CampusSpot>? initialSpots,
    this.enableApi = true,
  }) : _allSpots = List<CampusSpot>.unmodifiable(initialSpots ?? _defaultSpots());

  final bool enableApi;
  static const Duration _timeout = Duration(seconds: 4);

  static List<CampusSpot> _defaultSpots() => const [
        // Fakultas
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
        // Perpustakaan
        CampusSpot(
          id: 'spot-perpus',
          name: 'Perpustakaan Pusat',
          subtitle: 'Gedung Perpustakaan – UNAND',
          category: SpotCategory.perpustakaan,
          distanceKm: 0.9,
          latitude: -0.9147,
          longitude: 100.4586,
        ),
        // Kantin (dummy)
        CampusSpot(
          id: 'spot-kantin-pusat',
          name: 'Kantin Pusat',
          subtitle: 'Area Kantin – UNAND',
          category: SpotCategory.kantin,
          distanceKm: 0.7,
          latitude: -0.9138,
          longitude: 100.4594,
        ),
        // Kantin FTI (dummy)
        CampusSpot(
          id: 'spot-kantin-fti',
          name: 'Kantin FTI',
          subtitle: 'Dekat Gedung FTI – Kampus Limau Manis',
          category: SpotCategory.kantin,
          distanceKm: 0.6,
          latitude: -0.9141,
          longitude: 100.4611,
        ),
        // Gerbang (dummy)
        CampusSpot(
          id: 'spot-gerbang-utama',
          name: 'Gerbang Utama UNAND',
          subtitle: 'Jl. Limau Manis',
          category: SpotCategory.gerbang,
          distanceKm: 1.2,
          latitude: -0.9154,
          longitude: 100.4508,
        ),
        // Gerbang belakang (dummy)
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
  String? _fareAlertMessage;
  bool _isLoading = false;

  List<CampusSpot> get allSpots => _allSpots;
  String get query => _query;
  SpotCategory? get activeCategory => _activeCategory;
  CampusSpot? get selectedSpot => _selectedSpot;
  SpotRole? get chosenRole => _chosenRole;
  CampusSpot? get pickupSpot => _pickupSpot;
  CampusSpot? get destinationSpot => _destinationSpot;
  String get activeService => _activeService;
  FareEstimate? get currentEstimate => _currentEstimate;
  String? get fareAlertMessage => _fareAlertMessage;
  bool get hasQuery => _query.isNotEmpty;
  bool get canConfirm => _selectedSpot != null;
  bool get isLoading => _isLoading;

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

  /// Menerapkan payload Custom data dari notifikasi FCM Firebase Console ke state Modul 2.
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
    }
  }

  /// Mengambil daftar titik populer kampus dan pilihan terakhir dari MySQL.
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
      // Tetap gunakan data bawaan jika server tidak terjangkau.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menerapkan kategori aktif dan kata kunci pencarian sekaligus.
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

  /// Mengelompokkan hasil filter sesuai urutan grup yang konsisten.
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

  /// Memilih atau membatalkan pilihan titik (toggle jika mengetuk item yang sama).
  void selectSpot(CampusSpot spot) {
    if (_selectedSpot?.id == spot.id) {
      _selectedSpot = null;
    } else {
      _selectedSpot = spot;
    }
    notifyListeners();
  }

  /// Menyimpan titik terpilih sebagai Lokasi Jemput atau Tujuan ke state dan MySQL.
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

  /// Menyimpan lokasi kustom dari GPS atau pin Maps sebagai Lokasi Jemput atau Tujuan (FR-05).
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
      // Abaikan jika offline.
    }
  }

  /// Mengatur ulang filter & pilihan saat membuka ulang layar tanpa menghapus hasil tersimpan.
  void resetBrowsingState() {
    _query = '';
    _activeCategory = null;
    _selectedSpot = null;
    _chosenRole = null;
    _fareAlertMessage = null;
    notifyListeners();
  }
}
