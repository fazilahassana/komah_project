import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../routes/app_routes.dart';

/// Handler top-level untuk pesan FCM saat aplikasi di background atau terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Pesan background diterima: ${message.messageId}');
  debugPrint('Data: ${message.data}');
}

/// Mengatur izin notifikasi, registrasi Firebase Installation ID (FID),
/// banner foreground bergaya KOMAH, serta navigasi saat notifikasi ditekan.
class NotificationService {
  NotificationService(
    this.navigatorKey, {
    this.onMessageReceived,
    this.onOrderSelected,
    this.onCampusSpotPayload,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final void Function(RemoteMessage message)? onMessageReceived;
  final void Function(String orderId)? onOrderSelected;
  final void Function(Map<String, dynamic> data)? onCampusSpotPayload;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  /// Firebase Installation ID (FID) perangkat ini untuk pengiriman uji di Firebase Console.
  final ValueNotifier<String?> installationId = ValueNotifier<String?>(null);

  /// Status izin notifikasi yang diberikan pengguna.
  final ValueNotifier<AuthorizationStatus?> authorizationStatus =
      ValueNotifier<AuthorizationStatus?>(null);

  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;
  RemoteMessage? _pendingInitialMessage;
  bool _initialized = false;

  bool get hasPendingInitialMessage => _pendingInitialMessage != null;

  /// Menjalankan navigasi tertunda bila aplikasi dibuka dari notifikasi saat terminated.
  void consumePendingInitialMessage() {
    final pending = _pendingInitialMessage;
    if (pending == null) return;
    _pendingInitialMessage = null;
    _handleMessageTap(pending);
  }

  Future<void> init() async {
    if (_initialized) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _initialized = true;

    try {
      await _requestPermission();
      _listenRegistration();
      await _messaging.register();
      _listenMessages();
      await _handleInitialMessage();
    } catch (e) {
      debugPrint('Inisialisasi FCM gagal: $e');
    }
  }

  /// Meminta izin menampilkan notifikasi (wajib pada Android 13+).
  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission();
    authorizationStatus.value = settings.authorizationStatus;
    debugPrint('Status izin: ${settings.authorizationStatus}');
  }

  /// Berlangganan onRegistered SEBELUM memanggil register() agar FID tidak terlewat.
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
      _showInAppBanner(message);
    });

    _openedAppSubscription?.cancel();
    _openedAppSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      onMessageReceived?.call(message);
      _handleMessageTap(message);
    });
  }

  /// Menangani notifikasi yang membuka aplikasi dari keadaan terminated.
  Future<void> _handleInitialMessage() async {
    final RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      onMessageReceived?.call(initialMessage);
      _pendingInitialMessage = initialMessage;
    }
  }

  /// Menampilkan banner notifikasi lokal (mis. saat estimasi tarif Modul 2 berubah).
  void showLocalNotificationBanner({
    required String title,
    required String body,
    String type = 'fareEstimateChanged',
    String? orderId,
    bool openNotificationsOnTap = false,
  }) {
    final overlayContext = navigatorKey.currentState?.overlay?.context;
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
        _navigateByType(type: type, orderId: orderId);
      },
    );
  }

  bool _isFareChangeType(String? type) {
    return type == 'fareEstimateChanged' ||
        type == 'fare_estimate_changed' ||
        type == 'estimasi_tarif_berubah' ||
        type == 'fare_changed' ||
        type == 'tarif_berubah';
  }

  /// Menampilkan banner notifikasi di dalam aplikasi saat foreground (nuansa UI KOMAH).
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

  void _showBannerInternal({
    required BuildContext overlayContext,
    required String title,
    required String body,
    required IconData icon,
    required VoidCallback onTapAction,
  }) {
    final messenger = ScaffoldMessenger.of(overlayContext);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.textTitle,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          content: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              messenger.hideCurrentSnackBar();
              onTapAction();
            },
            child: Row(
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
                      Text(
                        title,
                        maxLines: AppSizes.singleLine,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.buttonPrimary,
                      ),
                      if (body.isNotEmpty)
                        Text(
                          body,
                          maxLines: AppSizes.addressMaxLines,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headerSubtitle,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          action: SnackBarAction(
            label: 'Lihat',
            textColor: AppColors.amber,
            onPressed: onTapAction,
          ),
        ),
      );
  }

  /// Membaca payload Custom data ('type' & 'orderId'/'itemId') lalu membuka layar tujuan.
  void _handleMessageTap(RemoteMessage message) {
    final String? type = message.data['type'] as String?;
    final String? orderId =
        (message.data['orderId'] ?? message.data['itemId']) as String?;
    final payload = <String, dynamic>{
      ...message.data,
      if (message.notification?.title != null && !message.data.containsKey('title'))
        'title': message.notification!.title,
      if (message.notification?.body != null && !message.data.containsKey('body'))
        'body': message.notification!.body,
    };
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
      case 'driverHeadingToPickup':
      case 'driverArrived':
      case 'tripStarted':
      case 'tracking':
      case 'order_tracking':
        nav.pushNamed(AppRoutes.orderTracking);
      case 'orderHistory':
      case 'order_history':
        nav.pushNamed(AppRoutes.orderHistory);
      default:
        nav.pushNamed(AppRoutes.notifications);
    }
  }

  void dispose() {
    _registrationSubscription?.cancel();
    _messageSubscription?.cancel();
    _openedAppSubscription?.cancel();
    installationId.dispose();
    authorizationStatus.dispose();
  }
}
