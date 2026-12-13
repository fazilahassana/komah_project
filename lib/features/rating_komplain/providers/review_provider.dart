import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
import '../models/m5_order_info.dart';
import '../models/review.dart';

/// Provider untuk mengelola daftar & operasi CRUD Rating & Ulasan (FR-17) ke REST API MySQL.
/// Terintegrasi dengan pesanan nyata yang sudah Selesai beserta driver yang dipilih pada Modul 3.
class ReviewProvider extends ChangeNotifier {
  static const Duration _timeout = Duration(seconds: 6);

  /// 4 chip pengalaman cepat sesuai desain Figma M5.02–M5.07.
  static const List<String> quickTagOptions = [
    'Ramah',
    'Tepat waktu',
    'Aman',
    'Motor bersih',
  ];

  final List<ReviewItem> _reviews = [];
  final List<M5OrderInfo> _completedOrders = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  /// Callback yang memicu notifikasi heads-up bersuara saat ulasan baru tersimpan.
  void Function(ReviewItem created)? onReviewSaved;

  List<ReviewItem> get reviews => List<ReviewItem>.unmodifiable(_reviews);
  List<M5OrderInfo> get completedOrders =>
      List<M5OrderInfo>.unmodifiable(_completedOrders);

  /// Daftar pesanan berstatus Selesai yang BELUM diberi ulasan.
  List<M5OrderInfo> get unreviewedCompletedOrders =>
      _completedOrders.where((o) => !o.hasReview).toList();

  M5OrderInfo? get latestCompletedOrder => unreviewedCompletedOrders.isNotEmpty
      ? unreviewedCompletedOrders.first
      : (_completedOrders.isNotEmpty ? _completedOrders.first : null);

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => _reviews.isEmpty;

  /// Muat daftar ulasan milik user dari MySQL sekaligus daftar pesanan selesai beserta drivernya.
  Future<void> loadReviews() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final reviewsUri = Uri.parse('${ApiConfig.baseUrl}/reviews').replace(
        queryParameters: {'userId': ApiConfig.currentUserId},
      );
      final response = await http.get(reviewsUri).timeout(_timeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as List<dynamic>;
        _reviews
          ..clear()
          ..addAll(
            decoded.map((e) => ReviewItem.fromJson(e as Map<String, dynamic>)),
          );
      } else {
        _errorMessage =
            _extractError(response.body, 'Gagal memuat daftar ulasan.');
      }

      await fetchCompletedOrders();
    } catch (_) {
      _errorMessage = 'Tidak dapat terhubung ke server KOMah API.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Ambil seluruh pesanan berstatus Selesai (`completed` / `done`) beserta driver yang dipilih.
  Future<List<M5OrderInfo>> fetchCompletedOrders() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/m5/user-orders').replace(
        queryParameters: {
          'userId': ApiConfig.currentUserId,
          'status': 'completed',
        },
      );
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        _completedOrders
          ..clear()
          ..addAll(
            list.map((e) => M5OrderInfo.fromJson(e as Map<String, dynamic>)),
          );
        notifyListeners();
      }
    } catch (_) {}
    return completedOrders;
  }

  /// Kirim rating & ulasan baru ke MySQL (POST /reviews).
  Future<({ReviewItem? item, String? error})> addReview({
    String? orderId,
    String? driverName,
    String? orderDateLabel,
    required int rating,
    required List<String> tags,
    required String comment,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/reviews');
      final response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'userId': ApiConfig.currentUserId,
              if (orderId != null && orderId.trim().isNotEmpty)
                'orderId': orderId.trim(),
              if (driverName != null && driverName.trim().isNotEmpty)
                'driverName': driverName.trim(),
              if (orderDateLabel != null && orderDateLabel.trim().isNotEmpty)
                'orderDateLabel': orderDateLabel.trim(),
              'rating': rating,
              'tags': tags,
              'comment': comment.trim(),
            }),
          )
          .timeout(_timeout);

      if (response.statusCode == 201) {
        final created = ReviewItem.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
        _reviews.insert(0, created);
        for (var i = 0; i < _completedOrders.length; i++) {
          if (_completedOrders[i].id == created.orderId) {
            _completedOrders[i] = _completedOrders[i].copyWith(hasReview: true);
          }
        }
        notifyListeners();
        onReviewSaved?.call(created);
        return (item: created, error: null);
      }
      return (
        item: null,
        error: _extractError(response.body, 'Gagal mengirim ulasan.'),
      );
    } catch (_) {
      return (
        item: null,
        error: 'Tidak dapat terhubung ke server KOMah API.',
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Ubah rating & ulasan yang sudah ada di MySQL (PUT /reviews/:id).
  Future<String?> updateReview({
    required int id,
    required int rating,
    required List<String> tags,
    required String comment,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/reviews/$id');
      final response = await http
          .put(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'rating': rating,
              'tags': tags,
              'comment': comment.trim(),
            }),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final updated = ReviewItem.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
        final index = _reviews.indexWhere((r) => r.id == id);
        if (index != -1) {
          _reviews[index] = updated;
        }
        notifyListeners();
        return null;
      }
      return _extractError(response.body, 'Gagal memperbarui ulasan.');
    } catch (_) {
      return 'Tidak dapat terhubung ke server KOMah API.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Hapus ulasan dari MySQL (DELETE /reviews/:id), lalu segarkan daftar pesanan yang bisa diulas lagi.
  Future<String?> deleteReview(int id) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/reviews/$id');
      final response = await http.delete(uri).timeout(_timeout);
      if (response.statusCode == 200) {
        _reviews.removeWhere((r) => r.id == id);
        await fetchCompletedOrders();
        notifyListeners();
        return null;
      }
      return _extractError(response.body, 'Gagal menghapus ulasan.');
    } catch (_) {
      return 'Tidak dapat terhubung ke server KOMah API.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  String _extractError(String body, String fallback) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      final msg = map['message'] as String?;
      if (msg != null && msg.trim().isNotEmpty) return msg.trim();
    } catch (_) {}
    return fallback;
  }
}
