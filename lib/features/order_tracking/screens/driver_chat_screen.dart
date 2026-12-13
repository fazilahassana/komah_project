import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

class DriverChatArgs {
  const DriverChatArgs({
    required this.orderId,
    required this.driverName,
    this.driverVehicle = 'Honda Beat',
    this.driverPlate = 'BA 2418 XX',
    this.driverAffiliation = 'Mahasiswa UNAND',
    this.pickup = 'Titik jemput',
    this.destination = 'Tujuan',
  });

  final String orderId;
  final String driverName;
  final String driverVehicle;
  final String driverPlate;
  final String driverAffiliation;
  final String pickup;
  final String destination;
}

class DriverChatMessage {
  const DriverChatMessage({
    required this.id,
    required this.text,
    required this.isFromUser,
    required this.timeLabel,
  });

  final String id;
  final String text;
  final bool isFromUser;
  final String timeLabel;
}

class DriverChatThread {
  DriverChatThread({
    required this.key,
    required this.info,
    required this.messages,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  final String key;
  DriverChatArgs info;
  final List<DriverChatMessage> messages;
  DateTime updatedAt;

  DriverChatMessage? get lastMessage =>
      messages.isEmpty ? null : messages.last;
}

class DriverChatStore extends ChangeNotifier {
  DriverChatStore._();

  static final DriverChatStore instance = DriverChatStore._();

  final Map<String, DriverChatThread> _threads = {};

  static String keyFor(String orderId, String driverName) =>
      '${orderId.trim()}|${driverName.trim()}';

  List<DriverChatThread> get threads {
    final list = _threads.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  DriverChatThread? findByOrderId(String orderId) {
    final cleaned = orderId.trim().toLowerCase();
    if (cleaned.isEmpty) return null;
    for (final thread in threads) {
      if (thread.info.orderId.trim().toLowerCase() == cleaned) {
        return thread;
      }
    }
    return null;
  }

  DriverChatThread ensureThread(
    DriverChatArgs info,
    List<DriverChatMessage> Function() initialBuilder,
  ) {
    final key = keyFor(info.orderId, info.driverName);
    final existing = _threads[key];
    if (existing != null) {
      existing.info = info;
      return existing;
    }
    final created = DriverChatThread(
      key: key,
      info: info,
      messages: initialBuilder(),
      updatedAt: DateTime.now(),
    );
    _threads[key] = created;
    return created;
  }

  void appendMessage(String key, DriverChatMessage message) {
    final thread = _threads[key];
    if (thread == null) return;
    thread.messages.add(message);
    thread.updatedAt = DateTime.now();
    notifyListeners();
  }

  void clear() {
    _threads.clear();
    notifyListeners();
  }
}

class DriverChatScreen extends StatefulWidget {
  const DriverChatScreen({
    super.key,
    this.args,
  });

  static const String routeName = '/driver-chat';

  final DriverChatArgs? args;

  @visibleForTesting
  static void clearHistoryForTest() => DriverChatStore.instance.clear();

  @override
  State<DriverChatScreen> createState() => _DriverChatScreenState();
}

class _DriverChatScreenState extends State<DriverChatScreen> {
  static const List<String> _quickReplies = [
    'Sudah di mana, kak?',
    'Sesuai titik aplikasi ya',
    'Saya sudah di titik jemput',
    'Tunggu sebentar ya, kak',
  ];

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final DriverChatArgs _info;
  late final DriverChatThread _thread;
  late final List<DriverChatMessage> _messages;
  Timer? _replyTimer;
  bool _driverTyping = false;

  @override
  void initState() {
    super.initState();
    _info = widget.args ??
        const DriverChatArgs(
          orderId: '#KM-02418',
          driverName: 'Budi',
        );
    _thread = DriverChatStore.instance.ensureThread(
      _info,
      _createInitialMessages,
    );
    _messages = _thread.messages;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom(jump: true));
  }

  @override
  void dispose() {
    _replyTimer?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _nowTimeLabel() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return '$hh.$mm';
  }

  List<DriverChatMessage> _createInitialMessages() {
    final t = _nowTimeLabel();
    return [
      DriverChatMessage(
        id: 'init-1',
        text:
            'Halo kak! Saya ${_info.driverName}, pesanan ${_info.orderId} sudah saya terima ya.',
        isFromUser: false,
        timeLabel: t,
      ),
      DriverChatMessage(
        id: 'init-2',
        text:
            'Saya sedang menuju ${_info.pickup} menggunakan ${_info.driverVehicle} (${_info.driverPlate}). Mohon ditunggu sekitar 3–5 menit ya kak.',
        isFromUser: false,
        timeLabel: t,
      ),
    ];
  }

  void _scrollToBottom({bool jump = false}) {
    if (!_scrollController.hasClients) return;
    final target = _scrollController.position.maxScrollExtent;
    if (jump) {
      _scrollController.jumpTo(target);
    } else {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  String _buildAutoReply(String userMessage) {
    final lower = userMessage.toLowerCase();
    if (lower.contains('mana') || lower.contains('posisi') || lower.contains('sampai')) {
      return 'Saya sudah dekat kak, sekitar 2 menit lagi sampai di ${_info.pickup}.';
    }
    if (lower.contains('sesuai titik') || lower.contains('titik')) {
      return 'Siap kak, saya jemput persis sesuai titik jemput di aplikasi ya!';
    }
    if (lower.contains('tunggu') || lower.contains('sebentar')) {
      return 'Oke siap kak, santai saja. Saya tunggu di titik penjemputan ya.';
    }
    if (lower.contains('terima kasih') || lower.contains('makasih')) {
      return 'Sama-sama kak! Hati-hati dan siap berangkat.';
    }
    return 'Siap kak, pesan diterima! Saya segera merapat ke lokasi jemput.';
  }

  void _sendMessage([String? preset]) {
    final raw = (preset ?? _textController.text).trim();
    if (raw.isEmpty) return;

    if (preset == null) {
      _textController.clear();
    }

    setState(() {
      DriverChatStore.instance.appendMessage(
        _thread.key,
        DriverChatMessage(
          id: 'u-${DateTime.now().microsecondsSinceEpoch}',
          text: raw,
          isFromUser: true,
          timeLabel: _nowTimeLabel(),
        ),
      );
      _driverTyping = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

    _replyTimer?.cancel();
    _replyTimer = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      setState(() {
        _driverTyping = false;
        DriverChatStore.instance.appendMessage(
          _thread.key,
          DriverChatMessage(
            id: 'd-${DateTime.now().microsecondsSinceEpoch}',
            text: _buildAutoReply(raw),
            isFromUser: false,
            timeLabel: _nowTimeLabel(),
          ),
        );
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    });
  }

  void _showCallSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheetTop),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: AppSpacing.sheetPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: AppSizes.dragHandleWidth,
                  height: AppSizes.dragHandleHeight,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.purpleSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.phone_in_talk_rounded,
                    color: AppColors.purpleDark,
                    size: 30,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Menghubungi ${_info.driverName}...',
                  style: AppTextStyles.sectionTitle,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${_info.driverVehicle} • ${_info.driverPlate}',
                  style: AppTextStyles.cardSubtitle,
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  height: AppSizes.buttonHeight,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.call_end_rounded, color: AppColors.white),
                    label: Text('Akhiri Panggilan', style: AppTextStyles.buttonDanger),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppRadius.contentTop),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.contentTop),
                    ),
                    child: Column(
                      children: [
                        _buildOrderContextBar(),
                        Expanded(
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.md,
                            ),
                            itemCount: _messages.length + (_driverTyping ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index == _messages.length) {
                                return _buildTypingBubble();
                              }
                              return _buildMessageBubble(_messages[index]);
                            },
                          ),
                        ),
                        _buildQuickReplies(),
                        _buildInputBar(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.white,
                size: AppSizes.iconLg,
              ),
              tooltip: 'Kembali',
            ),
            Stack(
              children: [
                Container(
                  width: AppSizes.driverAvatarSize,
                  height: AppSizes.driverAvatarSize,
                  decoration: const BoxDecoration(
                    color: AppColors.purpleSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppColors.purpleDark,
                    size: AppSizes.iconXl,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppColors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _info.driverName,
                    style: AppTextStyles.headerTitleCompact,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_info.driverVehicle} • ${_info.driverPlate}',
                    style: AppTextStyles.stepLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: AppColors.headerCircleLight,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: _showCallSheet,
                icon: const Icon(
                  Icons.call_outlined,
                  color: AppColors.white,
                  size: AppSizes.iconMd,
                ),
                tooltip: 'Telepon Driver',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderContextBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.smd,
      ),
      decoration: const BoxDecoration(
        color: AppColors.creamSoft,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: AppSpacing.borderThin),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: AppColors.peach,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(_info.orderId, style: AppTextStyles.chipPeach),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '${_info.pickup} → ${_info.destination}',
              style: AppTextStyles.cardSubtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(DriverChatMessage message) {
    final isUser = message.isFromUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.smd),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.76,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mlg,
          vertical: AppSpacing.smd,
        ),
        decoration: BoxDecoration(
          color: isUser ? AppColors.purpleDark : AppColors.purpleSoft,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.floatingBar),
            topRight: const Radius.circular(AppRadius.floatingBar),
            bottomLeft: Radius.circular(isUser ? AppRadius.floatingBar : 4),
            bottomRight: Radius.circular(isUser ? 4 : AppRadius.floatingBar),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: AppTextStyles.infoText.copyWith(
                color: isUser ? AppColors.white : AppColors.textTitle,
                fontSize: 13.0,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.timeLabel,
                  style: AppTextStyles.notificationTime.copyWith(
                    color: isUser ? AppColors.whiteMuted : AppColors.textMuted,
                    fontSize: 10.5,
                  ),
                ),
                if (isUser) ...[
                  const SizedBox(width: AppSpacing.xs),
                  const Icon(
                    Icons.done_all_rounded,
                    size: 13,
                    color: AppColors.peach,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.smd),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mlg,
          vertical: AppSpacing.smd,
        ),
        decoration: const BoxDecoration(
          color: AppColors.purpleSoft,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppRadius.floatingBar),
            topRight: Radius.circular(AppRadius.floatingBar),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(AppRadius.floatingBar),
          ),
        ),
        child: Text(
          '${_info.driverName} sedang mengetik...',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }

  Widget _buildQuickReplies() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        scrollDirection: Axis.horizontal,
        itemCount: _quickReplies.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final reply = _quickReplies[index];
          return Center(
            child: InkWell(
              onTap: () => _sendMessage(reply),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  reply,
                  style: AppTextStyles.fieldLabel.copyWith(
                    color: AppColors.purpleDark,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(
            top: BorderSide(color: AppColors.border, width: AppSpacing.borderThin),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.roleTileBg,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller: _textController,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  style: AppTextStyles.inputText,
                  decoration: InputDecoration(
                    hintText: 'Ketik pesan untuk ${_info.driverName}...',
                    hintStyle: AppTextStyles.inputHint,
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryButtonGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: AppColors.white,
                  size: AppSizes.iconMd,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
