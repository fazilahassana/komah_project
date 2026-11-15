import 'package:flutter/material.dart';
import '../models/order.dart';
import '../screens/splash_page.dart';
import '../screens/onboarding_page.dart';
import '../screens/login_page.dart';
import '../screens/register_page.dart';
import '../screens/home_page.dart';
import '../screens/select_service_page.dart';
import '../screens/order_form_page.dart';
import '../screens/order_confirmation_page.dart';
import '../screens/processing_page.dart';
import '../screens/order_success_page.dart';
import '../screens/orders_page.dart';
import '../screens/order_detail_page.dart';
import '../screens/order_cancel_page.dart';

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
  static const String orderEdit = '/order-edit';
  static const String orderConfirmation = '/order-confirmation';
  static const String processing = '/processing';
  static const String orderSuccess = '/order-success';
  static const String orders = '/orders';
  static const String orderDetail = '/order-detail';
  static const String orderCancel = '/order-cancel';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashPage(),
        onboarding: (_) => const OnboardingPage(),
        login: (_) => const LoginPage(),
        register: (_) => const RegisterPage(),
        home: (_) => const HomePage(),
      };

  // [NAVIGATION] Route yang membawa data lewat arguments.
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case selectService:
        return _page<void>(const SelectServicePage(), settings);

      case orderForm:
        // String = layanan (form baru). Order = form terisi (Ubah / Pesan Lagi).
        final args = settings.arguments;
        return _page<void>(
          OrderFormPage(
            service: args is String ? args : 'Antar Orang',
            initialOrder: args is Order ? args : null,
          ),
          settings,
        );

      case orderEdit:
        // Mode ubah (FR-02): mengembalikan Order hasil edit.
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
            OrderConfirmationPage(order: settings.arguments as Order), settings);

      case processing:
        return _page<void>(
            ProcessingPage(order: settings.arguments as Order), settings);

      case orderSuccess:
        return _page<void>(
            OrderSuccessPage(order: settings.arguments as Order), settings);

      case orders:
        return _page<void>(const OrdersPage(), settings);

      case orderDetail:
        return _page<void>(
            OrderDetailPage(order: settings.arguments as Order), settings);

      case orderCancel:
        return _page<Order>(
            OrderCancelPage(order: settings.arguments as Order), settings);
    }
    return null;
  }

  static MaterialPageRoute<T> _page<T>(Widget child, RouteSettings s) {
    return MaterialPageRoute<T>(builder: (_) => child, settings: s);
  }
}