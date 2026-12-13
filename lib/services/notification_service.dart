import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/services/api_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../routes/app_routes.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Pesan background diterima: ${message.messageId}');
  debugPrint('Data: ${message.data}');
  final title = message.notification?.title ??
      (message.data['title'] as String?) ??
      'Notifikasi baru KOMAH';
  final body = message.notification?.body ??
      (message.data['body'] as String?) ??
      'Ada pembaruan untuk pesanan kamu.';
  final type = (message.data['type'] as String?) ?? 'driverHeadingToPickup';
  final orderId =
      ((message.data['orderId'] ?? message.data['itemId']) as String?) ??
          (type == 'fareEstimateChanged' ? '' : '#KM-02418');
  final sourceModule =
      (message.data['modul_asal'] ?? message.data['sourceModule']) as String? ??
          (type == 'fareEstimateChanged' ? 'modul_2' : 'modul_1');
  final id = (message.data['notifId'] as String?) ??
      message.messageId ??
      'fcm-${DateTime.now().millisecondsSinceEpoch}';
  try {
    await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/notifications'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'id': id,
            'userId': 'all',
            'sourceModule': sourceModule,
            'modul_asal': sourceModule,
            'title': title,
            'body': body,
            'timeLabel': 'Baru saja',
            'type': type,
            'orderId': orderId,
          }),
        )
        .timeout(const Duration(seconds: 4));
  } catch (_) {
  }
}

class NotificationService {
  NotificationService(
    this.navigatorKey, {
    this.onMessageReceived,
    this.onOrderSelected,
    this.onCampusSpotPayload,
  });

  static const String fareUpdatesTopic = 'komah_fare_updates';
  static const MethodChannel _soundChannel = MethodChannel(
    'com.example.komah_project/notification_sound',
  );

  final GlobalKey<NavigatorState> navigatorKey;
  final void Function(RemoteMessage message)? onMessageReceived;
  final void Function(String orderId)? onOrderSelected;
  final void Function(Map<String, dynamic> data)? onCampusSpotPayload;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  final ValueNotifier<String?> installationId = ValueNotifier<String?>(null);

  final ValueNotifier<AuthorizationStatus?> authorizationStatus =
      ValueNotifier<AuthorizationStatus?>(null);

  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;
  RemoteMessage? _pendingInitialMessage;
  Map<String, dynamic>? _pendingNativeTapPayload;
  OverlayEntry? _activeBannerEntry;
  Timer? _bannerTimer;
  bool _initialized = false;

  bool get hasPendingInitialMessage =>
      _pendingInitialMessage != null || _pendingNativeTapPayload != null;

  void consumePendingInitialMessage() {
    final pending = _pendingInitialMessage;
    if (pending != null) {
      _pendingInitialMessage = null;
      _handleMessageTap(pending);
      return;
    }
    final pendingPayload = _pendingNativeTapPayload;
    if (pendingPayload != null) {
      _pendingNativeTapPayload = null;
      _handlePayloadTap(pendingPayload);
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _initialized = true;

    try {
      _soundChannel.setMethodCallHandler(_handleNativeMethodCall);
      await _requestPermission();
      _listenRegistration();
      await _messaging.register();
      await _subscribeDefaultTopics();
      _listenMessages();
      await _handleInitialMessage();
      await _checkPendingNativeTap();
    } catch (e) {
      debugPrint('Inisialisasi FCM gagal: $e');
    }
  }

  Future<void> _subscribeDefaultTopics() async {
    try {
      await _messaging.subscribeToTopic(fareUpdatesTopic);
      debugPrint('Terdaftar topik FCM: $fareUpdatesTopic');
    } catch (e) {
      debugPrint('Gagal daftar topik FCM: $e');
    }
  }

  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    authorizationStatus.value = settings.authorizationStatus;
    debugPrint('Status izin: ${settings.authorizationStatus}');
  }

  void _listenRegistration() {
    _registrationSubscription?.cancel();
    _registrationSubscription = _messaging.onRegistered.listen(
      (String id) {
        installationId.value = id;
        debugPrint('Firebase Installation ID: $id');
      },
      onError: (Object error) {
        debugPrint('Gagal registrasi ke FCM: $error');
      },
    );
  }

