/// Model data pengguna KOMah.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.identifier,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as int,
        name: json['name'] as String,
        identifier: json['identifier'] as String,
      );

  final int id;
  final String name;

  /// Email (huruf kecil) atau nomor HP yang sudah dinormalisasi (08xxxx).
  final String identifier;

  bool get isEmail => identifier.contains('@');
}