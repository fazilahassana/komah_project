import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
import '../models/favorite_address.dart';

/// Status proses asinkron fitur Alamat Favorit.
enum AddressStatus { idle, saving, saved, deleting, deleted }

/// Layer interaksi (state, validasi, sinkronisasi MySQL, loading, undo).
class FavoriteAddressProvider extends ChangeNotifier {
  FavoriteAddressProvider({
    List<FavoriteAddress>? initialAddresses,
    this.enableApi = true,
  }) : _addresses = List<FavoriteAddress>.from(initialAddresses ?? _defaultSeed());

  final bool enableApi;

  static const Duration _timeout = Duration(seconds: 4);

  static const List<String> labelOptions = [
    'Kos',
    'Kampus',
    'Kantin',
    'Rumah',
    'Lainnya',
  ];

  static const String defaultLabel = 'Lainnya';

  static List<FavoriteAddress> _defaultSeed() => const [
        FavoriteAddress(
          id: '1',
          label: 'Kos',
          fullAddress: 'Kos FTI UNAND',
          isInUse: false,
        ),
        FavoriteAddress(
          id: '2',
          label: 'Kampus',
          fullAddress: 'Gedung E UNAND',
          isInUse: true,
        ),
        FavoriteAddress(
          id: '3',
          label: 'Kantin',
          fullAddress: 'Kantin Pusat UNAND',
          isInUse: false,
        ),
      ];

  final List<FavoriteAddress> _addresses;
  AddressStatus _status = AddressStatus.idle;
  bool _isEditMode = false;
  bool _isLoading = false;
  FavoriteAddress? _selected;
  FavoriteAddress? _lastDeleted;
  int? _lastDeletedIndex;
  bool _showDeletedBanner = false;
  Timer? _undoTimer;

  // State form alamat (25b)
  String _formLabel = defaultLabel;
  String _formFullAddress = '';
  String _formDetail = '';
  double? _formLatitude;
  double? _formLongitude;
  String? _fullAddressError;

  List<FavoriteAddress> get addresses => List<FavoriteAddress>.unmodifiable(_addresses);
  AddressStatus get status => _status;
  bool get isEditMode => _isEditMode;
  bool get isLoading => _isLoading;
  FavoriteAddress? get selected => _selected;
  FavoriteAddress? get lastDeleted => _lastDeleted;
  int? get lastDeletedIndex => _lastDeletedIndex;
  bool get showDeletedBanner => _showDeletedBanner;
  bool get isEmpty => _addresses.isEmpty;

  String get formLabel => _formLabel;
  String get formFullAddress => _formFullAddress;
  String get formDetail => _formDetail;
  double? get formLatitude => _formLatitude;
  double? get formLongitude => _formLongitude;
  String? get fullAddressError => _fullAddressError;
  bool get hasFullAddress => _formFullAddress.isNotEmpty;
  int get detailLength => _formDetail.length;

