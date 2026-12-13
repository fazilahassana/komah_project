/// Model data Kontak Darurat (FR-19) yang tersimpan di tabel MySQL `emergency_contacts`.
class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.userId,
    required this.name,
    required this.relationship,
    required this.phone,
  });

  final int id;
  final String userId;
  final String name;
  final String relationship;
  final String phone;

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as String?) ?? 'guest',
      name: (json['name'] as String?) ?? '',
      relationship: (json['relationship'] as String?) ?? 'Lainnya',
      phone: (json['phone'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'relationship': relationship,
      'phone': phone,
    };
  }
}
