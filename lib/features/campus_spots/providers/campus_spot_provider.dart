import 'package:flutter/foundation.dart';
import '../models/campus_spot.dart';
import '../models/spot_role.dart';

/// Layer interaksi fitur Titik Populer Kampus (09b & 09c).
class CampusSpotProvider extends ChangeNotifier {
  CampusSpotProvider({List<CampusSpot>? initialSpots})
      : _allSpots = List<CampusSpot>.unmodifiable(initialSpots ?? _defaultSpots());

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

  final List<CampusSpot> _allSpots;
  String _query = '';
  SpotCategory? _activeCategory;
  CampusSpot? _selectedSpot;
  SpotRole? _chosenRole;
  CampusSpot? _pickupSpot;
  CampusSpot? _destinationSpot;

  List<CampusSpot> get allSpots => _allSpots;
  String get query => _query;
  SpotCategory? get activeCategory => _activeCategory;
  CampusSpot? get selectedSpot => _selectedSpot;
  SpotRole? get chosenRole => _chosenRole;
  CampusSpot? get pickupSpot => _pickupSpot;
  CampusSpot? get destinationSpot => _destinationSpot;
  bool get hasQuery => _query.isNotEmpty;
  bool get canConfirm => _selectedSpot != null;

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

  /// Menyimpan titik terpilih sebagai Lokasi Jemput atau Tujuan.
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
    return LocationSelectionResult(spot: spot, role: role);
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