  /// Mengambil daftar alamat favorit dari backend MySQL (fallback ke data lokal bila offline).
  Future<void> loadAddresses() async {
    if (!enableApi) return;
    _isLoading = true;
    notifyListeners();
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/favorite-addresses').replace(
        queryParameters: {'userId': ApiConfig.currentUserId},
      );
      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as List<dynamic>;
        _addresses
          ..clear()
          ..addAll(
            decoded.map((e) => FavoriteAddress.fromJson(e as Map<String, dynamic>)),
          );
      }
    } catch (_) {
      // Tetap gunakan daftar in-memory jika server MySQL belum aktif.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menyiapkan form untuk menambah alamat baru (default label: Lainnya).
  void prepareAdd() {
    _isEditMode = false;
    _selected = null;
    _formLabel = defaultLabel;
    _formFullAddress = '';
    _formDetail = '';
    _formLatitude = null;
    _formLongitude = null;
    _fullAddressError = null;
    _status = AddressStatus.idle;
    notifyListeners();
  }

  /// Menyiapkan form untuk mengubah alamat yang dipilih.
  void prepareEdit(FavoriteAddress address) {
    _isEditMode = true;
    _selected = address;
    _formLabel = labelOptions.contains(address.label) ? address.label : defaultLabel;
    _formFullAddress = address.fullAddress;
    _formDetail = address.detail ?? '';
    _formLatitude = address.latitude;
    _formLongitude = address.longitude;
    _fullAddressError = null;
    _status = AddressStatus.idle;
    notifyListeners();
  }

  void setFormLabel(String value) {
    if (_formLabel == value) return;
    _formLabel = value;
    notifyListeners();
  }

  void updateFormFullAddress(String value) {
    final hadError = _fullAddressError != null;
    final emptyChanged = value.isEmpty != _formFullAddress.isEmpty;
    _formFullAddress = value;
    _fullAddressError = null;
    if (hadError || emptyChanged) {
      notifyListeners();
    }
  }

  void clearFormFullAddress() {
    _formFullAddress = '';
    _formLatitude = null;
    _formLongitude = null;
    _fullAddressError = null;
    notifyListeners();
  }

  /// Menerapkan alamat hasil pilihan peta beserta koordinat opsional dan menghapus error.
  void applyMapAddress(
    String address, {
    double? latitude,
    double? longitude,
  }) {
    _formFullAddress = address.trim();
    if (latitude != null) _formLatitude = latitude;
    if (longitude != null) _formLongitude = longitude;
    _fullAddressError = null;
    notifyListeners();
  }

  void updateFormDetail(String value) {
    if (_formDetail == value) return;
    _formDetail = value;
    notifyListeners();
  }

  /// Mengembalikan pesan error jika kosong atau hanya spasi.
  String? validateFullAddress(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Alamat lengkap wajib diisi';
    }
    return null;
  }

  bool validateForm() {
    _fullAddressError = validateFullAddress(_formFullAddress);
    notifyListeners();
    return _fullAddressError == null;
  }

  /// Menyimpan atau memperbarui alamat ke MySQL dengan animasi proses 2 detik.
  Future<void> saveAddress({
    String? label,
    String? fullAddress,
    String? detail,
    double? latitude,
    double? longitude,
  }) async {
    _status = AddressStatus.saving;
    notifyListeners();

    final effectiveLabel = label ?? _formLabel;
    final effectiveAddress = (fullAddress ?? _formFullAddress).trim();
    final rawDetail = (detail ?? _formDetail).trim();
    final effectiveDetail = rawDetail.isEmpty ? null : rawDetail;
    final effectiveLat = latitude ?? _formLatitude;
    final effectiveLng = longitude ?? _formLongitude;

    FavoriteAddress? synced;
    Future<void> syncRemote() async {
      if (!enableApi) return;
      try {
        final payload = jsonEncode({
          'userId': ApiConfig.currentUserId,
          'label': effectiveLabel,
          'fullAddress': effectiveAddress,
          'detail': effectiveDetail,
          'latitude': effectiveLat,
          'longitude': effectiveLng,
        });
        final headers = {'Content-Type': 'application/json'};

        if (_isEditMode && _selected != null) {
          final uri = Uri.parse(
            '${ApiConfig.baseUrl}/favorite-addresses/${Uri.encodeComponent(_selected!.id)}',
          );
          final res = await http.put(uri, headers: headers, body: payload).timeout(_timeout);
          if (res.statusCode == 200) {
            synced = FavoriteAddress.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
          }
        } else {
          final uri = Uri.parse('${ApiConfig.baseUrl}/favorite-addresses');
          final res = await http.post(uri, headers: headers, body: payload).timeout(_timeout);
          if (res.statusCode == 201 || res.statusCode == 200) {
            synced = FavoriteAddress.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
          }
        }
      } catch (_) {
        // Fallback lokal jika server offline.
      }
    }

    await Future.wait([
      syncRemote(),
      Future<void>.delayed(const Duration(seconds: 2)),
    ]);

    if (_isEditMode && _selected != null) {
      final index = _addresses.indexWhere((item) => item.id == _selected!.id);
      final updated = synced ??
          _selected!.copyWith(
            label: effectiveLabel,
            fullAddress: effectiveAddress,
            detail: effectiveDetail,
            latitude: effectiveLat,
            longitude: effectiveLng,
          );
      if (index != -1) {
        _addresses[index] = updated;
      }
      _selected = updated;
    } else {
      final created = synced ??
          FavoriteAddress(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            label: effectiveLabel,
            fullAddress: effectiveAddress,
            detail: effectiveDetail,
            latitude: effectiveLat,
            longitude: effectiveLng,
          );
      _addresses.add(created);
      _selected = created;
    }

    _status = AddressStatus.saved;
    notifyListeners();
  }

  /// Alamat tidak bisa dihapus jika sedang dipakai pada pesanan berjalan.
  bool canDelete(FavoriteAddress address) => !address.isInUse;

  /// Menghapus alamat dari MySQL dengan animasi proses 2 detik lalu memicu banner 5 detik.
  Future<void> deleteAddress(FavoriteAddress address) async {
    _undoTimer?.cancel();
    _status = AddressStatus.deleting;
    notifyListeners();

    Future<void> deleteRemote() async {
      if (!enableApi) return;
      try {
        final uri = Uri.parse(
          '${ApiConfig.baseUrl}/favorite-addresses/${Uri.encodeComponent(address.id)}',
        );
        await http.delete(uri).timeout(_timeout);
      } catch (_) {
        // Abaikan jika offline agar alur lokal tetap berjalan.
      }
    }

    await Future.wait([
      deleteRemote(),
      Future<void>.delayed(const Duration(seconds: 2)),
    ]);

    final index = _addresses.indexWhere((item) => item.id == address.id);
    if (index != -1) {
      _lastDeleted = _addresses.removeAt(index);
      _lastDeletedIndex = index;
      _showDeletedBanner = true;
      _status = AddressStatus.deleted;
      _undoTimer = Timer(const Duration(seconds: 5), () {
        _showDeletedBanner = false;
        _lastDeleted = null;
        _lastDeletedIndex = null;
        _status = AddressStatus.idle;
        notifyListeners();
      });
    } else {
      _status = AddressStatus.idle;
    }
    notifyListeners();
  }

  /// Mengembalikan alamat yang baru dihapus ke posisi indeks semula dan memulihkan di MySQL.
  void undoDelete() {
    _undoTimer?.cancel();
    final item = _lastDeleted;
    final index = _lastDeletedIndex;
    if (item != null && index != null && !_addresses.any((e) => e.id == item.id)) {
      final safeIndex = index.clamp(0, _addresses.length);
      _addresses.insert(safeIndex, item);
      if (enableApi) {
        unawaited(_restoreRemote(item, safeIndex));
      }
    }
    _lastDeleted = null;
    _lastDeletedIndex = null;
    _showDeletedBanner = false;
    _status = AddressStatus.idle;
    notifyListeners();
  }

  Future<void> _restoreRemote(FavoriteAddress item, int sortOrder) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/favorite-addresses/restore');
      await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(
              item.toJson(userId: ApiConfig.currentUserId, sortOrder: sortOrder),
            ),
          )
          .timeout(_timeout);
    } catch (_) {
      // Abaikan jika server sedang tidak tersedia.
    }
  }

  void resetStatus() {
    _status = AddressStatus.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    super.dispose();
  }
}
