import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/user_model.dart';

/// [STATE] Status proses autentikasi.
enum AuthStatus { initial, loading, success, error }

/// Exception khusus agar pesan error bisa langsung ditampilkan ke pengguna.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Repository autentikasi: terhubung ke KOMah API (MySQL).
class AuthRepository {
  AuthRepository._();
  static final AuthRepository instance = AuthRepository._();

  /// Emulator Android memakai 10.0.2.2, Chrome/desktop memakai localhost.
  static String get _baseUrl {
    const custom = String.fromEnvironment('API_URL');
    if (custom.isNotEmpty) return custom;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  /// Samakan format input: email -> huruf kecil, HP -> 08xxxx.
  static String normalizeIdentifier(String raw) {
    var value = raw.trim().toLowerCase();
    if (value.contains('@')) return value;
    value = value.replaceAll(RegExp(r'[\s\-+]'), '');
    if (value.startsWith('62')) value = '0${value.substring(2)}';
    return value;
  }

  Future<UserModel> login({
    required String identifier,
    required String password,
  }) async {
    final data = await _request('POST', '/auth/login', body: {
      'identifier': identifier.trim(),
      'password': password,
    });
    return _currentUser = UserModel.fromJson(data);
  }

  Future<UserModel> register({
    required String name,
    String? nim,
    String? email,
    String? phone,
    String? identifier,
    required String password,
  }) async {
    final body = <String, dynamic>{
      'name': name.trim(),
      'password': password,
    };
    if (nim != null && nim.trim().isNotEmpty) {
      body['nim'] = nim.trim();
    }
    if (email != null && email.trim().isNotEmpty) {
      body['email'] = email.trim();
    }
    if (phone != null && phone.trim().isNotEmpty) {
      body['phone'] = phone.trim();
    }
    if (identifier != null && identifier.trim().isNotEmpty) {
      body['identifier'] = identifier.trim();
    }
    final data = await _request('POST', '/auth/register', body: body);
    return UserModel.fromJson(data);
  }

  Future<UserModel?> fetchProfile() async {
    final user = _currentUser;
    if (user == null) return null;
    final data = await _request('GET', '/auth/profile/${user.id}');
    return _currentUser = UserModel.fromJson(data);
  }

  Future<UserModel> updateProfile({
    required String name,
    required String nim,
    required String email,
    required String phone,
    String? photoBase64,
    bool includePhoto = false,
  }) async {
    final user = _currentUser;
    if (user == null) {
      throw const AuthException('Silakan login terlebih dahulu.');
    }
    final body = <String, dynamic>{
      'name': name.trim(),
      'nim': nim.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
    };
    if (includePhoto) {
      body['photo'] = photoBase64;
    }
    final data = await _request('PUT', '/auth/profile/${user.id}', body: body);
    return _currentUser = UserModel.fromJson(data);
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    if (user == null) {
      throw const AuthException('Silakan login terlebih dahulu.');
    }
    final data = await _request('PUT', '/auth/password', body: {
      'userId': user.id,
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
    return (data['message'] as String?) ?? 'Kata sandi berhasil diubah.';
  }

  void logout() => _currentUser = null;

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl$path');
      const headers = {'Content-Type': 'application/json'};
      final encoded = body == null ? null : jsonEncode(body);
      final http.Response response;
      switch (method) {
        case 'GET':
          response = await http
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 10));
        case 'PUT':
          response = await http
              .put(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 10));
        default:
          response = await http
              .post(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 10));
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data;
      }
      throw AuthException(data['message'] as String? ?? 'Permintaan gagal.');
    } on TimeoutException {
      throw const AuthException('Server tidak merespons. Cek koneksi API.');
    } on http.ClientException {
      throw const AuthException('Tidak bisa terhubung ke server.');
    } on FormatException {
      throw const AuthException('Respons server tidak valid.');
    }
  }
}