  void _listenMessages() {
    _messageSubscription?.cancel();
    _messageSubscription = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Pesan foreground: ${message.messageId}');
      debugPrint('Data pesan: ${message.data}');
      onMessageReceived?.call(message);
      unawaited(_handleForegroundMessage(message));
    });

    _openedAppSubscription?.cancel();
    _openedAppSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      onMessageReceived?.call(message);
      _handleMessageTap(message);
    });
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    await _showNativeSystemNotification(message);
  }

  Future<void> _showNativeSystemNotification(RemoteMessage message) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final title = message.notification?.title ??
        (message.data['title'] as String?) ??
        'Notifikasi baru KOMAH';
    final body =
        message.notification?.body ?? (message.data['body'] as String?) ?? '';
    final data = <String, dynamic>{
      ...message.data,
      'title': title,
      'body': body,
    };
    try {
      await _soundChannel.invokeMethod<void>('showSystemNotification', {
        'title': title,
        'body': body,
        'data': data,
      });
    } catch (_) {
      unawaited(_playNotificationSound());
      _showInAppBanner(message);
    }
  }

  Future<void> _handleNativeMethodCall(MethodCall call) async {
    if (call.method != 'onNativeNotificationTap') return;
    final raw = call.arguments;
    if (raw is! Map) return;
    final payload = <String, dynamic>{};
    raw.forEach((key, value) {
      if (key != null && value != null) {
        payload[key.toString()] = value;
      }
    });
    _handlePayloadTap(payload);
  }

  Future<void> _checkPendingNativeTap() async {
    try {
      final raw = await _soundChannel.invokeMethod<dynamic>(
        'consumePendingTapPayload',
      );
      if (raw is Map && raw.isNotEmpty) {
        final payload = <String, dynamic>{};
        raw.forEach((key, value) {
          if (key != null && value != null) {
            payload[key.toString()] = value;
          }
        });
        _pendingNativeTapPayload = payload;
      }
    } catch (_) {
    }
  }

  Future<void> _playNotificationSound() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _soundChannel.invokeMethod<void>('playDefaultSound');
    } catch (_) {
    }
  }

  Future<void> _handleInitialMessage() async {
    final RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      onMessageReceived?.call(initialMessage);
      _pendingInitialMessage = initialMessage;
    }
  }

  bool _isFareChangeType(String? type) {
    return type == 'fareEstimateChanged' ||
        type == 'fare_estimate_changed' ||
        type == 'estimasi_tarif_berubah' ||
        type == 'fare_changed' ||
        type == 'tarif_berubah';
  }

  void _showInAppBanner(RemoteMessage message) {
    final overlayContext = navigatorKey.currentState?.overlay?.context;
    if (overlayContext == null) return;

    final title = message.notification?.title ??
        (message.data['title'] as String?) ??
        'Notifikasi baru KOMAH';
    final body =
        message.notification?.body ?? (message.data['body'] as String?) ?? '';
    final type = message.data['type'] as String?;

    _showBannerInternal(
      overlayContext: overlayContext,
      title: title,
      body: body,
      icon: _isFareChangeType(type)
          ? Icons.price_change_outlined
          : Icons.notifications_active_outlined,
      onTapAction: () => _handleMessageTap(message),
    );
  }

  void _dismissActiveBanner() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
    _activeBannerEntry?.remove();
    _activeBannerEntry = null;
  }

  void showLocalNotificationBanner({
    BuildContext? context,
    required String title,
    required String body,
    String? type,
    String? orderId,
    Map<String, dynamic>? data,
    bool openNotificationsOnTap = false,
  }) {
    final overlayContext =
        context ?? navigatorKey.currentState?.overlay?.context;
    if (overlayContext == null) return;
    _showBannerInternal(
      overlayContext: overlayContext,
      title: title,
      body: body,
      icon: _isFareChangeType(type)
          ? Icons.price_change_outlined
          : Icons.notifications_active_outlined,
      onTapAction: () {
        if (openNotificationsOnTap) {
          navigatorKey.currentState?.pushNamed(AppRoutes.notifications);
          return;
        }
        _navigateByType(
          type: type,
          orderId: orderId,
          data: data,
        );
      },
    );
  }

  void _showBannerInternal({
    required BuildContext overlayContext,
    required String title,
    required String body,
    required IconData icon,
    required VoidCallback onTapAction,
  }) {
    final overlay =
        Overlay.maybeOf(overlayContext, rootOverlay: true) ??
        navigatorKey.currentState?.overlay;
    if (overlay == null) return;

    _dismissActiveBanner();

    final bannerKey = ValueKey<String>(
      'top-notif-${DateTime.now().microsecondsSinceEpoch}',
    );
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: TweenAnimationBuilder<Offset>(
              tween: Tween<Offset>(
                begin: const Offset(0, -1),
                end: Offset.zero,
              ),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              builder: (context, offset, child) {
                return FractionalTranslation(
                  translation: offset,
                  child: child,
                );
              },
              child: Dismissible(
                key: bannerKey,
                direction: DismissDirection.up,
                onDismissed: (_) {
                  if (_activeBannerEntry == entry) {
                    _bannerTimer?.cancel();
                    _bannerTimer = null;
                    _activeBannerEntry = null;
                  }
                  entry.remove();
                },
                child: Material(
                  color: AppColors.transparent,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _dismissActiveBanner();
                      onTapAction();
                    },
                    child: Container(
                      padding: AppSpacing.summaryCardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(AppRadius.floatingBar),
                        border: Border.all(
                          color: AppColors.border,
                          width: AppSpacing.borderThin,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.floatingShadow,
                            blurRadius: AppSpacing.floatingShadowBlur,
                            offset: Offset(0, AppSpacing.floatingShadowOffsetY),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: AppSizes.pinCircleSm,
                            height: AppSizes.pinCircleSm,
                            decoration: const BoxDecoration(
                              color: AppColors.peach,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              icon,
                              color: AppColors.purpleDark,
                              size: AppSizes.iconMd,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text('KOMah', style: AppTextStyles.spotSectionHeader),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text('• Baru saja', style: AppTextStyles.notificationTime),
                                    const Spacer(),
                                    Text('Lihat', style: AppTextStyles.bannerUndo),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  title,
                                  maxLines: AppSizes.singleLine,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.cardTitle,
                                ),
                                if (body.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    body,
                                    maxLines: AppSizes.addressMaxLines,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.cardSubtitle,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    _activeBannerEntry = entry;
    void insertNow() {
      if (_activeBannerEntry != entry) return;
      overlay.insert(entry);
      _bannerTimer = Timer(const Duration(seconds: 8), _dismissActiveBanner);
    }

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => insertNow());
    } else {
      insertNow();
    }
  }

  void _handleMessageTap(RemoteMessage message) {
    final payload = <String, dynamic>{
      ...message.data,
      if (message.notification?.title != null && !message.data.containsKey('title'))
        'title': message.notification!.title,
      if (message.notification?.body != null && !message.data.containsKey('body'))
        'body': message.notification!.body,
    };
    _handlePayloadTap(payload);
  }

  void _handlePayloadTap(Map<String, dynamic> payload) {
    final String? type = payload['type']?.toString();
    final String? orderId =
        (payload['orderId'] ?? payload['itemId'])?.toString();
    _navigateByType(type: type, orderId: orderId, data: payload);
  }

  void _navigateByType({
    String? type,
    String? orderId,
    Map<String, dynamic>? data,
  }) {
    if (orderId != null && orderId.trim().isNotEmpty) {
      onOrderSelected?.call(orderId.trim());
    }

    final nav = navigatorKey.currentState;
    if (nav == null) return;

    switch (type) {
      case 'fareEstimateChanged':
      case 'fare_estimate_changed':
      case 'estimasi_tarif_berubah':
      case 'fare_changed':
      case 'tarif_berubah':
        if (data != null) {
          onCampusSpotPayload?.call(data);
        }
        nav.pushNamed(AppRoutes.fareEstimate);
      case 'campusSpot':
      case 'campus_spot':
      case 'titik_populer':
        if (data != null) {
          onCampusSpotPayload?.call(data);
        }
        nav.pushNamed(AppRoutes.campusSpots);
      case 'favoriteAddress':
      case 'favorite_address':
      case 'alamat_favorit':
        nav.pushNamed(AppRoutes.favoriteAddresses);
      case 'orderCompleted':
      case 'order_completed':
      case 'completed':
        nav.pushNamed(AppRoutes.orderCompleted);
      case 'orderCreated':
      case 'order_created':
      case 'created':
        nav.pushNamed(AppRoutes.notifications);
      case 'driverHeadingToPickup':
      case 'driverArrived':
      case 'tripStarted':
      case 'tracking':
      case 'order_tracking':
        nav.pushNamed(AppRoutes.orderTracking);
      case 'orderHistory':
      case 'order_history':
        nav.pushNamed(AppRoutes.orderHistory);
      case 'komplain':
      case 'complaint':
      case 'complaintStatusChanged':
        final targetComplaint =
            (data?['complaintId'] ?? data?['itemId'] ?? orderId)
                ?.toString()
                .trim();
        if (targetComplaint != null && targetComplaint.isNotEmpty) {
          nav.pushNamed(AppRoutes.complaintDetail, arguments: targetComplaint);
        } else {
          nav.pushNamed(AppRoutes.complaints);
        }
      case 'ulasan':
      case 'review':
      case 'reviewSaved':
        nav.pushNamed(AppRoutes.reviews);
      default:
        nav.pushNamed(AppRoutes.notifications);
    }
  }

  void dispose() {
    _dismissActiveBanner();
    _registrationSubscription?.cancel();
    _messageSubscription?.cancel();
    _openedAppSubscription?.cancel();
    installationId.dispose();
    authorizationStatus.dispose();
  }
}
