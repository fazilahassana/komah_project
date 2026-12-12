import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/order.dart';
import 'auth_repository.dart';

// Pesan error dari server/jaringan, siap ditampilkan ke pengguna.
class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

// [REPOSITORY] Memanggil REST API komah_api. Layar tidak tahu detail HTTP.
class OrderRepository {
  static final OrderRepository _instance = OrderRepository._();
  factory OrderRepository() => _instance;
  OrderRepository._();

  // Chrome: localhost. Emulator Android: 10.0.2.2.
  // HP asli: ganti dengan IP laptop, contoh 'http://192.168.1.5:3000'.
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:3000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static const _headers = {'Content-Type': 'application/json'};

  // Cache hasil terakhir, dibaca layar secara sinkron setelah loadOrders().
  List<Order> _cache = [];

  List<Order> get orders => List.unmodifiable(_cache);

  List<Order> get activeOrders => _cache
      .where((o) =>
          o.progress != OrderProgress.done &&
          o.progress != OrderProgress.cancelled)
      .toList();

  List<Order> get historyOrders => _cache
      .where((o) =>
          o.progress == OrderProgress.done ||
          o.progress == OrderProgress.cancelled)
      .toList();

  // Satu pintu semua request: timeout, error jaringan, dan pesan server.
  Future<dynamic> _call(Future<http.Response> Function() request) async {
    http.Response r;
    try {
      r = await request().timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const ApiException('Server tidak merespons. Coba lagi.');
    } catch (_) {
      throw const ApiException(
          'Tidak dapat terhubung ke server. Pastikan server menyala.');
    }

    dynamic body;
    try {
      body = jsonDecode(r.body);
    } catch (_) {
      body = null;
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return body;

    final msg = (body is Map && body['message'] is String)
        ? body['message'] as String
        : 'Terjadi kesalahan pada server.';
    throw ApiException(msg);
  }

   Map<String, dynamic> _body(Order o) => {
        'userId': AuthRepository.instance.currentUser?.identifier,
        'service': o.service,
        'pickup': o.pickup,
        'destination': o.destination,
        'passengers': o.passengers,
        'note': o.note,
        'canteen': o.canteen,
        'menu': o.menu,
        'foodEstimate': o.foodEstimate,
        'itemCategory': o.itemCategory,
        'weightKg': o.weightKg,
        'photo': o.photo == null ? null : base64Encode(o.photo!),
      };

  // Simpan hasil dari server ke cache (ganti jika id sama, atau taruh di atas).
  Order _upsert(Order o) {
    final i = _cache.indexWhere((e) => e.id == o.id);
    if (i >= 0) {
      _cache[i] = o;
    } else {
      _cache.insert(0, o);
    }
    return o;
  }

  // [READ] Ambil pesanan milik user yang login ke cache.
  Future<void> loadOrders() async {
    final userId = AuthRepository.instance.currentUser?.identifier;
    final uri = Uri.parse('$baseUrl/orders').replace(
      queryParameters: userId == null ? null : {'userId': userId},
    );
    final list = await _call(() => http.get(uri)) as List<dynamic>;
    _cache = list
        .map((e) => Order.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // [CREATE] FR-01. Nomor pesanan dibuat server.
  Future<Order> createOrder(Order order) async {
    final data = await _call(() => http.post(
          Uri.parse('$baseUrl/orders'),
          headers: _headers,
          body: jsonEncode(_body(order)),
        ));
    return _upsert(Order.fromJson(data as Map<String, dynamic>));
  }

  // [UPDATE] FR-02. Server menolak jika sudah diterima driver.
  Future<Order> updateOrder(Order edited) async {
    final data = await _call(() => http.put(
          Uri.parse('$baseUrl/orders/${edited.id}'),
          headers: _headers,
          body: jsonEncode(_body(edited)),
        ));
    return _upsert(Order.fromJson(data as Map<String, dynamic>));
  }

  // [SOFT DELETE] FR-03. Data tetap ada dengan status Dibatalkan.
  Future<Order> cancelOrder(int id, String reason) async {
    final data = await _call(() => http.patch(
          Uri.parse('$baseUrl/orders/$id/cancel'),
          headers: _headers,
          body: jsonEncode({'reason': reason}),
        ));
    return _upsert(Order.fromJson(data as Map<String, dynamic>));
  }

  // [STATUS] FR-04. Simulasi driver: maju ke status berikutnya.
  Future<Order> advanceStatus(int id) async {
    final data = await _call(
        () => http.patch(Uri.parse('$baseUrl/orders/$id/advance')));
    return _upsert(Order.fromJson(data as Map<String, dynamic>));
  }
}