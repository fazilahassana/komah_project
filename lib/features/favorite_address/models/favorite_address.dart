/// Model data alamat favorit pada fitur KOMAH.
class FavoriteAddress {
  const FavoriteAddress({
    required this.id,
    required this.label,
    required this.fullAddress,
    this.detail,
    this.isInUse = false,
  });

  final String id;
  final String label;
  final String fullAddress;
  final String? detail;
  final bool isInUse;

  FavoriteAddress copyWith({
    String? id,
    String? label,
    String? fullAddress,
    String? detail,
    bool? isInUse,
  }) {
    return FavoriteAddress(
      id: id ?? this.id,
      label: label ?? this.label,
      fullAddress: fullAddress ?? this.fullAddress,
      detail: detail ?? this.detail,
      isInUse: isInUse ?? this.isInUse,
    );
  }
}
