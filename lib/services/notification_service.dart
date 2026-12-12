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
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final void Function(RemoteMessage message)? onMessageReceived;
  final void Function(String orderId)? onOrderSelected;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  /// Firebase Installation ID (FID) perangkat ini untuk pengiriman uji di Firebase Console.
  final ValueNotifier<String?> installationId = ValueNotifier<String?>(null);

  /// Status izin notifikasi yang diberikan pengguna.
  final ValueNotifier<AuthorizationStatus?> authorizationStatus =
      ValueNotifier<AuthorizationStatus?>(null);

  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;
  bool _initialized = false;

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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleMessageTap(initialMessage);
      });
    }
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

    ScaffoldMessenger.of(overlayContext)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.textTitle,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          content: Row(
            children: [
              Container(
                width: AppSizes.pinCircleSm,
                height: AppSizes.pinCircleSm,
                decoration: const BoxDecoration(
                  color: AppColors.peach,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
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
          action: SnackBarAction(
            label: 'Lihat',
            textColor: AppColors.amber,
            onPressed: () => _handleMessageTap(message),
          ),
        ),
      );
  }

  /// Membaca payload Custom data ('type' & 'orderId'/'itemId') lalu membuka layar tujuan.
  void _handleMessageTap(RemoteMessage message) {
    final String? type = message.data['type'] as String?;
    final String? orderId =
        (message.data['orderId'] ?? message.data['itemId']) as String?;

    if (orderId != null && orderId.trim().isNotEmpty) {
      onOrderSelected?.call(orderId.trim());
    }

    final nav = navigatorKey.currentState;
    if (nav == null) return;

    switch (type) {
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
