import 'package:flutter/foundation.dart';

import '../../repositories/auth_repository.dart';

/// Konfigurasi URL backend Node.js + MySQL dan identitas pengguna aktif.
class ApiConfig {
  const ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  /// Identifier user yang sedang login (atau 'guest' jika belum masuk).
  static String get currentUserId {
    final id = AuthRepository.instance.currentUser?.identifier.trim() ?? '';
    return id.isEmpty ? 'guest' : id;
  }
}
