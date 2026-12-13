import 'package:flutter/foundation.dart';

import '../../repositories/auth_repository.dart';

class ApiConfig {
  const ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    final trimmed = _envBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isNotEmpty) return trimmed;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static String get currentUserId {
    final id = AuthRepository.instance.currentUser?.identifier.trim() ?? '';
    return id.isEmpty ? 'guest' : id;
  }
}
