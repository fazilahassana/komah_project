import 'package:flutter/material.dart';
import '../screens/splash_page.dart';
import '../screens/onboarding_page.dart';
import '../screens/login_page.dart';
import '../screens/register_page.dart';
import '../screens/home_page.dart';
import '../models/order.dart';
import '../screens/select_service_page.dart';
import '../screens/order_form_page.dart';
import '../screens/order_confirmation_page.dart';
import '../screens/processing_page.dart';
import '../screens/order_success_page.dart';
import '../screens/order_detail_page.dart';
import '../screens/order_edit_page.dart';
import '../screens/orders_page.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';

    // ── Modul 1: Pemesanan ──
  static const String selectService = '/select-service';
  static const String orderForm = '/order-form';
  static const String orderConfirmation = '/order-confirmation';
  static const String processing = '/processing';
  static const String orderSuccess = '/order-success';
  static const String orderDetail = '/order-detail';
  static const String orderEdit = '/order-edit';
  static const String orders = '/orders';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashPage(),
        onboarding: (_) => const OnboardingPage(),
        login: (_) => const LoginPage(),
        register: (_) => const RegisterPage(),
        home: (_) => const HomePage(),
      };

        // [NAVIGATION] Route yang membawa data lewat arguments.
  // Dipanggil Flutter hanya jika nama route tidak ada di tabel `routes`.
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case selectService:
        return _page(const SelectServicePage(), settings);

      case orderForm:
        // Menerima: String (layanan, form baru) atau Order (dari tombol Ubah).
        final args = settings.arguments;
        final initialOrder = args is Order ? args : null;
        final service = args is String
            ? args
            : (initialOrder?.service ?? 'Antar Orang');
        return _page(
          OrderFormPage(service: service, initialOrder: initialOrder),
          settings,
        );

      case orderConfirmation:
        final order = settings.arguments as Order;
        return _page(OrderConfirmationPage(order: order), settings);

      case processing:
        final order = settings.arguments as Order;
        return _page(ProcessingPage(order: order), settings);

      case orderSuccess:
        // Menerima: Order (dari Processing) atau
        // Map {'order': Order, 'fromHome': true} (dari Beranda).
        final args = settings.arguments;
        if (args is Map) {
          return _page(
            OrderSuccessPage(order: args['order'] as Order, fromHome: true),
            settings,
          );
        }
        return _page(OrderSuccessPage(order: args as Order), settings);
   
      case orderDetail:
        final order = settings.arguments as Order;
        return _page(OrderDetailPage(order: order), settings);

       case orderEdit:
        final order = settings.arguments as Order;
        return _page<Order>(OrderEditPage(order: order), settings);

      case orders:
        return _page(const OrdersPage(), settings);
    }
    return null;
  }

    static MaterialPageRoute<T> _page<T>(Widget child, RouteSettings s) {
    return MaterialPageRoute<T>(builder: (_) => child, settings: s);
  }
}