import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../routes/app_routes.dart';
import '../../order_tracking/providers/notification_provider.dart';
import '../models/complaint.dart';
import '../models/review.dart';

/// Layanan notifikasi Heads-Up Bersuara untuk Modul 5 & FCM (sesuai Modul Praktikum Pertemuan 03).
/// Menampilkan:
/// 1. Popup notifikasi sistem Android asli di bagian atas layar DENGAN SUARA & GETAR (`Importance.max`, `Priority.max`, `playSound: true`).
/// 2. Banner dalam aplikasi di bagian atas layar (`NotificationService.showLocalNotificationBanner`).
/// 3. Navigasi langsung ke layar Detail Komplain / Ulasan Saya saat popup notifikasi ditekan (`navigatorKey`).
class M5NotificationService {
  M5NotificationService._();

  static final M5NotificationService instance = M5NotificationService._();

  static const String _m5ChannelId = 'komah_m5_popup_sound_v1';
  static const String _fcmChannelId = 'komah_fcm_popup_sound_v1';

  static const AndroidNotificationChannel _modul5Channel =
      AndroidNotificationChannel(
    _m5ChannelId,
    'Popup Ulasan & Komplain KOMah',
    description:
        'Notifikasi popup bersuara saat ulasan tersimpan dan status komplain berubah.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  /// Channel default FCM sesuai AndroidManifest.xml agar push dari Firebase Console muncul popup bersuara.
  static const AndroidNotificationChannel _fcmDefaultChannel =
      AndroidNotificationChannel(
    _fcmChannelId,
    'Push Notification Firebase KOMah',
    description: 'Saluran utama push notification Firebase Cloud Messaging.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _permissionGranted = false;

  NotificationProvider? _notificationProvider;
  GlobalKey<NavigatorState>? _navigatorKey;

  bool get _isSupportedPlatform =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  void attach({
    required NotificationProvider notificationProvider,
    required GlobalKey<NavigatorState> navigatorKey,
  }) {
    _notificationProvider = notificationProvider;
    _navigatorKey = navigatorKey;
  }

  Future<void> initialize() async {
    if (_initialized || !_isSupportedPlatform) return;

    try {
      final ok = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          ),
        ),
        onDidReceiveNotificationResponse: (details) {
          handlePayloadTap(details.payload ?? '');
        },
      );
      if (ok != true) return;

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.createNotificationChannel(_modul5Channel);
        await androidImpl?.createNotificationChannel(_fcmDefaultChannel);
      }

      _initialized = true;
      await requestPermission();
    } on PlatformException catch (e) {
      debugPrint('Inisialisasi M5NotificationService gagal: $e');
    } on MissingPluginException catch (e) {
      debugPrint('Plugin notifikasi lokal tidak tersedia: $e');
    } on UnsupportedError catch (e) {
      debugPrint('Platform tidak mendukung notifikasi lokal: $e');
    }
  }

  bool handlePayloadTap(String payload) {
    final nav = _navigatorKey?.currentState;
    if (nav == null) return false;

    if (payload.startsWith('complaint:')) {
      final codeOrId = payload.substring('complaint:'.length).trim();
      if (codeOrId.isNotEmpty) {
        nav.pushNamed(AppRoutes.complaintDetail, arguments: codeOrId);
      } else {
        nav.pushNamed(AppRoutes.complaints);
      }
      return true;
    }

    if (payload.startsWith('review:')) {
      nav.pushNamed(AppRoutes.reviews);
      return true;
    }

    return false;
  }

  Future<bool> requestPermission() async {
    if (!_initialized) return false;
    try {
      bool? granted;
      if (kIsWeb) {
        final webPlugin = _plugin.resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin>();
        if (webPlugin == null) return false;
        granted = webPlugin.permissionStatus == WebNotificationPermission.granted
            ? true
            : await webPlugin.requestNotificationsPermission();
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        granted = await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        granted = await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }
      _permissionGranted = granted ?? true;
      return _permissionGranted;
    } catch (_) {
      return false;
    }
  }

  /// Pemicu notifikasi Popup Sistem Android Bersuara saat ulasan berhasil disimpan (FR-17).
  /// Tidak menampilkan banner UI tambahan di dalam layar agar tidak bertumpuk ganda.
  Future<void> notifyReviewSaved(ReviewItem review) async {
    final title = 'Ulasan untuk ${review.driverName} tersimpan';
    final body =
        'Terima kasih! Penilaian ${review.rating} bintang pada pesanan ${review.orderId} sudah tercatat.';

    _recordToHistoryOnly(
      id: 'm5-review-${review.id}',
      title: title,
      body: body,
      type: 'ulasan',
      orderId: review.orderId,
    );

    await _showSystemHeadsUpWithSound(
      id: 50000 + (review.id % 10000),
      title: title,
      body: body,
      payload: 'review:${review.id}',
    );
  }

  /// Pemicu notifikasi Popup Sistem Android Bersuara saat status komplain berubah (FR-18).
  /// Tidak menampilkan banner UI tambahan di dalam layar agar tidak bertumpuk ganda.
  Future<void> notifyComplaintStatusChanged(ComplaintItem complaint) async {
    final title =
        'Komplain ${complaint.complaintNumber} ${complaint.status.toLowerCase()}';
    final body = switch (complaint.status) {
      'Diproses' =>
        'Laporan "${complaint.category}" sedang diperiksa oleh tim KOMAh.',
      'Selesai' =>
        'Laporan "${complaint.category}" telah selesai ditinjau dan ditutup.',
      _ => 'Status komplain diperbarui menjadi ${complaint.status}.',
    };

    _recordToHistoryOnly(
      id: 'm5-complaint-${complaint.id}-${complaint.status.toLowerCase()}',
      title: title,
      body: body,
      type: 'komplain',
      orderId: complaint.complaintNumber,
    );

    await _showSystemHeadsUpWithSound(
      id: 60000 + (complaint.id % 10000),
      title: title,
      body: body,
      payload: 'complaint:${complaint.complaintNumber}',
    );
  }

  void _recordToHistoryOnly({
    required String id,
    required String title,
    required String body,
    required String type,
    required String orderId,
  }) {
    _notificationProvider?.addIncomingNotification(
      id: id,
      title: title,
      body: body,
      typeRaw: type,
      orderId: orderId,
      sourceModule: 'modul_5',
    );
  }

  Future<void> _showSystemHeadsUpWithSound({
    required int id,
    required String title,
    required String body,
    required String payload,
    String channelId = _m5ChannelId,
    String channelName = 'Popup Ulasan & Komplain KOMah',
  }) async {
    if (!_initialized) await initialize();

    // Bunyikan nada sistem & getaran ringan agar di emulator maupun HP asli selalu terdengar jelas.
    try {
      await SystemSound.play(SystemSoundType.alert);
      await HapticFeedback.mediumImpact();
    } catch (_) {}

    if (!_initialized) return;
    if (!_permissionGranted) await requestPermission();

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: payload,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription:
                'Notifikasi popup bersuara saat ulasan tersimpan dan status komplain berubah.',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            visibility: NotificationVisibility.public,
            ticker: title,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
          web: const WebNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('Gagal menampilkan system heads-up notification: $e');
    }
  }
}
