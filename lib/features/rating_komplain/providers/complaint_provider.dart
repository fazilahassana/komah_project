import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
import '../models/complaint.dart';
import '../models/m5_order_info.dart';

/// Provider untuk mengelola data Komplain (FR-18) ke REST API MySQL dan memantau perubahan status.
class ComplaintProvider extends ChangeNotifier {
  static const Duration _timeout = Duration(seconds: 6);

  /// 5 kategori resmi komplain sesuai desain Figma M5.11–M5.13.
  static const List<String> categoryOptions = [
    'Driver tidak sopan',
    'Pesanan tidak sesuai',
    'Terlambat',
    'Tarif tidak sesuai',
    'Lainnya',
  ];

  final List<ComplaintItem> _complaints = [];
  final List<M5OrderInfo> _eligibleOrders = [];
  final Map<int, String> _knownStatuses = {};
  bool _hasLoadedOnce = false;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  Timer? _pollTimer;

  /// Callback yang dipicu saat status komplain berubah (memunculkan notifikasi heads-up bersuara).
  void Function(ComplaintItem updated)? onComplaintStatusChanged;

  List<ComplaintItem> get complaints =>
      List<ComplaintItem>.unmodifiable(_complaints);
  List<M5OrderInfo> get eligibleOrders =>
      List<M5OrderInfo>.unmodifiable(_eligibleOrders);
  M5OrderInfo? get referenceOrder =>
      _eligibleOrders.isNotEmpty ? _eligibleOrders.first : null;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => _complaints.isEmpty;

