import 'dart:convert';
import 'dart:typed_data';

/// Model data pengguna KOMah.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.identifier,
    this.nim = '',
    this.email = '',
    this.phone = '',
    this.photoBase64,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final ident = (json['identifier'] as String?) ?? '';
    final rawEmail = (json['email'] as String?) ?? '';
    final rawPhone = (json['phone'] as String?) ?? '';
    return UserModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      identifier: ident,
      nim: (json['nim'] as String?) ?? '',
      email: rawEmail.isNotEmpty ? rawEmail : (ident.contains('@') ? ident : ''),
      phone: rawPhone.isNotEmpty
          ? rawPhone
          : (!ident.contains('@') ? ident : ''),
      photoBase64: json['photo'] as String?,
    );
  }

  final int id;
  final String name;
  final String nim;
  final String email;
  final String phone;
  final String? photoBase64;

  /// Email (huruf kecil) atau nomor HP yang sudah dinormalisasi (08xxxx).
  final String identifier;

  bool get isEmail => identifier.contains('@');

  Uint8List? get photoBytes {
    final raw = photoBase64;
    if (raw == null || raw.isEmpty) return null;
    try {
      final clean = raw.contains(',') ? raw.split(',').last : raw;
      return base64Decode(clean);
    } catch (_) {
      return null;
    }
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? identifier,
    String? nim,
    String? email,
    String? phone,
    String? photoBase64,
    bool clearPhoto = false,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      identifier: identifier ?? this.identifier,
      nim: nim ?? this.nim,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
    );
  }
}