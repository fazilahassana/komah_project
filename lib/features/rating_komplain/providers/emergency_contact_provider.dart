import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
import '../models/emergency_contact.dart';

/// Provider untuk mengelola daftar & operasi CRUD Kontak Darurat (FR-19) ke REST API MySQL.
class EmergencyContactProvider extends ChangeNotifier {
  static const Duration _timeout = Duration(seconds: 6);

  /// Pilihan hubungan sesuai spesifikasi Modul 5.
  static const List<String> relationshipOptions = [
    'Orang tua',
    'Saudara',
    'Teman',
    'Lainnya',
  ];

  final List<EmergencyContact> _contacts = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  List<EmergencyContact> get contacts => List<EmergencyContact>.unmodifiable(_contacts);
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => _contacts.isEmpty;

  /// Validasi nomor HP: menerima format 08xx / +628xx / dengan tanda hubung, wajib 10–13 digit.
  static String? validatePhone(String? raw) {
    var digits = (raw ?? '').trim().replaceAll(RegExp(r'[\s\-().]'), '');
    if (digits.startsWith('+62')) {
      digits = '0${digits.substring(3)}';
    } else if (digits.startsWith('62')) {
      digits = '0${digits.substring(2)}';
    }
    if (!RegExp(r'^0\d{9,12}$').hasMatch(digits)) {
      return 'Nomor HP tidak valid, gunakan 10–13 digit';
    }
    return null;
  }

  /// Ambil daftar kontak darurat milik pengguna aktif dari MySQL.
  Future<void> loadContacts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/emergency-contacts').replace(
        queryParameters: {'userId': ApiConfig.currentUserId},
      );
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as List<dynamic>;
        _contacts
          ..clear()
          ..addAll(
            decoded.map((e) => EmergencyContact.fromJson(e as Map<String, dynamic>)),
          );
      } else {
        _errorMessage = _extractError(response.body, 'Gagal memuat kontak darurat.');
      }
    } catch (_) {
      _errorMessage = 'Tidak dapat terhubung ke server KOMah API.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Tambah kontak darurat baru ke MySQL (POST /emergency-contacts).
  Future<String?> addContact({
    required String name,
    required String relationship,
    required String phone,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/emergency-contacts');
      final response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'userId': ApiConfig.currentUserId,
              'name': name.trim(),
              'relationship': relationship.trim(),
              'phone': phone.trim(),
            }),
          )
          .timeout(_timeout);

      if (response.statusCode == 201) {
        final created = EmergencyContact.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
        _contacts.add(created);
        notifyListeners();
        return null;
      }
      return _extractError(response.body, 'Gagal menyimpan kontak darurat.');
    } catch (_) {
      return 'Tidak dapat terhubung ke server KOMah API.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Ubah kontak darurat di MySQL (PUT /emergency-contacts/:id).
  Future<String?> updateContact({
    required int id,
    required String name,
    required String relationship,
    required String phone,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/emergency-contacts/$id');
      final response = await http
          .put(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name.trim(),
              'relationship': relationship.trim(),
              'phone': phone.trim(),
            }),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final updated = EmergencyContact.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
        final index = _contacts.indexWhere((c) => c.id == id);
        if (index != -1) {
          _contacts[index] = updated;
        }
        notifyListeners();
        return null;
      }
      return _extractError(response.body, 'Gagal memperbarui kontak darurat.');
    } catch (_) {
      return 'Tidak dapat terhubung ke server KOMah API.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Hapus kontak darurat dari MySQL (DELETE /emergency-contacts/:id).
  Future<String?> deleteContact(int id) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/emergency-contacts/$id');
      final response = await http.delete(uri).timeout(_timeout);
      if (response.statusCode == 200) {
        _contacts.removeWhere((c) => c.id == id);
        notifyListeners();
        return null;
      }
      return _extractError(response.body, 'Gagal menghapus kontak darurat.');
    } catch (_) {
      return 'Tidak dapat terhubung ke server KOMah API.';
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
}