  /// Mulai polling ringan (setiap 5 detik) untuk mendeteksi perubahan status komplain dari server.
  void startStatusPolling() {
    if (_pollTimer != null) return;
    _pollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => refreshStatusesSilently(),
    );
  }

  void stopStatusPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// Muat daftar komplain milik user dari MySQL (GET /complaints).
  Future<void> loadComplaints() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/complaints').replace(
        queryParameters: {'userId': ApiConfig.currentUserId},
      );
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as List<dynamic>;
        final fetched = decoded
            .map((e) => ComplaintItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _applyFetchedList(fetched, emitStatusChange: _hasLoadedOnce);
        _hasLoadedOnce = true;
      } else {
        _errorMessage =
            _extractError(response.body, 'Gagal memuat daftar komplain.');
      }

      await fetchEligibleOrders();
    } catch (_) {
      _errorMessage = 'Tidak dapat terhubung ke server KOMah API.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Cek pembaruan status komplain secara diam-diam di background.
  Future<void> refreshStatusesSilently() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/complaints').replace(
        queryParameters: {'userId': ApiConfig.currentUserId},
      );
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return;

      final decoded = jsonDecode(response.body) as List<dynamic>;
      final fetched = decoded
          .map((e) => ComplaintItem.fromJson(e as Map<String, dynamic>))
          .toList();
      final changed =
          _applyFetchedList(fetched, emitStatusChange: _hasLoadedOnce);
      _hasLoadedOnce = true;
      if (changed) {
        notifyListeners();
      }
    } catch (_) {}
  }

  bool _applyFetchedList(
    List<ComplaintItem> fetched, {
    required bool emitStatusChange,
  }) {
    var hasChanges = _complaints.length != fetched.length;
    for (final item in fetched) {
      final previousStatus = _knownStatuses[item.id];
      if (previousStatus != null && previousStatus != item.status) {
        hasChanges = true;
        if (emitStatusChange) {
          onComplaintStatusChanged?.call(item);
        }
      }
      _knownStatuses[item.id] = item.status;
    }
    _complaints
      ..clear()
      ..addAll(fetched);
    return hasChanges;
  }

  /// Ambil daftar pesanan nyata beserta driver yang dipilih pada Modul 3 (`/m5/user-orders`).
  Future<List<M5OrderInfo>> fetchEligibleOrders() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/m5/user-orders').replace(
        queryParameters: {'userId': ApiConfig.currentUserId},
      );
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        _eligibleOrders
          ..clear()
          ..addAll(
            list.map((e) => M5OrderInfo.fromJson(e as Map<String, dynamic>)),
          );
        notifyListeners();
      }
    } catch (_) {}
    return eligibleOrders;
  }

  /// Cari komplain berdasarkan ID numerik.
  ComplaintItem? findById(int id) {
    for (final item in _complaints) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Cari komplain berdasarkan kode (#KP-00521) atau ID string (dipakai saat membuka dari push notification FCM).
  ComplaintItem? findByCodeOrId(String raw) {
    final cleaned = raw.trim();
    final asInt = int.tryParse(cleaned);
    if (asInt != null) {
      final byId = findById(asInt);
      if (byId != null) return byId;
    }
    final normalizedCode =
        cleaned.startsWith('#') ? cleaned.toUpperCase() : '#${cleaned.toUpperCase()}';
    for (final item in _complaints) {
      if (item.complaintNumber.toUpperCase() == normalizedCode) return item;
    }
    return null;
  }

  /// Ambil satu komplain langsung dari server berdasarkan ID atau nomor komplain (#KP-xxxxx).
  Future<ComplaintItem?> fetchByCodeOrId(String raw) async {
    final local = findByCodeOrId(raw);
    if (local != null) return local;
    try {
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/complaints/${Uri.encodeComponent(raw.trim())}',
      ).replace(queryParameters: {'userId': ApiConfig.currentUserId});
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode == 200) {
        return ComplaintItem.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    return null;
  }

  /// Simulasi tim KOMAh memajukan status komplain (Diajukan -> Diproses -> Selesai) langsung dari aplikasi.
  Future<String?> advanceComplaintStatus(int id) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/complaints/$id/status');
      final response = await http
          .patch(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{}),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final updated = ComplaintItem.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
        final prev = _knownStatuses[updated.id];
        _knownStatuses[updated.id] = updated.status;
        final idx = _complaints.indexWhere((c) => c.id == updated.id);
        if (idx != -1) {
          _complaints[idx] = updated;
        }
        notifyListeners();
        if (prev != updated.status) {
          onComplaintStatusChanged?.call(updated);
        }
        return null;
      }
      return _extractError(response.body, 'Gagal memperbarui status komplain.');
    } catch (_) {
      return 'Tidak dapat terhubung ke server KOMah API.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Kirim pengajuan komplain baru ke MySQL (POST /complaints).
  Future<({ComplaintItem? item, String? error})> addComplaint({
    String? orderId,
    String? driverName,
    String? routeLabel,
    String? dateLabel,
    required String category,
    required String description,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/complaints');
      final response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'userId': ApiConfig.currentUserId,
              if (orderId != null && orderId.trim().isNotEmpty)
                'orderId': orderId.trim(),
              if (driverName != null && driverName.trim().isNotEmpty)
                'driverName': driverName.trim(),
              if (routeLabel != null && routeLabel.trim().isNotEmpty)
                'routeLabel': routeLabel.trim(),
              if (dateLabel != null && dateLabel.trim().isNotEmpty)
                'dateLabel': dateLabel.trim(),
              'category': category.trim(),
              'description': description.trim(),
            }),
          )
          .timeout(_timeout);

      if (response.statusCode == 201) {
        final created = ComplaintItem.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
        _knownStatuses[created.id] = created.status;
        _complaints.insert(0, created);
        notifyListeners();
        return (item: created, error: null);
      }
      return (
        item: null,
        error: _extractError(response.body, 'Gagal mengajukan komplain.'),
      );
    } catch (_) {
      return (
        item: null,
        error: 'Tidak dapat terhubung ke server KOMah API.',
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  String _extractError(String body, String fallback) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      final msg = map['message'] as String?;
      if (msg != null && msg.trim().isNotEmpty) return msg.trim();
    } catch (_) {}
    return fallback;
  }

  @override
  void dispose() {
    stopStatusPolling();
    super.dispose();
  }
}
