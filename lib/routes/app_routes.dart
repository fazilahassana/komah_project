import 'package:flutter/material.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/models/fare_estimate.dart';
import 'package:komah_project/features/campus_spots/screens/campus_spot_screen.dart';
import 'package:komah_project/features/campus_spots/screens/fare_estimate_screen.dart';
import 'package:komah_project/features/driver_selection/models/driver_profile.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/driver_selection/screens/driver_selection_screen.dart';
import 'package:komah_project/features/driver_selection/screens/driver_success_screen.dart';
import 'package:komah_project/features/favorite_address/screens/address_form_screen.dart';
import 'package:komah_project/features/favorite_address/screens/address_saved_screen.dart';
import 'package:komah_project/features/favorite_address/screens/deleting_address_screen.dart';
import 'package:komah_project/features/favorite_address/screens/favorite_address_list_screen.dart';
import 'package:komah_project/features/favorite_address/screens/map_picker_screen.dart';
import 'package:komah_project/features/favorite_address/screens/saving_address_screen.dart';
import 'package:komah_project/features/order_tracking/screens/chat_list_screen.dart';
import 'package:komah_project/features/order_tracking/screens/driver_chat_screen.dart';
import 'package:komah_project/features/order_tracking/screens/notification_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_completed_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_history_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_tracking_screen.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/screens/payment_cash_screen.dart';
import 'package:komah_project/features/payment/screens/payment_detail_screen.dart';
import 'package:komah_project/features/payment/screens/payment_history_screen.dart';
import 'package:komah_project/features/payment/screens/payment_method_screen.dart';
import 'package:komah_project/features/payment/screens/payment_qris_screen.dart';
import 'package:komah_project/features/payment/screens/payment_success_screen.dart';
import 'package:komah_project/features/payment/screens/payment_verification_screen.dart';
import 'package:komah_project/features/rating_komplain/models/complaint.dart';
import 'package:komah_project/features/rating_komplain/models/emergency_contact.dart';
import 'package:komah_project/features/rating_komplain/models/m5_order_info.dart';
import 'package:komah_project/features/rating_komplain/models/review.dart';
import 'package:komah_project/features/rating_komplain/screens/complaint_detail_screen.dart';
import 'package:komah_project/features/rating_komplain/screens/complaint_form_screen.dart';
import 'package:komah_project/features/rating_komplain/screens/complaint_list_screen.dart';
import 'package:komah_project/features/rating_komplain/screens/complaint_success_screen.dart';
import 'package:komah_project/features/rating_komplain/screens/emergency_contact_form_screen.dart';
import 'package:komah_project/features/rating_komplain/screens/emergency_contact_list_screen.dart';
import 'package:komah_project/features/rating_komplain/screens/help_center_screen.dart';
import 'package:komah_project/features/rating_komplain/screens/review_form_screen.dart';
import 'package:komah_project/features/rating_komplain/screens/review_list_screen.dart';
import 'package:komah_project/features/rating_komplain/screens/review_thank_you_screen.dart';
import 'package:komah_project/features/rating_komplain/screens/share_trip_screen.dart';
import '../models/item.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../screens/catatan_form_screen.dart';
import '../screens/change_password_screen.dart';
import '../screens/detail_screen.dart';
import '../screens/edit_profile_screen.dart';
import '../screens/home_page.dart';
import '../screens/login_page.dart';
import '../screens/not_found_screen.dart';
import '../screens/onboarding_page.dart';
import '../screens/order_cancel_page.dart';
import '../screens/order_confirmation_page.dart';
import '../screens/order_detail_page.dart';
import '../screens/order_form_page.dart';
import '../screens/order_success_page.dart';
import '../screens/orders_page.dart';
import '../screens/processing_page.dart';
import '../screens/profile_screen.dart';
import '../screens/register_page.dart';
import '../screens/select_service_page.dart';
import '../screens/splash_page.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String changePassword = '/change-password';

  static const String selectService = '/select-service';
  static const String orderForm = '/order-form';
  static const String orderEdit = '/order-edit';
  static const String orderConfirmation = '/order-confirmation';
  static const String processing = '/processing';
  static const String orderSuccess = '/order-success';
  static const String orders = '/orders';
  static const String orderDetail = '/order-detail';
  static const String orderCancel = '/order-cancel';
  static const String driverSelection = DriverSelectionScreen.routeName;
  static const String driverFound = DriverSuccessScreen.routeName;

  static const String favoriteAddresses = FavoriteAddressListScreen.routeName;
  static const String addressForm = AddressFormScreen.routeName;
  static const String savingAddress = SavingAddressScreen.routeName;
  static const String addressSaved = AddressSavedScreen.routeName;
  static const String deletingAddress = DeletingAddressScreen.routeName;
  static const String mapPicker = MapPickerScreen.routeName;
  static const String notifications = NotificationScreen.routeName;
  static const String orderTracking = OrderTrackingScreen.routeName;
  static const String chatList = ChatListScreen.routeName;
  static const String driverChat = DriverChatScreen.routeName;
  static const String orderHistory = OrderHistoryScreen.routeName;
  static const String orderCompleted = OrderCompletedScreen.routeName;
  static const String campusSpots = CampusSpotScreen.routeName;
  static const String fareEstimate = FareEstimateScreen.routeName;

  // ── Pembayaran ──
  static const String paymentMethod = '/payment-method';
  static const String paymentQris = '/payment-qris';
  static const String paymentCash = '/payment-cash';
  static const String paymentVerification = '/payment-verification';
  static const String paymentSuccess = '/payment-success';
  static const String paymentHistory = '/payment-history';
  static const String paymentDetail = '/payment-detail';

  // ── Modul 5: Pusat Bantuan (Rating, Komplain & Keselamatan) ──
  static const String helpCenter = HelpCenterScreen.routeName;
  static const String emergencyContacts = EmergencyContactListScreen.routeName;
  static const String emergencyContactForm =
      EmergencyContactFormScreen.routeName;
  static const String reviews = ReviewListScreen.routeName;
  static const String reviewForm = ReviewFormScreen.routeName;
  static const String reviewThankYou = ReviewThankYouScreen.routeName;
  static const String complaints = ComplaintListScreen.routeName;
  static const String complaintForm = ComplaintFormScreen.routeName;
  static const String complaintSuccess = ComplaintSuccessScreen.routeName;
  static const String complaintDetail = ComplaintDetailScreen.routeName;
  static const String shareTrip = ShareTripScreen.routeName;

  // ── Rute legacy (dipertahankan agar layar lama tetap kompilasi) ──
  static const String detail = '/detail';
  static const String catatanForm = '/catatan-form';
  static const String alamat = '/alamat';
  static const String alamatTambah = '/alamat/tambah';
  static const String alamatPeta = '/alamat/peta';
  static const String alamatMenyimpan = '/alamat/menyimpan';
  static const String alamatBerhasil = '/alamat/berhasil';
  static const String alamatMenghapus = '/alamat/menghapus';

  static Map<String, WidgetBuilder> get routes => {
    splash: (_) => const SplashPage(),
    onboarding: (_) => const OnboardingPage(),
    login: (_) => const LoginPage(),
    home: (_) => const HomePage(),
    chatList: (_) => const ChatListScreen(),
  };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case selectService:
        return _page<void>(
          SelectServicePage(initial: settings.arguments as String?),
          settings,
        );

      case register:
        return _page<String>(const RegisterPage(), settings);

      case profile:
        return _page<void>(const ProfileScreen(), settings);

      case editProfile:
        return _page<bool>(const EditProfileScreen(), settings);

      case changePassword:
        return _page<bool>(const ChangePasswordScreen(), settings);

      case orderForm:
        final args = settings.arguments;
        return _page<void>(
          OrderFormPage(
            service: args is String ? args : 'Antar Orang',
            initialOrder: args is Order ? args : null,
          ),
          settings,
        );

      case orderEdit:
        final order = settings.arguments as Order;
        return _page<Order>(
          OrderFormPage(
            service: order.service,
            initialOrder: order,
            editing: true,
          ),
          settings,
        );

      case orderConfirmation:
        return _page<void>(
          OrderConfirmationPage(order: settings.arguments as Order),
          settings,
        );

      case processing:
        return _page<void>(
          ProcessingPage(order: settings.arguments as Order),
          settings,
        );

      case orderSuccess:
        return _page<void>(
          OrderSuccessPage(order: settings.arguments as Order),
          settings,
        );

      case orders:
        return _page<void>(const OrdersPage(), settings);

      case orderDetail:
        return _page<void>(
          OrderDetailPage(order: settings.arguments as Order),
          settings,
        );

      case orderCancel:
        return _page<Order>(
          OrderCancelPage(order: settings.arguments as Order),
          settings,
        );

      case driverSelection:
        return _page<Order>(
          DriverSelectionScreen(order: settings.arguments as Order),
          settings,
        );

      case driverFound:
        final resolved = _resolveDriverFoundArgs(settings.arguments);
        return _page<void>(
          DriverSuccessScreen(
            order: resolved.$1,
            driver: resolved.$2,
          ),
          settings,
        );

      case favoriteAddresses:
        return _page<void>(const FavoriteAddressListScreen(), settings);
      case addressForm:
        return _page<void>(const AddressFormScreen(), settings);
      case savingAddress:
        return _page<void>(const SavingAddressScreen(), settings);
      case addressSaved:
        return _page<void>(const AddressSavedScreen(), settings);
      case deletingAddress:
        return _page<void>(const DeletingAddressScreen(), settings);
      case mapPicker:
        return _page<Object?>(const MapPickerScreen(), settings);

      case notifications:
        return _page<void>(const NotificationScreen(), settings);
      case orderTracking:
        return _page<void>(const OrderTrackingScreen(), settings);
      case driverChat:
        final args = settings.arguments;
        return _page<void>(
          DriverChatScreen(
            args: args is DriverChatArgs ? args : null,
          ),
          settings,
        );
      case orderHistory:
        return _page<void>(const OrderHistoryScreen(), settings);
      case orderCompleted:
        return _page<void>(const OrderCompletedScreen(), settings);

      case campusSpots:
        return _page<LocationSelectionResult?>(
          const CampusSpotScreen(),
          settings,
        );

      // ── Fitur Pembayaran ──
      case paymentMethod:
        return _page<void>(
          PaymentMethodScreen(
            order: _resolvePaymentOrderArg(settings.arguments),
          ),
          settings,
        );
      case paymentQris:
        return _page<void>(
          PaymentQrisScreen(
            order: _resolvePaymentOrderArg(settings.arguments),
          ),
          settings,
        );
      case paymentCash:
        return _page<void>(
          PaymentCashScreen(
            order: _resolvePaymentOrderArg(settings.arguments),
          ),
          settings,
        );
      case paymentVerification:
        return _page<void>(
          PaymentVerificationScreen(
            order: _resolvePaymentOrderArg(settings.arguments),
          ),
          settings,
        );
      case paymentSuccess:
        return _page<void>(
          PaymentSuccessScreen(
            order: _resolvePaymentOrderArg(settings.arguments),
          ),
          settings,
        );
      case paymentHistory:
        return _page<void>(const PaymentHistoryScreen(), settings);
      case paymentDetail:
        final rec = settings.arguments;
        if (rec is! PaymentRecord) {
          return _page<void>(const PaymentHistoryScreen(), settings);
        }
        return _page<void>(PaymentDetailScreen(record: rec), settings);

      // ── Modul 5: Pusat Bantuan & Kontak Darurat (FR-19) ──
      case helpCenter:
        return _page<void>(const HelpCenterScreen(), settings);
      case emergencyContacts:
        return _page<void>(const EmergencyContactListScreen(), settings);
      case emergencyContactForm:
        final args = settings.arguments;
        return _page<bool>(
          EmergencyContactFormScreen(
            initialContact: args is EmergencyContact ? args : null,
          ),
          settings,
        );
      case reviews:
        return _page<void>(const ReviewListScreen(), settings);
      case reviewForm:
        final args = settings.arguments;
        return _page<bool>(
          ReviewFormScreen(
            args: args is ReviewFormArgs ? args : null,
          ),
          settings,
        );
      case reviewThankYou:
        final args = settings.arguments;
        return _page<void>(
          ReviewThankYouScreen(
            driverName: args is String && args.trim().isNotEmpty ? args : 'Budi',
          ),
          settings,
        );
      case complaints:
        return _page<void>(const ComplaintListScreen(), settings);
      case complaintForm:
        final args = settings.arguments;
        return _page<void>(
          ComplaintFormScreen(
            args: args is ComplaintFormArgs ? args : null,
          ),
          settings,
        );
      case complaintSuccess:
        final args = settings.arguments;
        return _page<void>(
          ComplaintSuccessScreen(
            complaintNumber:
                args is String && args.trim().isNotEmpty ? args : '#KP-00521',
          ),
          settings,
        );
      case complaintDetail:
        final args = settings.arguments;
        if (args is ComplaintItem) {
          return _page<void>(
            ComplaintDetailScreen(initialComplaint: args),
            settings,
          );
        }
        if (args is String && args.trim().isNotEmpty) {
          return _page<void>(
            ComplaintDetailScreen(complaintCodeOrId: args.trim()),
            settings,
          );
        }
        return _page<void>(const ComplaintListScreen(), settings);
      case shareTrip:
        final args = settings.arguments;
        return _page<void>(
          ShareTripScreen(
            initialTrip: args is M5OrderInfo ? args : null,
          ),
          settings,
        );

      case fareEstimate:
        final args = settings.arguments;
        return _page<void>(
          FareEstimateScreen(
            initialNotice: args is FareEstimateNotice ? args : null,
          ),
          settings,
        );

      case detail:
        final args = settings.arguments;
        if (args is Item) {
          return _page<void>(DetailScreen(item: args), settings);
        }
        return null;
      case catatanForm:
        return _page<String>(const CatatanFormScreen(), settings);
      case alamat:
        return _page<void>(const FavoriteAddressListScreen(), settings);
      case alamatTambah:
        return _page<void>(const AddressFormScreen(), settings);
      case alamatPeta:
        return _page<Object?>(const MapPickerScreen(), settings);
      case alamatMenyimpan:
        return _page<void>(const SavingAddressScreen(), settings);
      case alamatBerhasil:
        return _page<void>(const AddressSavedScreen(), settings);
      case alamatMenghapus:
        return _page<Object?>(const DeletingAddressScreen(), settings);
    }
    return null;
  }

  static Route<dynamic> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      builder: (_) => NotFoundScreen(routeName: settings.name),
      settings: settings,
    );
  }

  static PaymentOrder _resolvePaymentOrderArg(Object? raw) {
    if (raw == null || raw is Map || raw is String) {
      return PaymentOrder.fromNotificationPayload(
        raw,
        knownOrders: OrderRepository().orders,
      );
    }
    return PaymentOrder.fromArgument(raw);
  }

  static (Order, DriverProfile) _resolveDriverFoundArgs(Object? raw) {
    String? driverId;
    String? driverName;
    String? orderId;
    String? service;
    String? pickup;
    String? destination;

    if (raw is Map) {
      driverId = (raw['driverId'] ?? raw['driver_id'])?.toString().trim();
      driverName = (raw['driverName'] ?? raw['driver_name'])?.toString().trim();
      orderId =
          (raw['orderId'] ?? raw['order_id'] ?? raw['itemId'])?.toString().trim();
      service = raw['service']?.toString().trim();
      pickup = raw['pickup']?.toString().trim();
      destination = raw['destination']?.toString().trim();
    } else if (raw is String && raw.trim().isNotEmpty) {
      orderId = raw.trim();
      driverId = raw.trim();
    }

    final driver = DriverProvider.findById(driverId) ??
        DriverProvider.findByName(driverName) ??
        DriverProvider.findById(orderId) ??
        DriverProvider.defaultDriver;

    Order? matchedOrder;
    final existingOrders = OrderRepository().orders;
    if (orderId != null && orderId.isNotEmpty) {
      for (final o in existingOrders) {
        if ('${o.id}' == orderId || o.orderNumber == orderId) {
          matchedOrder = o.progress == OrderProgress.waiting
              ? o.copyWith(progress: OrderProgress.driverFound)
              : o;
          break;
        }
      }
    }
    matchedOrder ??= existingOrders.isNotEmpty
        ? (existingOrders.first.progress == OrderProgress.waiting
            ? existingOrders.first.copyWith(progress: OrderProgress.driverFound)
            : existingOrders.first)
        : Order(
            orderNumber: (orderId != null && orderId.isNotEmpty)
                ? orderId
                : '#KM-02418',
            service: (service != null && service.isNotEmpty)
                ? service
                : 'Antar Orang',
            pickup: (pickup != null && pickup.isNotEmpty)
                ? pickup
                : 'Gerbang Utama UNAND',
            destination: (destination != null && destination.isNotEmpty)
                ? destination
                : 'Gedung Fakultas Teknologi Informasi',
            createdAt: DateTime.now(),
            progress: OrderProgress.driverFound,
          );

    return (matchedOrder, driver);
  }

  static MaterialPageRoute<T> _page<T>(Widget child, RouteSettings s) {
    return MaterialPageRoute<T>(builder: (_) => child, settings: s);
  }
}
