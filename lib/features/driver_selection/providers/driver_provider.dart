import 'package:flutter/foundation.dart';
import 'package:komah_project/features/driver_selection/models/driver_profile.dart';
import 'package:komah_project/models/order.dart';
import 'package:komah_project/repositories/order_repository.dart';

enum DriverLoadState { loading, loaded, empty, error }

/// State modul Pilih Driver. Daftar driver masih dummy (belum ada endpoint
/// driver di backend) dan favorit hanya disimpan di memori.
class DriverProvider extends ChangeNotifier {
  /// Untuk menguji tampilan "gagal memuat" dan "tidak ada driver".
  bool forceError = false;
  bool forceEmpty = false;

  static const List<DriverProfile> _catalog = [
    DriverProfile(
      id: '1',
      name: 'Budi',
      rating: 4.8,
      campus: 'Mahasiswa UNAND',
      vehicle: 'Honda Beat',
      plate: 'BA 2418 XX',
      experienceYears: 2,
      distanceKm: 0.8,
      etaMin: 3,
      etaMax: 5,
      review: 'Motornya bersih, orangnya ramah, dan selalu tepat waktu.',
    ),
    DriverProfile(
      id: '2',
      name: 'Rizky',
      rating: 4.7,
      campus: 'Mahasiswa UNAND',
      vehicle: 'Yamaha Mio M3',
      plate: 'BA 3377 XX',
      experienceYears: 1,
      distanceKm: 1.5,
      etaMin: 5,
      etaMax: 7,
      review: 'Ramah banget dan pintar cari jalan supaya tidak macet.',
    ),
    DriverProfile(
      id: '3',
      name: 'Nadia',
      rating: 4.9,
      campus: 'Mahasiswa UNAND',
      vehicle: 'Honda Scoopy',
      plate: 'BA 1906 XX',
      experienceYears: 2,
      distanceKm: 1.1,
      etaMin: 4,
      etaMax: 6,
      review: 'Berkendara pelan dan nyaman, helm selalu bersih.',
    ),
    DriverProfile(
      id: '4',
      name: 'Fahri',
      rating: 4.6,
      campus: 'Mahasiswa UNAND',
      vehicle: 'Honda Vario',
      plate: 'BA 9012 XX',
      experienceYears: 1,
      distanceKm: 1.2,
      etaMin: 6,
      etaMax: 8,
      review: 'Ramah banget, jalannya pintar menghindari macet.',
      availability: DriverAvailability.busy,
    ),
  ];

  static DriverProfile get defaultDriver => _catalog.first;

  static DriverProfile? findById(String? id) {
    final trimmed = id?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    for (final driver in _catalog) {
      if (driver.id == trimmed) return driver;
    }
    return null;
  }

  static DriverProfile? findByName(String? name) {
    final lower = name?.trim().toLowerCase();
    if (lower == null || lower.isEmpty) return null;
    for (final driver in _catalog) {
      if (driver.name.toLowerCase() == lower) return driver;
    }
    return null;
  }

  final Set<String> _favoriteIds = {'1', '3'};
  final Map<int, DriverProfile> _assignedDrivers = {};
  DriverLoadState _state = DriverLoadState.loading;
  List<DriverProfile> _drivers = const [];

  DriverLoadState get state => _state;
  List<DriverProfile> get drivers => _drivers;

  DriverProfile? assignedDriverFor(int? orderId) =>
      orderId == null ? null : _assignedDrivers[orderId];

  Future<void> loadDrivers() async {
    _state = DriverLoadState.loading;
    notifyListeners();
    try {
      await Future.delayed(const Duration(milliseconds: 1000));
      if (forceError) throw Exception('Gagal memuat driver');
      _drivers = forceEmpty ? const [] : List.of(_catalog);
      _state = _drivers.isEmpty
          ? DriverLoadState.empty
          : DriverLoadState.loaded;
    } catch (_) {
      _state = DriverLoadState.error;
    }
    notifyListeners();
  }

  /// Mencari driver tersedia terdekat. Mengembalikan null kalau tidak ada.
  Future<DriverProfile?> findNearestDriver() async {
    await Future.delayed(const Duration(seconds: 2));
    if (forceError) throw Exception('Gagal mencari driver');
    if (forceEmpty) return null;
    final available = _catalog.where((d) => d.isAvailable).toList()
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return available.isEmpty ? null : available.first;
  }

  /// Menetapkan driver untuk pesanan.
  ///
  /// CATATAN: backend belum punya kolom driver, jadi yang tersimpan di
  /// server hanya perubahan status "Menunggu Driver" menjadi
  /// "Driver Ditemukan" (lewat `advanceStatus`). Identitas driver hanya
  /// hidup di aplikasi selama alur ini berjalan.
  Future<Order> assignDriver(Order order, DriverProfile driver) async {
    if (!driver.isAvailable) {
      throw Exception('Driver sedang mengantar pesanan lain.');
    }
    final id = order.id;
    if (id == null) {
      throw Exception('Pesanan belum tersimpan di server.');
    }
    // Jangan memajukan status lagi kalau driver sudah ditemukan sebelumnya.
    _assignedDrivers[id] = driver;
    if (order.progress != OrderProgress.waiting) {
      notifyListeners();
      return order;
    }
    final updated = await OrderRepository().advanceStatus(id);
    notifyListeners();
    return updated;
  }

  bool isFavorite(String id) => _favoriteIds.contains(id);

  List<DriverProfile> get favorites =>
      _catalog.where((d) => _favoriteIds.contains(d.id)).toList();

  /// Driver tersedia yang belum difavoritkan.
  List<DriverProfile> get suggestions => _catalog
      .where((d) => d.isAvailable && !_favoriteIds.contains(d.id))
      .toList();

  void addFavorite(String id) {
    if (_favoriteIds.add(id)) notifyListeners();
  }

  void removeFavorite(String id) {
    if (_favoriteIds.remove(id)) notifyListeners();
  }

  void toggleFavorite(String id) {
    isFavorite(id) ? removeFavorite(id) : addFavorite(id);
  }
}
