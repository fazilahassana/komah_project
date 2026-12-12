import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../features/payment/models/payment_data.dart';

class PaymentNotificationService {
  PaymentNotificationService._();

  static final PaymentNotificationService instance =
      PaymentNotificationService._();

  static const _channel = AndroidNotificationChannel(
    'komah_payment_status',
    'Status Pembayaran',
    description: 'Pemberitahuan status pembayaran KOMah.',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _permissionGranted = false;

  bool get _isSupportedPlatform =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> initialize() async {
    if (_initialized || !_isSupportedPlatform) return;

    try {
      final initialized = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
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
    } on PlatformException catch (error, stackTrace) {
      debugPrint(
        'Inisialisasi notifikasi pembayaran gagal: $error\n$stackTrace',
      );
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint(
        'Plugin notifikasi pembayaran tidak tersedia: $error\n$stackTrace',
      );
    } on UnsupportedError catch (error, stackTrace) {
      debugPrint('Notifikasi pembayaran tidak didukung: $error\n$stackTrace');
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
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Permintaan izin notifikasi gagal: $error\n$stackTrace');
      return false;
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint(
        'Plugin notifikasi pembayaran tidak tersedia: $error\n$stackTrace',
      );
      return false;
    } on UnsupportedError catch (error, stackTrace) {
      debugPrint('Izin notifikasi tidak didukung: $error\n$stackTrace');
      return false;
    }
  }

  Future<bool> showPaymentConfirmed(PaymentOrder order) async {
    if (!_initialized || !_permissionGranted) return false;

    try {
      await _plugin.show(
        id: order.id.hashCode & 0x7fffffff,
        title: 'Pembayaran berhasil (demo)',
        body:
            'Pesanan ${order.id} sebesar ${order.formattedTotalCost} telah dikonfirmasi.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'komah_payment_status',
            'Status Pembayaran',
            channelDescription: 'Pemberitahuan status pembayaran KOMah.',
            importance: Importance.high,
            priority: Priority.high,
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
    } on PlatformException catch (error, stackTrace) {
      debugPrint(
        'Notifikasi pembayaran gagal ditampilkan: $error\n$stackTrace',
      );
      return false;
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint(
        'Plugin notifikasi pembayaran tidak tersedia: $error\n$stackTrace',
      );
      return false;
    } on UnsupportedError catch (error, stackTrace) {
      debugPrint('Notifikasi pembayaran tidak didukung: $error\n$stackTrace');
      return false;
    } on StateError catch (error, stackTrace) {
      debugPrint('Notifikasi pembayaran gagal disiapkan: $error\n$stackTrace');
      return false;
    }
  }
}
