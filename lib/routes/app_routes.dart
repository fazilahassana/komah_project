import 'package:flutter/material.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/models/fare_estimate.dart';
import 'package:komah_project/features/campus_spots/screens/campus_spot_screen.dart';
import 'package:komah_project/features/campus_spots/screens/fare_estimate_screen.dart';
import 'package:komah_project/features/driver_selection/screens/driver_selection_screen.dart';
import 'package:komah_project/features/favorite_address/screens/address_form_screen.dart';
import 'package:komah_project/features/favorite_address/screens/address_saved_screen.dart';
import 'package:komah_project/features/favorite_address/screens/deleting_address_screen.dart';
import 'package:komah_project/features/favorite_address/screens/favorite_address_list_screen.dart';
import 'package:komah_project/features/favorite_address/screens/map_picker_screen.dart';
import 'package:komah_project/features/favorite_address/screens/saving_address_screen.dart';
import 'package:komah_project/features/order_tracking/screens/notification_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_completed_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_history_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_tracking_screen.dart';
import 'package:komah_project/features/payment/screens/payment_cash_screen.dart';
import 'package:komah_project/features/payment/screens/payment_method_screen.dart';
import 'package:komah_project/features/payment/screens/payment_qris_screen.dart';
import 'package:komah_project/features/payment/screens/payment_success_screen.dart';
import 'package:komah_project/features/payment/screens/payment_verification_screen.dart';
import 'package:komah_project/features/payment/screens/preview_proof_screen.dart';
import 'package:komah_project/features/payment/screens/upload_proof_screen.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import '../models/item.dart';
import '../models/order.dart';
import '../screens/catatan_form_screen.dart';
import '../screens/detail_screen.dart';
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

  static const String favoriteAddresses = FavoriteAddressListScreen.routeName;
  static const String addressForm = AddressFormScreen.routeName;
  static const String savingAddress = SavingAddressScreen.routeName;
  static const String addressSaved = AddressSavedScreen.routeName;
  static const String deletingAddress = DeletingAddressScreen.routeName;
  static const String mapPicker = MapPickerScreen.routeName;
  static const String notifications = NotificationScreen.routeName;
  static const String orderTracking = OrderTrackingScreen.routeName;
  static const String orderHistory = OrderHistoryScreen.routeName;
  static const String orderCompleted = OrderCompletedScreen.routeName;
  static const String campusSpots = CampusSpotScreen.routeName;
  static const String fareEstimate = FareEstimateScreen.routeName;

  // ── Pembayaran ──
  static const String paymentMethod = '/payment-method';
  static const String paymentQris = '/payment-qris';
  static const String paymentCash = '/payment-cash';
  static const String uploadProof = '/payment-upload-proof';
  static const String previewProof = '/payment-preview-proof';
  static const String paymentVerification = '/payment-verification';
  static const String paymentSuccess = '/payment-success';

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
            order: PaymentOrder.fromArgument(settings.arguments),
          ),
          settings,
        );
      case paymentQris:
        return _page<void>(
          PaymentQrisScreen(
            order: PaymentOrder.fromArgument(settings.arguments),
          ),
          settings,
        );
      case paymentCash:
        return _page<void>(
          PaymentCashScreen(
            order: PaymentOrder.fromArgument(settings.arguments),
          ),
          settings,
        );
      case uploadProof:
        return _page<void>(
          UploadProofScreen(
            order: PaymentOrder.fromArgument(settings.arguments),
          ),
          settings,
        );
      case previewProof:
        return _page<void>(
          PreviewProofScreen(
            order: PaymentOrder.fromArgument(settings.arguments),
          ),
          settings,
        );
      case paymentVerification:
        return _page<void>(
          PaymentVerificationScreen(
            order: PaymentOrder.fromArgument(settings.arguments),
          ),
          settings,
        );
      case paymentSuccess:
        return _page<void>(
          PaymentSuccessScreen(
            order: PaymentOrder.fromArgument(settings.arguments),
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

  static MaterialPageRoute<T> _page<T>(Widget child, RouteSettings s) {
    return MaterialPageRoute<T>(builder: (_) => child, settings: s);
  }
}
