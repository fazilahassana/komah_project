/// Model data Komplain (FR-18, tanpa foto) yang tersimpan di tabel MySQL `complaints`.
class ComplaintItem {
  const ComplaintItem({
    required this.id,
    required this.complaintNumber,
    required this.userId,
    required this.orderId,
    required this.driverName,
    required this.routeLabel,
    required this.dateLabel,
    required this.category,
    required this.description,
    required this.status,
    required this.submittedAtLabel,
    this.processedAtLabel,
    this.resolvedAtLabel,
  });

  final int id;
  final String complaintNumber;
  final String userId;
  final String orderId;
  final String driverName;
  final String routeLabel;
  final String dateLabel;
  final String category;
  final String description;
  final String status;
  final String submittedAtLabel;
  final String? processedAtLabel;
  final String? resolvedAtLabel;

  bool get isProcessedOrDone => status == 'Diproses' || status == 'Selesai';
  bool get isDone => status == 'Selesai';

  factory ComplaintItem.fromJson(Map<String, dynamic> json) {
    return ComplaintItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      complaintNumber: (json['complaintNumber'] as String?) ?? '#KP-00521',
      userId: (json['userId'] as String?) ?? 'guest',
      orderId: (json['orderId'] as String?) ?? '#KM-02418',
      driverName: (json['driverName'] as String?) ?? 'Budi',
      routeLabel: (json['routeLabel'] as String?) ??
          'Gerbang UNAND → Perpustakaan Pusat',
      dateLabel: (json['dateLabel'] as String?) ?? '24 Mei 2025',
      category: (json['category'] as String?) ?? 'Terlambat',
      description: (json['description'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'Diajukan',
      submittedAtLabel:
          (json['submittedAtLabel'] as String?) ?? '24 Mei 2025 · 10.42',
      processedAtLabel: json['processedAtLabel'] as String?,
      resolvedAtLabel: json['resolvedAtLabel'] as String?,
    );
  }
}

/// Argumen opsional saat membuka form Ajukan Komplain dari pesanan tertentu.
class ComplaintFormArgs {
  const ComplaintFormArgs({
    this.orderId,
    this.driverName,
    this.routeLabel,
    this.dateLabel,
  });

  final String? orderId;
  final String? driverName;
  final String? routeLabel;
  final String? dateLabel;
}
