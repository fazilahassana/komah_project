import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/order.dart';

/// Filter status pada layar Riwayat Pesanan (Layar 17).
enum OrderFilter { all, inProgress, completed }

/// Layer interaksi untuk pelacakan, riwayat, filter, dan salin ID pesanan (Layar 16–18).
class OrderProvider extends ChangeNotifier {
  OrderProvider({
    List<Order>? initialOrders,
    bool? showEmpty,
  }) : _orders = List<Order>.from(
          (showEmpty ?? OrderTrackingDummyData.showEmpty)
              ? const <Order>[]
              : (initialOrders ?? OrderTrackingDummyData.orders()),
        );

  final List<Order> _orders;
  OrderFilter _activeFilter = OrderFilter.all;
  Order? _selectedOrder;
  bool _copiedFeedbackPending = false;
  String? _lastCopiedOrderId;

  List<Order> get orders => List<Order>.unmodifiable(_orders);
  OrderFilter get activeFilter => _activeFilter;
  bool get copiedFeedbackPending => _copiedFeedbackPending;
  String? get lastCopiedOrderId => _lastCopiedOrderId;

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
