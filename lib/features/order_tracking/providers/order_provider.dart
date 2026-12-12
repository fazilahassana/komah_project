import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/api_config.dart';
import '../models/driver.dart';
import '../models/order.dart';

/// Filter status pada layar Riwayat Pesanan (Layar 17).
enum OrderFilter { all, inProgress, completed }

/// Layer interaksi untuk pelacakan, riwayat, filter, dan salin ID pesanan (Layar 16–18).
class OrderProvider extends ChangeNotifier {
  OrderProvider({
    List<Order>? initialOrders,
    bool? showEmpty,
    this.enableApi = true,
  }) : _orders = List<Order>.from(
          (showEmpty ?? OrderTrackingDummyData.showEmpty)
              ? const <Order>[]
              : (initialOrders ?? OrderTrackingDummyData.orders()),
        );

  final bool enableApi;
  static const Duration _timeout = Duration(seconds: 4);

  final List<Order> _orders;
  OrderFilter _activeFilter = OrderFilter.all;
  Order? _selectedOrder;
  bool _isLoading = false;
  bool _copiedFeedbackPending = false;
  String? _lastCopiedOrderId;

  List<Order> get orders => List<Order>.unmodifiable(_orders);
  OrderFilter get activeFilter => _activeFilter;
  bool get isLoading => _isLoading;
  bool get copiedFeedbackPending => _copiedFeedbackPending;
  String? get lastCopiedOrderId => _lastCopiedOrderId;

  /// Mengambil daftar pesanan pelacakan dari MySQL (fallback ke data lokal bila offline).
  Future<void> loadOrders() async {
    if (!enableApi || OrderTrackingDummyData.showEmpty) return;
    _isLoading = true;
    notifyListeners();
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/tracking-orders').replace(
        queryParameters: {'userId': ApiConfig.currentUserId},
      );
      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as List<dynamic>;
        final loaded = decoded
            .map((e) => Order.fromJson(e as Map<String, dynamic>))
            .toList();
        _orders
          ..clear()
          ..addAll(loaded);
        if (_selectedOrder != null) {
          final idx = _orders.indexWhere((o) => o.id == _selectedOrder!.id);
          _selectedOrder = idx != -1 ? _orders[idx] : null;
        }
      }
    } catch (_) {
      // Tetap gunakan data in-memory bila server offline.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<Order> get filteredOrders {
    switch (_activeFilter) {
      case OrderFilter.all:
        return List<Order>.unmodifiable(_orders);
      case OrderFilter.inProgress:
        return List<Order>.unmodifiable(
          _orders.where((o) => o.status == OrderStatus.inProgress),
        );
      case OrderFilter.completed:
        return List<Order>.unmodifiable(
          _orders.where((o) => o.status == OrderStatus.completed),
        );
    }
  }

  bool get isEmpty => filteredOrders.isEmpty;

  Order? get selectedOrder {
    if (_selectedOrder != null) return _selectedOrder;
    return _orders.isNotEmpty ? _orders.first : null;
  }

  void setFilter(OrderFilter filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    notifyListeners();
  }

  void selectOrder(String id) {
    final index = _orders.indexWhere((o) => o.id == id);
    if (index != -1) {
      _selectedOrder = _orders[index];
      notifyListeners();
    }
  }

  /// Menyinkronkan pesanan aktif dari alur pemesanan & pilih driver ke layar pelacakan.
  void setTrackedOrder({
    required String id,
    required String type,
    required DateTime date,
    required String pickup,
    required String destination,
    required bool isCompleted,
    Driver? driver,
    int durationMinutes = 12,
    double distanceKm = 2.4,
    required int totalCost,
  }) {
    final tracked = Order(
      id: id,
      type: type,
      date: date,
      pickup: pickup,
      destination: destination,
      status: isCompleted ? OrderStatus.completed : OrderStatus.inProgress,
      driver: driver ?? OrderTrackingDummyData.defaultDriver,
      durationMinutes: durationMinutes,
      distanceKm: distanceKm,
      totalCost: totalCost,
    );
    final index = _orders.indexWhere((o) => o.id == id);
    if (index != -1) {
      _orders[index] = tracked;
    } else {
      _orders.insert(0, tracked);
    }
    _selectedOrder = tracked;
    notifyListeners();
  }

  /// Menyalin ID pesanan ke clipboard lalu menyalakan flag umpan balik UI.
  Future<void> copyOrderId(String id) async {
    _lastCopiedOrderId = id;
    _copiedFeedbackPending = true;
    notifyListeners();
    try {
      await Clipboard.setData(ClipboardData(text: id));
    } catch (_) {
      // Abaikan jika channel clipboard tidak tersedia di lingkungan uji.
    }
  }

  void clearCopiedFeedback() {
    if (!_copiedFeedbackPending) return;
    _copiedFeedbackPending = false;
    notifyListeners();
  }
}
