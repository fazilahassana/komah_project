import '../models/order.dart';

// [REPOSITORY] Repository dummy (data di memori).
class OrderRepository {
  static final OrderRepository _instance = OrderRepository._();
  factory OrderRepository() => _instance;
  OrderRepository._();

  int _counter = 123;
  int _nextId = 1;
  final List<Order> _orders = [];

  List<Order> get orders => List.unmodifiable(_orders.reversed);

  List<Order> get activeOrders => orders
      .where((o) =>
          o.progress != OrderProgress.done &&
          o.progress != OrderProgress.cancelled)
      .toList();

  List<Order> get historyOrders => orders
      .where((o) =>
          o.progress == OrderProgress.done ||
          o.progress == OrderProgress.cancelled)
      .toList();

  // [FR-01] Membuat pesanan. Mengembalikan Order yang sudah tersimpan.
  Future<Order> createOrder(Order order) async {
    await Future.delayed(const Duration(seconds: 2));
    final now = DateTime.now();
    final saved = order.copyWith(
      id: _nextId++,
      orderNumber: '#KMH${_counter.toString().padLeft(5, '0')}',
      createdAt: now,
      updatedAt: now,
      progress: OrderProgress.waiting,
    );
    _counter++;
    _orders.add(saved);
    return saved;
  }

  // [FR-02] Ubah detail, ditolak jika sudah diterima driver.
  Future<Order> updateOrder(
    int id, {
    required String pickup,
    required String destination,
    required String note,
  }) async {
    await Future.delayed(const Duration(seconds: 1));
    final i = _orders.indexWhere((o) => o.id == id);
    if (i < 0) throw Exception('Pesanan tidak ditemukan.');
    if (!_orders[i].canEdit) {
      throw Exception('Pesanan sudah diterima driver dan tidak bisa diubah.');
    }
    final updated = _orders[i].copyWith(
      pickup: pickup,
      destination: destination,
      note: note,
      updatedAt: DateTime.now(),
    );
    _orders[i] = updated;
    return updated;
  }

  // [FR-03] Batalkan (soft delete).
  Future<Order> cancelOrder(int id, String reason) async {
    await Future.delayed(const Duration(seconds: 1));
    final i = _orders.indexWhere((o) => o.id == id);
    if (i < 0) throw Exception('Pesanan tidak ditemukan.');
    if (!_orders[i].canCancel) {
      throw Exception('Pesanan ini tidak dapat dibatalkan.');
    }
    final cancelled = _orders[i].copyWith(
      progress: OrderProgress.cancelled,
      cancelReason: reason,
      updatedAt: DateTime.now(),
    );
    _orders[i] = cancelled;
    return cancelled;
  }

  // [FR-04] Simulasi driver: maju ke status berikutnya.
  Future<Order> advanceStatus(int id) async {
    final i = _orders.indexWhere((o) => o.id == id);
    if (i < 0) throw Exception('Pesanan tidak ditemukan.');
    const flow = [
      OrderProgress.waiting,
      OrderProgress.driverFound,
      OrderProgress.driverOnTheWay,
      OrderProgress.inProgress,
      OrderProgress.done,
    ];
    final at = flow.indexOf(_orders[i].progress);
    if (at < 0 || at == flow.length - 1) return _orders[i];
    final next =
        _orders[i].copyWith(progress: flow[at + 1], updatedAt: DateTime.now());
    _orders[i] = next;
    return next;
  }
}