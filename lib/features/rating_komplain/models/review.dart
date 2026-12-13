/// Model data Rating & Ulasan (FR-17) yang tersimpan di tabel MySQL `reviews`.
class ReviewItem {
  const ReviewItem({
    required this.id,
    required this.userId,
    required this.orderId,
    required this.driverName,
    required this.orderDateLabel,
    required this.rating,
    required this.tags,
    required this.comment,
  });

  final int id;
  final String userId;
  final String orderId;
  final String driverName;
  final String orderDateLabel;
  final int rating;
  final List<String> tags;
  final String comment;

  factory ReviewItem.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final parsedTags = <String>[];
    if (rawTags is List) {
      for (final item in rawTags) {
        if (item is String && item.trim().isNotEmpty) {
          parsedTags.add(item.trim());
        }
      }
    } else if (rawTags is String && rawTags.trim().isNotEmpty) {
      parsedTags.addAll(
        rawTags
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty),
      );
    }

    return ReviewItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as String?) ?? 'guest',
      orderId: (json['orderId'] as String?) ?? '#KM-02418',
      driverName: (json['driverName'] as String?) ?? 'Budi',
      orderDateLabel: (json['orderDateLabel'] as String?) ?? '24 Mei 2025',
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      tags: parsedTags,
      comment: (json['comment'] as String?) ?? '',
    );
  }
}

/// Argumen navigasi ke layar form Rating & Ulasan (mode tambah baru atau mode ubah).
class ReviewFormArgs {
  const ReviewFormArgs({
    this.existingReview,
    this.orderId,
    this.driverName,
    this.orderDateLabel,
  });

  final ReviewItem? existingReview;
  final String? orderId;
  final String? driverName;
  final String? orderDateLabel;
}
