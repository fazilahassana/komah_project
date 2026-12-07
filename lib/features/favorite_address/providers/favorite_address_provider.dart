import 'dart:async';

import 'package:flutter/foundation.dart';
import '../models/favorite_address.dart';

/// Status proses asinkron fitur Alamat Favorit.
enum AddressStatus { idle, saving, saved, deleting, deleted }

/// Layer interaksi (state, validasi, simulasi loading, tambah/ubah/hapus/undo).
class FavoriteAddressProvider extends ChangeNotifier {
  FavoriteAddressProvider({List<FavoriteAddress>? initialAddresses})
      : _addresses = List<FavoriteAddress>.from(initialAddresses ?? _defaultSeed());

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
  FavoriteAddress? _selected;
  FavoriteAddress? _lastDeleted;
  int? _lastDeletedIndex;
  bool _showDeletedBanner = false;
  Timer? _undoTimer;

  // State form alamat (25b)
  String _formLabel = defaultLabel;
  String _formFullAddress = '';
  String _formDetail = '';
  String? _fullAddressError;

  List<FavoriteAddress> get addresses => List<FavoriteAddress>.unmodifiable(_addresses);
  AddressStatus get status => _status;
  bool get isEditMode => _isEditMode;
  FavoriteAddress? get selected => _selected;
  FavoriteAddress? get lastDeleted => _lastDeleted;
  int? get lastDeletedIndex => _lastDeletedIndex;
  bool get showDeletedBanner => _showDeletedBanner;
  bool get isEmpty => _addresses.isEmpty;

  String get formLabel => _formLabel;
  String get formFullAddress => _formFullAddress;
  String get formDetail => _formDetail;
  String? get fullAddressError => _fullAddressError;
  bool get hasFullAddress => _formFullAddress.isNotEmpty;
  int get detailLength => _formDetail.length;

  /// Menyiapkan form untuk menambah alamat baru (default label: Lainnya).
  void prepareAdd() {
    _isEditMode = false;
    _selected = null;
    _formLabel = defaultLabel;
    _formFullAddress = '';
    _formDetail = '';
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
    _fullAddressError = null;
    notifyListeners();
  }

  /// Menerapkan alamat hasil pilihan peta dan menghapus pesan error.
  void applyMapAddress(String address) {
    _formFullAddress = address.trim();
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

  /// Menyimpan atau memperbarui alamat dengan simulasi loading 2 detik.
  Future<void> saveAddress({
    String? label,
    String? fullAddress,
    String? detail,
  }) async {
    _status = AddressStatus.saving;
    notifyListeners();

    await Future<void>.delayed(const Duration(seconds: 2));

    final effectiveLabel = label ?? _formLabel;
    final effectiveAddress = (fullAddress ?? _formFullAddress).trim();
    final rawDetail = (detail ?? _formDetail).trim();
    final effectiveDetail = rawDetail.isEmpty ? null : rawDetail;

    if (_isEditMode && _selected != null) {
      final index = _addresses.indexWhere((item) => item.id == _selected!.id);
      final updated = _selected!.copyWith(
        label: effectiveLabel,
        fullAddress: effectiveAddress,
        detail: effectiveDetail,
      );
      if (index != -1) {
        _addresses[index] = updated;
      }
      _selected = updated;
    } else {
      final created = FavoriteAddress(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        label: effectiveLabel,
        fullAddress: effectiveAddress,
        detail: effectiveDetail,
      );
      _addresses.add(created);
      _selected = created;
    }

    _status = AddressStatus.saved;
    notifyListeners();
  }

  /// Alamat tidak bisa dihapus jika sedang dipakai pada pesanan berjalan.
  bool canDelete(FavoriteAddress address) => !address.isInUse;

  /// Menghapus alamat dengan simulasi loading 2 detik lalu memicu banner 5 detik.
  Future<void> deleteAddress(FavoriteAddress address) async {
    _undoTimer?.cancel();
    _status = AddressStatus.deleting;
    notifyListeners();

    await Future<void>.delayed(const Duration(seconds: 2));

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

  /// Mengembalikan alamat yang baru dihapus ke posisi indeks semula.
  void undoDelete() {
    _undoTimer?.cancel();
    final item = _lastDeleted;
    final index = _lastDeletedIndex;
    if (item != null && index != null && !_addresses.any((e) => e.id == item.id)) {
      final safeIndex = index.clamp(0, _addresses.length);
      _addresses.insert(safeIndex, item);
    }
    _lastDeleted = null;
    _lastDeletedIndex = null;
    _showDeletedBanner = false;
    _status = AddressStatus.idle;
    notifyListeners();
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
