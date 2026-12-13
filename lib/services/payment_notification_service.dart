import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../features/payment/models/payment_data.dart';
import '../routes/app_routes.dart';

class PaymentNotificationService {
  PaymentNotificationService._();

  static final PaymentNotificationService instance =
      PaymentNotificationService._();

  static const String _channelId = 'komah_m4_payment_popup_v1';

  static const _channel = AndroidNotificationChannel(
    _channelId,
    'Popup Status Pembayaran KOMah',
    description: 'Pemberitahuan popup bersuara status pembayaran KOMah.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _permissionGranted = false;
  GlobalKey<NavigatorState>? _navigatorKey;

  void attach({required GlobalKey<NavigatorState> navigatorKey}) {
    _navigatorKey = navigatorKey;
  }

  bool get _isSupportedPlatform =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> initialize() async {
    if (_initialized || !_isSupportedPlatform) return;

    try {
      final initialized = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (details) {
          _handlePayloadTap(details.payload ?? '');
        },
      );
      if (initialized != true) {
        debugPrint('Inisialisasi notifikasi pembayaran tidak tersedia.');
        return;
      }

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.createNotificationChannel(_channel);
      }
      _initialized = true;
    } on Object catch (error, stackTrace) {
      debugPrint(
        'Inisialisasi notifikasi pembayaran gagal: $error\n$stackTrace',
      );
    }
  }

  Future<bool> requestPermission() async {
    if (!_initialized) await initialize();
    if (!_initialized) return false;

    try {
      bool? granted;
      if (kIsWeb) {
        final webPlugin =
            _plugin
                .resolvePlatformSpecificImplementation<
                  WebFlutterLocalNotificationsPlugin
                >();
        if (webPlugin == null) return false;
        granted =
            webPlugin.permissionStatus == WebNotificationPermission.granted
                ? true
                : await webPlugin.requestNotificationsPermission();
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        granted =
            await _plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission();
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        granted = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }

      _permissionGranted = granted == true;
      return _permissionGranted;
    } on Object catch (error, stackTrace) {
      debugPrint('Permintaan izin notifikasi gagal: $error\n$stackTrace');
      return false;
    }
  }

  void _handlePayloadTap(String payload) {
    final nav = _navigatorKey?.currentState;
    if (nav == null || !payload.startsWith('payment:')) return;
    final parts = payload.split(':');
    final status = parts.length > 1 ? parts[1].trim() : 'verified';
    final orderId = parts.length > 2 ? parts.sublist(2).join(':').trim() : '';
    final route = (status == 'pending' || status == 'failed')
        ? AppRoutes.paymentMethod
        : status == 'verifying'
            ? AppRoutes.paymentVerification
            : AppRoutes.paymentSuccess;
    nav.pushNamed(
      route,
      arguments: <String, dynamic>{
        if (orderId.isNotEmpty) 'orderId': orderId,
        'paymentStatus': status,
      },
    );
  }

  Future<bool> showPaymentConfirmed(
    PaymentOrder order, {
    String methodLabel = 'QRIS',
  }) async {
    if (!_initialized) await initialize();
    if (!_initialized || !_permissionGranted) return false;

    try {
      await _plugin.show(
        id: order.id.hashCode & 0x7fffffff,
        title: 'Pembayaran Berhasil!',
        body:
            'Pembayaran $methodLabel pesanan ${order.id} sebesar ${order.formattedTotalCost} telah dikonfirmasi (Lunas).',
        payload: 'payment:verified:${order.id}',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Popup Status Pembayaran KOMah',
            channelDescription:
                'Pemberitahuan popup bersuara status pembayaran KOMah.',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            visibility: NotificationVisibility.public,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
          web: WebNotificationDetails(),
        ),
      );
      return true;
    } on Object catch (error, stackTrace) {
      debugPrint(
        'Notifikasi pembayaran gagal ditampilkan: $error\n$stackTrace',
      );
      return false;
    }
  }
}
