import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_theme.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:komah_project/features/campus_spots/screens/campus_spot_screen.dart';
import 'package:komah_project/features/favorite_address/providers/favorite_address_provider.dart';
import 'package:komah_project/features/favorite_address/screens/address_form_screen.dart';
import 'package:komah_project/features/favorite_address/screens/address_saved_screen.dart';
import 'package:komah_project/features/favorite_address/screens/deleting_address_screen.dart';
import 'package:komah_project/features/favorite_address/screens/favorite_address_list_screen.dart';
import 'package:komah_project/features/favorite_address/screens/map_picker_screen.dart';
import 'package:komah_project/features/favorite_address/screens/saving_address_screen.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/order_tracking/screens/notification_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_completed_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_history_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_tracking_screen.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => FavoriteAddressProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => CampusSpotProvider()),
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
      theme: AppTheme.lightTheme,
      initialRoute: FavoriteAddressListScreen.routeName,
      onGenerateRoute: _onGenerateRoute,
    );
  }

  static Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AddressFormScreen.routeName:
        return MaterialPageRoute<void>(
          builder: (_) => const AddressFormScreen(),
          settings: settings,
        );
      case SavingAddressScreen.routeName:
        return MaterialPageRoute<void>(
          builder: (_) => const SavingAddressScreen(),
          settings: settings,
        );
      case AddressSavedScreen.routeName:
        return MaterialPageRoute<void>(
          builder: (_) => const AddressSavedScreen(),
          settings: settings,
        );
      case DeletingAddressScreen.routeName:
        return MaterialPageRoute<void>(
          builder: (_) => const DeletingAddressScreen(),
          settings: settings,
        );
      case MapPickerScreen.routeName:
        return MaterialPageRoute<Object?>(
          builder: (_) => const MapPickerScreen(),
          settings: settings,
        );
      case NotificationScreen.routeName:
        return MaterialPageRoute<void>(
          builder: (_) => const NotificationScreen(),
          settings: settings,
        );
      case OrderTrackingScreen.routeName:
        return MaterialPageRoute<void>(
          builder: (_) => const OrderTrackingScreen(),
          settings: settings,
        );
      case OrderHistoryScreen.routeName:
        return MaterialPageRoute<void>(
          builder: (_) => const OrderHistoryScreen(),
          settings: settings,
        );
      case OrderCompletedScreen.routeName:
        return MaterialPageRoute<void>(
          builder: (_) => const OrderCompletedScreen(),
          settings: settings,
        );
      case CampusSpotScreen.routeName:
        return MaterialPageRoute<LocationSelectionResult?>(
          builder: (_) => const CampusSpotScreen(),
          settings: settings,
        );
      case FavoriteAddressListScreen.routeName:
      default:
        return MaterialPageRoute<void>(
          builder: (_) => const FavoriteAddressListScreen(),
          settings: settings,
        );
    }
  }
}
