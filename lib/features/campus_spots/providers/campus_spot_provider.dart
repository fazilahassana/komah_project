import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
import '../models/campus_spot.dart';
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
        ),
        CampusSpot(
          id: 'spot-ft',
          name: 'Fakultas Teknik',
          subtitle: 'Gedung Teknik – Kampus Limau Manis',
          category: SpotCategory.fakultas,
          distanceKm: 0.8,
        ),
        CampusSpot(
          id: 'spot-fe',
          name: 'Fakultas Ekonomi',
          subtitle: 'Gedung Ekonomi – Kampus Limau Manis',
          category: SpotCategory.fakultas,
          distanceKm: 1.0,
        ),
        CampusSpot(
          id: 'spot-fh',
          name: 'Fakultas Hukum',
          subtitle: 'Gedung Hukum – Kampus Limau Manis',
          category: SpotCategory.fakultas,
          distanceKm: 1.1,
        ),
        // Perpustakaan
        CampusSpot(
          id: 'spot-perpus',
          name: 'Perpustakaan Pusat',
          subtitle: 'Gedung Perpustakaan – UNAND',
          category: SpotCategory.perpustakaan,
          distanceKm: 0.9,
        ),
        // Kantin (dummy)
        CampusSpot(
          id: 'spot-kantin-pusat',
          name: 'Kantin Pusat',
          subtitle: 'Area Kantin – UNAND',
          category: SpotCategory.kantin,
          distanceKm: 0.7,
        ),
        // Kantin FTI (dummy)
        CampusSpot(
          id: 'spot-kantin-fti',
          name: 'Kantin FTI',
          subtitle: 'Dekat Gedung FTI – Kampus Limau Manis',
          category: SpotCategory.kantin,
          distanceKm: 0.6,
        ),
        // Gerbang (dummy)
        CampusSpot(
          id: 'spot-gerbang-utama',
          name: 'Gerbang Utama UNAND',
          subtitle: 'Jl. Limau Manis',
          category: SpotCategory.gerbang,
          distanceKm: 1.2,
        ),
        // Gerbang belakang (dummy)
        CampusSpot(
          id: 'spot-gerbang-belakang',
          name: 'Gerbang Belakang UNAND',
          subtitle: 'Kampus Limau Manis',
          category: SpotCategory.gerbang,
          distanceKm: 1.5,
        ),
      ];

  List<CampusSpot> _allSpots;
  String _query = '';
  SpotCategory? _activeCategory;
  CampusSpot? _selectedSpot;
  SpotRole? _chosenRole;
  CampusSpot? _pickupSpot;
  CampusSpot? _destinationSpot;
  bool _isLoading = false;

  List<CampusSpot> get allSpots => _allSpots;
  String get query => _query;
  SpotCategory? get activeCategory => _activeCategory;
  CampusSpot? get selectedSpot => _selectedSpot;
  SpotRole? get chosenRole => _chosenRole;
  CampusSpot? get pickupSpot => _pickupSpot;
  CampusSpot? get destinationSpot => _destinationSpot;
  bool get hasQuery => _query.isNotEmpty;
  bool get canConfirm => _selectedSpot != null;
  bool get isLoading => _isLoading;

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
    notifyListeners();
  }
}
