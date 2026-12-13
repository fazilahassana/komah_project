import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:komah_project/data/address_repository.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/favorite_address/providers/favorite_address_provider.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/rating_komplain/models/m5_order_info.dart';
import 'package:komah_project/features/rating_komplain/providers/complaint_provider.dart';
import 'package:komah_project/features/rating_komplain/providers/emergency_contact_provider.dart';
import 'package:komah_project/features/rating_komplain/providers/review_provider.dart';
import 'package:komah_project/features/rating_komplain/services/m5_notification_service.dart';
import 'package:komah_project/repositories/order_repository.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'routes/app_routes.dart';
import 'services/notification_service.dart';
import 'services/order_notification_service.dart';
import 'services/payment_notification_service.dart';
import 'theme/app_colors.dart';

/// Kunci navigator global untuk berpindah layar saat notifikasi FCM ditekan.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

final NotificationProvider _notificationProvider = NotificationProvider();
final OrderProvider _orderProvider = OrderProvider();
final CampusSpotProvider _campusSpotProvider = CampusSpotProvider()
  ..onFareChangeDispatched = ({
    required String notifId,
    required String title,
    required String body,
    required String pickup,
    required String destination,
    required int oldFare,
    required int newFare,
    required double distanceKm,
    required String service,
    required bool sentViaFcm,
  }) {
    notificationService.notifyFareChangedAutomatically(
      notifId: notifId,
      title: title,
      body: body,
      pickup: pickup,
      destination: destination,
      oldFare: oldFare,
      newFare: newFare,
      distanceKm: distanceKm,
      service: service,
      sentViaFcm: sentViaFcm,
      onLocalPersist: () => _notificationProvider.addIncomingNotification(
        id: notifId,
        title: title,
        body: body,
        typeRaw: 'fareEstimateChanged',
        orderId: '',
        sourceModule: 'modul_2',
      ),
    );
  };
final DriverProvider _driverProvider = DriverProvider()
  ..addListener(_syncAssignedDriversToMySql);
final ReviewProvider _reviewProvider = ReviewProvider()
  ..onReviewSaved = M5NotificationService.instance.notifyReviewSaved;
final ComplaintProvider _complaintProvider = ComplaintProvider()
  ..onComplaintStatusChanged =
      M5NotificationService.instance.notifyComplaintStatusChanged;

/// Simpan driver yang dipilih pada Modul 3 ke tabel MySQL `order_drivers` secara otomatis,
/// sehingga saat pesanan selesai, driver tersebut muncul pada Beri Rating & Ulasan serta Komplain.
void _syncAssignedDriversToMySql() {
  for (final order in OrderRepository().orders) {
    final orderId = order.id;
    if (orderId == null) continue;
    final assigned = _driverProvider.assignedDriverFor(orderId);
    if (assigned == null) continue;
    M5OrderDriverSync.syncAssignedDriver(
      numericOrderId: orderId,
      orderNumber: order.orderNumber,
      driverId: assigned.id,
      driverName: assigned.name,
      driverVehicle: assigned.vehicle,
      driverPlate: assigned.plate,
      driverRating: assigned.rating,
    );
  }
}

final NotificationService notificationService = NotificationService(
  navigatorKey,
  onMessageReceived: (message) {
    final title =
        message.notification?.title ??
        (message.data['title'] as String?) ??
        'Notifikasi baru KOMAH';
    final body =
        message.notification?.body ??
        (message.data['body'] as String?) ??
        'Ada pembaruan untuk pesanan kamu.';
    final typeRaw =
        (message.data['type'] as String?) ?? 'driverHeadingToPickup';
    final orderId =
        ((message.data['orderId'] ??
                message.data['orderNumber'] ??
                message.data['itemId']) as String?) ??
        (typeRaw == 'fareEstimateChanged' ? '' : '#KM-02418');
    final sourceModule =
        (message.data['modul_asal'] ?? message.data['sourceModule']) as String?;
    _notificationProvider.addIncomingNotification(
      id: (message.data['notifId'] as String?) ??
          message.messageId ??
          'fcm-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      body: body,
      typeRaw: typeRaw,
      orderId: orderId,
      sourceModule: sourceModule,
    );
  },
  onOrderSelected: (orderId) => _orderProvider.selectOrder(orderId),
  onCampusSpotPayload:
      (data) => _campusSpotProvider.applyNotificationPayload(data),
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PaymentNotificationService.instance.attach(navigatorKey: navigatorKey);
  await PaymentNotificationService.instance.initialize();
  M5NotificationService.instance.attach(
    notificationProvider: _notificationProvider,
    navigatorKey: navigatorKey,
  );
  await M5NotificationService.instance.initialize();
  OrderNotificationService.instance.attach(
    notificationProvider: _notificationProvider,
    navigatorKey: navigatorKey,
  );
  await OrderNotificationService.instance.initialize();
  OrderNotificationService.instance.startOrderStatusPolling();
  _complaintProvider
    ..loadComplaints()
    ..startStatusPolling();

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await notificationService.init();
    } catch (e) {
      debugPrint('Firebase init dilewati: $e');
    }
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => FavoriteAddressProvider()),
        ChangeNotifierProvider.value(value: _notificationProvider),
        ChangeNotifierProvider.value(value: _orderProvider),
        ChangeNotifierProvider(create: (_) => PaymentProvider()),
        ChangeNotifierProvider.value(value: _campusSpotProvider),
        ChangeNotifierProvider.value(value: _driverProvider),
        ChangeNotifierProvider(create: (_) => AddressRepository()..load()),
        ChangeNotifierProvider(create: (_) => AddressFormController()),
        ChangeNotifierProvider(create: (_) => EmergencyContactProvider()),
        ChangeNotifierProvider.value(value: _reviewProvider),
        ChangeNotifierProvider.value(value: _complaintProvider),
      ],
      child: const KomahApp(),
    ),
  );
}

class KomahApp extends StatelessWidget {
  const KomahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KOMAH',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.brandPurple,
          surface: AppColors.background,
        ),
        textTheme: GoogleFonts.poppinsTextTheme(),
        scaffoldBackgroundColor: AppColors.background,
        useMaterial3: true,
      ),
      // [NAVIGATION] Named route
      initialRoute: AppRoutes.splash,
      routes: AppRoutes.routes,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      onUnknownRoute: AppRoutes.onUnknownRoute,
    );
  }
}
