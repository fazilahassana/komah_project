import 'package:flutter/material.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/order_tracking/models/order.dart'
    as tracking_order;
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/order_tracking/screens/driver_chat_screen.dart';
import 'package:komah_project/models/order.dart';
import 'package:komah_project/repositories/order_repository.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:komah_project/theme/app_colors.dart';
import 'package:komah_project/theme/app_text_styles.dart';
import 'package:komah_project/widgets/app_bottom_nav.dart';
import 'package:komah_project/widgets/komah_header_page.dart';
import 'package:komah_project/widgets/primary_button.dart';
import 'package:provider/provider.dart';

class _ChatRoomItem {
  const _ChatRoomItem({
    required this.args,
    required this.lastMessage,
    required this.timeLabel,
    required this.isActive,
    required this.statusLabel,
  });

  final DriverChatArgs args;
  final String lastMessage;
  final String timeLabel;
  final bool isActive;
  final String statusLabel;
}

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  static const String routeName = '/chats';

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  static const List<String> _filters = ['Semua', 'Aktif', 'Selesai'];
  int _selectedFilter = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    DriverChatStore.instance.addListener(_onStoreChanged);
    _loadOrders();
  }

  @override
  void dispose() {
    DriverChatStore.instance.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadOrders() async {
    if (OrderRepository().orders.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      await OrderRepository().loadOrders();
    } catch (_) {
      // Gunakan data lokal jika server sedang tidak terhubung.
    }
    if (mounted) setState(() => _loading = false);
  }

  List<_ChatRoomItem> _buildChatItems(
    DriverProvider driverProvider,
    OrderProvider orderProvider,
  ) {
    final items = <_ChatRoomItem>[];
    final seenOrderIds = <String>{};

    // 1. Pesanan nyata dari OrderRepository yang sudah punya driver.
    for (final order in OrderRepository().orders) {
      if (order.progress == OrderProgress.waiting ||
          order.progress == OrderProgress.cancelled) {
        continue;
      }
      final orderCode = order.orderNumber ?? '#KMH-${order.id ?? 0}';
      final normalized = orderCode.trim().toLowerCase();
      if (!seenOrderIds.add(normalized)) continue;

      final assigned =
          driverProvider.assignedDriverFor(order.id) ?? DriverProvider.defaultDriver;
      final existingThread = DriverChatStore.instance.findByOrderId(orderCode);
      final args = existingThread?.info ??
          DriverChatArgs(
            orderId: orderCode,
            driverName: assigned.name,
            driverVehicle: assigned.vehicle,
            driverPlate: assigned.plate,
            driverAffiliation: assigned.campus,
            pickup: order.pickup,
            destination: order.destination,
          );
      final lastMsg = existingThread?.lastMessage;
      final isActive = order.progress != OrderProgress.done;
      items.add(
        _ChatRoomItem(
          args: args,
          lastMessage: lastMsg != null
              ? (lastMsg.isFromUser ? 'Anda: ${lastMsg.text}' : lastMsg.text)
              : 'Halo kak! Saya ${args.driverName}, pesanan $orderCode sudah saya terima ya.',
          timeLabel: lastMsg?.timeLabel ?? order.createdAtLabel,
          isActive: isActive,
          statusLabel: order.progress.label,
        ),
      );
    }

    // 2. Percakapan yang sudah pernah dibuka melalui tombol "Hubungi / Chat".
    for (final thread in DriverChatStore.instance.threads) {
      final normalized = thread.info.orderId.trim().toLowerCase();
      if (!seenOrderIds.add(normalized)) continue;
      final lastMsg = thread.lastMessage;
      items.add(
        _ChatRoomItem(
          args: thread.info,
          lastMessage: lastMsg != null
              ? (lastMsg.isFromUser ? 'Anda: ${lastMsg.text}' : lastMsg.text)
              : 'Ketuk untuk melanjutkan chat dengan ${thread.info.driverName}.',
          timeLabel: lastMsg?.timeLabel ?? 'Baru saja',
          isActive: true,
          statusLabel: 'Dalam Perjalanan',
        ),
      );
    }

    // 3. Pesanan aktif pada OrderProvider (Pelacakan Pesanan) jika belum masuk daftar.
    final tracked = orderProvider.selectedOrder;
    if (tracked != null && tracked.driver != null) {
      final normalized = tracked.id.trim().toLowerCase();
      if (seenOrderIds.add(normalized)) {
        final d = tracked.driver!;
        final isDone = tracked.status == tracking_order.OrderStatus.completed;
        items.add(
          _ChatRoomItem(
            args: DriverChatArgs(
              orderId: tracked.id,
              driverName: d.name,
              driverVehicle: d.vehicle,
              driverPlate: d.plate,
              driverAffiliation: d.affiliation,
              pickup: tracked.pickup,
              destination: tracked.destination,
            ),
            lastMessage:
                'Halo kak! Saya ${d.name}, pesanan ${tracked.id} siap diantar.',
            timeLabel: tracked.formattedDate,
            isActive: !isDone,
            statusLabel: isDone ? 'Selesai' : 'Dalam Perjalanan',
          ),
        );
      }
    }

    if (_selectedFilter == 1) {
      return items.where((e) => e.isActive).toList();
    }
    if (_selectedFilter == 2) {
      return items.where((e) => !e.isActive).toList();
    }
    return items;
  }

  Future<void> _openChat(DriverChatArgs args) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.driverChat,
      arguments: args,
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final driverProvider = context.watch<DriverProvider>();
    final orderProvider = context.watch<OrderProvider>();
    final chatItems = _buildChatItems(driverProvider, orderProvider);

    return KomahHeaderPage(
      title: 'Chat Driver',
      subtitle: 'Hubungi driver untuk koordinasi titik jemput & perjalanan.',
      showBack: false,
      bottomNav: const AppBottomNav(current: 2),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < _filters.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(_filters[i]),
                  selected: _selectedFilter == i,
                  showCheckmark: false,
                  selectedColor: AppColors.purple,
                  backgroundColor: AppColors.white,
                  side: BorderSide(
                    color: _selectedFilter == i
                        ? AppColors.purple
                        : AppColors.border,
                  ),
                  labelStyle: AppTextStyles.fieldLabel.copyWith(
                    fontSize: 12.5,
                    color: _selectedFilter == i
                        ? AppColors.white
                        : AppColors.navy,
                  ),
                  onSelected: (_) => setState(() => _selectedFilter = i),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.orange),
              ),
            )
          else if (chatItems.isEmpty)
            _buildEmptyState()
          else
            for (final item in chatItems) ...[
              _ChatThreadCard(
                item: item,
                onTap: () => _openChat(item.args),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.bgTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.peach,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: AppColors.purple,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Belum ada percakapan',
            style: AppTextStyles.sectionTitle.copyWith(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Percakapan dengan driver otomatis muncul setelah driver ditemukan atau saat kamu menekan tombol Hubungi / Chat pada pesanan.',
            style: AppTextStyles.screenSubtitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            text: 'Lihat Pesanan Saya',
            icon: Icons.assignment_outlined,
            onPressed: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.orders),
          ),
        ],
      ),
    );
  }
}

class _ChatThreadCard extends StatelessWidget {
  const _ChatThreadCard({
    required this.item,
    required this.onTap,
  });

  final _ChatRoomItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final args = item.args;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.infoBg,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.purple,
                      size: 26,
                    ),
                  ),
                  if (item.isActive)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            args.driverName,
                            style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: item.isActive
                                ? AppColors.peach
                                : AppColors.infoBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            args.orderId,
                            style: AppTextStyles.detailLabel.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.purple,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${args.driverVehicle} • ${args.driverPlate}',
                      style: AppTextStyles.detailLabel.copyWith(fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.lastMessage,
                      style: AppTextStyles.screenSubtitle.copyWith(
                        fontSize: 13,
                        color: AppColors.navy,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${args.pickup} → ${args.destination}',
                            style: AppTextStyles.detailLabel.copyWith(fontSize: 11.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          item.timeLabel,
                          style: AppTextStyles.detailLabel.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
