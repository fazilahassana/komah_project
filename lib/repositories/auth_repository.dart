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
    final data = await _post('/auth/login', {
      'identifier': identifier.trim(),
      'password': password,
    });
    return _currentUser = UserModel.fromJson(data);
  }

  Future<UserModel> register({
    required String name,
    required String identifier,
    required String password,
  }) async {
    final data = await _post('/auth/register', {
      'name': name.trim(),
      'identifier': identifier.trim(),
      'password': password,
    });
    return UserModel.fromJson(data);
  }

  void logout() => _currentUser = null;

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, String> body,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));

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