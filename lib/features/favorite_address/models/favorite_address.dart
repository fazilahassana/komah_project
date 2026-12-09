/// Model data alamat favorit pada fitur KOMAH.
class FavoriteAddress {
  const FavoriteAddress({
    required this.id,
    required this.label,
    required this.fullAddress,
    this.detail,
    this.latitude,
    this.longitude,
    this.isInUse = false,
  });

  final String id;
  final String label;
  final String fullAddress;
  final String? detail;
  final double? latitude;
  final double? longitude;
  final bool isInUse;

  factory FavoriteAddress.fromJson(Map<String, dynamic> json) {
    return FavoriteAddress(
      id: json['id'].toString(),
      label: (json['label'] as String?) ?? 'Lainnya',
      fullAddress: (json['fullAddress'] as String?) ?? '',
      detail: json['detail'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isInUse: json['isInUse'] == true || json['isInUse'] == 1,
    );
  }

  Map<String, dynamic> toJson({String? userId, int? sortOrder}) {
    return {
      'id': id,
      if (userId != null) 'userId': userId,
      'label': label,
      'fullAddress': fullAddress,
      'detail': detail,
      'latitude': latitude,
      'longitude': longitude,
      'isInUse': isInUse,
      if (sortOrder != null) 'sortOrder': sortOrder,
    };
  }

  FavoriteAddress copyWith({
    String? id,
    String? label,
    String? fullAddress,
    String? detail,
    double? latitude,
    double? longitude,
    bool? isInUse,
  }) {
    return FavoriteAddress(
      id: id ?? this.id,
      label: label ?? this.label,
      fullAddress: fullAddress ?? this.fullAddress,
      detail: detail ?? this.detail,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isInUse: isInUse ?? this.isInUse,
    );
  }
}
