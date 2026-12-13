import 'dart:typed_data';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:komah_project/core/theme/app_theme.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/models/fare_estimate.dart';
import 'package:komah_project/features/campus_spots/models/spot_role.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:komah_project/features/driver_selection/models/driver_profile.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/driver_selection/screens/driver_success_screen.dart';
import 'package:komah_project/features/favorite_address/models/favorite_address.dart';
import 'package:komah_project/features/favorite_address/providers/favorite_address_provider.dart';
import 'package:komah_project/features/favorite_address/screens/favorite_address_list_screen.dart';
import 'package:komah_project/features/order_tracking/models/app_notification.dart';
import 'package:komah_project/features/order_tracking/models/order.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/order_tracking/screens/driver_chat_screen.dart';
import 'package:komah_project/features/order_tracking/screens/notification_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_history_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_tracking_screen.dart';
import 'package:komah_project/models/order.dart' as app_order;
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/payment/screens/payment_history_screen.dart';
import 'package:komah_project/features/payment/screens/payment_method_screen.dart';
import 'package:komah_project/features/payment/screens/payment_qris_screen.dart';
import 'package:komah_project/features/payment/utils/qris_generator.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:komah_project/screens/home_page.dart';
import 'package:komah_project/screens/order_form_page.dart';
import 'package:komah_project/utils/location_helper.dart';
import 'package:provider/provider.dart';

Widget _buildTestApp({
  Widget? home,
  List<FavoriteAddress>? initialAddresses,
  List<AppNotification>? initialNotifications,
  List<Order>? initialOrders,
  PaymentProvider? paymentProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => FavoriteAddressProvider(
          initialAddresses: initialAddresses,
          enableApi: false,
        ),
      ),
      ChangeNotifierProvider(
        create: (_) => NotificationProvider(
          initialItems: initialNotifications,
        ),
      ),
      ChangeNotifierProvider(
        create: (_) => OrderProvider(
          initialOrders: initialOrders,
          enableApi: false,
        ),
      ),
      ChangeNotifierProvider(
        create: (_) => paymentProvider ?? PaymentProvider(enableApi: false),
      ),
      ChangeNotifierProvider(
        create: (_) => CampusSpotProvider(enableApi: false),
      ),
      ChangeNotifierProvider(
        create: (_) => DriverProvider(),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: home ?? const FavoriteAddressListScreen(),
      routes: {
        for (final entry in AppRoutes.routes.entries)
          if (entry.key != AppRoutes.splash) entry.key: entry.value,
      },
      onGenerateRoute: AppRoutes.onGenerateRoute,
      onUnknownRoute: AppRoutes.onUnknownRoute,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('25a - Initial list shows dummy items, InfoBox, and 4-tab nav',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Alamat Favorit'), findsOneWidget);
    expect(find.text('KOMah'), findsOneWidget);
    expect(find.text('Kos'), findsOneWidget);
    expect(find.text('Kos FTI UNAND'), findsOneWidget);
    expect(find.text('Kampus'), findsOneWidget);
    expect(find.text('Gedung E UNAND'), findsOneWidget);
    expect(find.text('Kantin'), findsOneWidget);
    expect(find.text('Kantin Pusat UNAND'), findsOneWidget);
    expect(
      find.text(
        'Alamat favorit akan tersimpan di akun kamu dan bisa digunakan saat membuat pesanan.',
      ),
      findsOneWidget,
    );
    expect(find.text('+ Tambah Alamat'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Pesanan'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });

  testWidgets('25b/25c/25d - Add address validation, loading, saved summary, and back to list',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Tambah Alamat'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Alamat'), findsOneWidget);
    expect(find.text('1 dari 2'), findsOneWidget);
    expect(find.text('Lainnya'), findsOneWidget);

    await tester.tap(find.text('Simpan Alamat'));
    await tester.pumpAndSettle();

    expect(find.text('Alamat lengkap wajib diisi'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Masukkan alamat lengkap'),
      'Rumah, Limau Manis',
    );
    await tester.pumpAndSettle();
    expect(find.text('Alamat lengkap wajib diisi'), findsNothing);

    await tester.tap(find.text('Simpan Alamat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Menyimpan Alamat'), findsOneWidget);
    expect(find.text('Menyimpan alamat...'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Alamat Tersimpan'), findsOneWidget);
    expect(find.text('2 dari 2'), findsOneWidget);
    expect(find.text('Alamat Berhasil\nDisimpan!'), findsOneWidget);
    expect(find.text('Rumah, Limau Manis'), findsOneWidget);
    expect(find.text('Tidak ada detail tambahan'), findsOneWidget);

    await tester.tap(find.text('Kembali ke Alamat Favorit'));
    await tester.pumpAndSettle();

    expect(find.text('Alamat Favorit'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Rumah, Limau Manis'), 100);
    expect(find.text('Rumah, Limau Manis'), findsOneWidget);
  });

  testWidgets('25a/25e/25b/25c/25d - Edit address flow', (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();

    expect(find.text('Kos - Kos FTI UNAND'), findsOneWidget);
    await tester.tap(find.text('Ubah Alamat'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah Alamat'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kos FTI UNAND'),
      'Kos Baru Limau Manis',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan Alamat'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Alamat Tersimpan'), findsOneWidget);
    expect(find.text('Kos Baru Limau Manis'), findsOneWidget);

    await tester.tap(find.text('Kembali ke Alamat Favorit'));
    await tester.pumpAndSettle();
    expect(find.text('Kos Baru Limau Manis'), findsOneWidget);
  });

  testWidgets('25e/25f/25h/25i - Delete free address, undo, and 5s auto-hide',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus Alamat'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus alamat ini?'), findsOneWidget);
    expect(
      find.text(
        "Alamat 'Kos FTI UNAND' akan dihapus dari alamat favoritmu. Tindakan ini tidak dapat dibatalkan.",
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Hapus'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Menghapus Alamat'), findsOneWidget);
    expect(find.text('Menghapus alamat...'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Alamat berhasil dihapus'), findsOneWidget);
    expect(find.text('Urungkan'), findsOneWidget);
    expect(find.text('Kos FTI UNAND'), findsNothing);

    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();

    expect(find.text('Kos FTI UNAND'), findsOneWidget);
    expect(find.text('Alamat berhasil dihapus'), findsNothing);

    await tester.tap(find.byIcon(Icons.more_vert_rounded).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus Alamat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Alamat berhasil dihapus'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Alamat berhasil dihapus'), findsNothing);
  });

  testWidgets('25e/25f/25g - In-use address (Kampus) shows Alamat Sedang Digunakan dialog',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert_rounded).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus Alamat'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus alamat ini?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Alamat Sedang Digunakan'), findsOneWidget);
    expect(
      find.text(
        'Alamat ini sedang dipakai pada pesanan yang berjalan, jadi belum bisa dihapus.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();

    expect(find.text('Alamat Sedang Digunakan'), findsNothing);
    expect(find.text('Gedung E UNAND'), findsOneWidget);
  });

  testWidgets('25j - Empty state shows empty copy and + Tambah Alamat without bottom nav',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp(initialAddresses: const []));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada alamat favorit'), findsOneWidget);
    expect(find.text('Simpan lokasi pilihanmu agar mudah dijangkau.'), findsOneWidget);
    expect(find.text('+ Tambah Alamat'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
  });

  testWidgets('25b - Tapping pin opens FlutterMap picker and returns selected address',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Tambah Alamat'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.location_on_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Lokasi dipilih'), findsOneWidget);
    expect(find.text('Cari nama tempat'), findsOneWidget);
    expect(find.text('Pilih Lokasi Ini'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    await tester.tap(find.text('Pilih Lokasi Ini'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Alamat'), findsOneWidget);
    expect(find.text('-0.914200, 100.459000'), findsOneWidget);
  });

  testWidgets('15/16/18 - Notifications navigate to OrderTracking and OrderCompleted',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Driver menuju lokasi jemput'), findsOneWidget);
    expect(find.text('Perjalanan dimulai'), findsOneWidget);
    expect(find.text('Driver sudah tiba'), findsOneWidget);
    expect(find.text('Pesanan selesai'), findsOneWidget);

    await tester.tap(find.text('Driver menuju lokasi jemput'));
    await tester.pumpAndSettle();

    expect(find.text('Pelacakan Pesanan'), findsOneWidget);
    expect(find.text('Driver menuju lokasi'), findsOneWidget);
    expect(find.text('Tiba dalam 3–5 menit'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Honda Beat • BA 2418 XX'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.copy_rounded));
    await tester.pumpAndSettle();
    expect(find.text('ID pesanan disalin'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hubungi / Chat'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverChatScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Pesanan selesai'), 100);
    await tester.tap(find.text('Pesanan selesai'));
    await tester.pumpAndSettle();

    expect(find.text('Pesanan Selesai'), findsOneWidget);
    expect(find.text('Pesanan Selesai!'), findsOneWidget);
    expect(find.text('12 menit'), findsOneWidget);
    expect(find.text('2,4 km'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Rp8.000'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Bayar Sekarang'), 100);
    await tester.tap(find.text('Bayar Sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Metode Pembayaran'), findsOneWidget);
    expect(find.text('Pilih metode pembayaran'), findsOneWidget);
    expect(find.text('QRIS'), findsOneWidget);
    expect(find.text('Rp8.000'), findsOneWidget);
  });

  testWidgets('15 Empty - Empty notifications state renders expected copy',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp(initialNotifications: const []));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Belum ada notifikasi'), findsOneWidget);
    expect(find.text('Kabar terbaru pesanan kamu akan muncul di sini.'), findsOneWidget);
  });

  testWidgets('17 - OrderHistory filters, Detail navigation, Pesan Lagi, and Empty state',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp(home: const OrderHistoryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Pesanan'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Dalam Proses'), findsWidgets);
    expect(find.text('Selesai'), findsWidgets);
    expect(find.text('#KM-02418'), findsOneWidget);
    expect(find.text('#KM-02417'), findsOneWidget);

    await tester.tap(find.text('Dalam Proses').first);
    await tester.pumpAndSettle();
    expect(find.text('#KM-02418'), findsOneWidget);
    expect(find.text('#KM-02417'), findsNothing);

    await tester.tap(find.text('Selesai').first);
    await tester.pumpAndSettle();
    expect(find.text('#KM-02418'), findsNothing);
    expect(find.text('#KM-02417'), findsOneWidget);

    await tester.tap(find.text('Pesan Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Fitur pesan lagi akan tersedia'), findsOneWidget);

    await tester.tap(find.text('Detail'));
    await tester.pumpAndSettle();
    expect(find.text('Pesanan Selesai!'), findsOneWidget);
    expect(find.text('#KM-02417'), findsOneWidget);
  });

  testWidgets('17 Empty - Empty order history renders expected copy and filter tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _buildTestApp(
        home: const OrderHistoryScreen(),
        initialOrders: const [],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Pesanan'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Belum ada pesanan'), findsOneWidget);
    expect(
      find.text('Perjalanan kamu akan tersimpan di sini. Yuk, mulai perjalanan pertamamu!'),
      findsOneWidget,
    );
  });

  testWidgets('09b-1..09b-4 - Campus spots search, category filter, not found, and toggle',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.explore_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Titik Populer Kampus'), findsOneWidget);
    expect(find.text('Pilih lokasi jemput atau tujuan dengan cepat'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Fakultas'), findsWidgets);
    expect(find.text('Fakultas Teknologi Informasi'), findsOneWidget);
    expect(find.text('0,6 km'), findsWidgets);

    await tester.tap(find.text('Pilih Lokasi Ini'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Sebagai'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari fakultas, kantin, gerbang...'),
      'Perpustakaan',
    );
    await tester.pumpAndSettle();
    expect(find.text('Perpustakaan Pusat'), findsOneWidget);
    expect(find.text('0,9 km'), findsOneWidget);
    expect(find.text('Fakultas Teknologi Informasi'), findsNothing);
    expect(
      find.text('Titik populer memudahkan driver menemukanmu di area kampus.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari fakultas, kantin, gerbang...'),
      'Stadion',
    );
    await tester.pumpAndSettle();
    expect(find.text('Lokasi tidak ditemukan'), findsOneWidget);
    expect(find.text('Coba kata kunci atau kategori lain.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Fakultas Teknologi Informasi'), findsOneWidget);

    await tester.tap(find.text('Fakultas Teknologi Informasi'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.tap(find.text('Kantin').first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(find.text('Kantin Pusat'), findsOneWidget);
    expect(find.text('Fakultas Teknologi Informasi'), findsNothing);
  });

  testWidgets('09c - Role picker sheet assigns pickup and destination back to caller',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.explore_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fakultas Teknologi Informasi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pilih Lokasi Ini'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Sebagai'), findsOneWidget);
    expect(find.text('Fakultas Teknologi Informasi'), findsWidgets);
    expect(find.text('Jadikan Lokasi Jemput'), findsOneWidget);
    expect(find.text('Jadikan Tujuan'), findsOneWidget);

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Sebagai'), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.tap(find.text('Pilih Lokasi Ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadikan Lokasi Jemput'));
    await tester.pumpAndSettle();

    expect(
      find.text('Lokasi jemput diatur ke Fakultas Teknologi Informasi'),
      findsOneWidget,
    );
    expect(
      find.text('Titik kampus terpilih — Jemput: Fakultas Teknologi Informasi'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.explore_outlined));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari fakultas, kantin, gerbang...'),
      'Perpustakaan',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perpustakaan Pusat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih Lokasi Ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadikan Tujuan'));
    await tester.pumpAndSettle();

    expect(find.text('Tujuan diatur ke Perpustakaan Pusat'), findsOneWidget);
    expect(
      find.text(
        'Titik kampus terpilih — Jemput: Fakultas Teknologi Informasi | Tujuan: Perpustakaan Pusat',
      ),
      findsOneWidget,
    );
  });

  test('LocationHelper.isDefaultEmulatorLocation detects Mountain View US stub', () {
    expect(LocationHelper.isDefaultEmulatorLocation(37.4219983, -122.084), isTrue);
    expect(LocationHelper.isDefaultEmulatorLocation(37.422, -122.0841), isTrue);
    expect(LocationHelper.isDefaultEmulatorLocation(-0.9142, 100.4590), isFalse);
  });

  test('Feature model fromJson factories parse MySQL API payloads cleanly', () {
    final addr = FavoriteAddress.fromJson({
      'id': 'y-1',
      'label': 'Kos',
      'fullAddress': 'Kos FTI UNAND',
      'detail': 'Dekat gerbang',
      'latitude': -0.9135,
      'longitude': 100.4615,
      'isInUse': false,
    });
    expect(addr.id, 'y-1');
    expect(addr.latitude, -0.9135);
    expect(addr.isInUse, isFalse);

    final order = Order.fromJson({
      'id': '#KM-02418',
      'type': 'Antar orang',
      'date': '2025-05-24T09:00:00.000',
      'pickup': 'Kos Yaya',
      'destination': 'Perpustakaan Pusat UNAND',
      'status': 'inProgress',
      'driver': {
        'name': 'Budi',
        'rating': 4.8,
        'affiliation': 'Mahasiswa UNAND',
        'vehicle': 'Honda Beat',
        'plate': 'BA 2418 XX',
      },
      'durationMinutes': 12,
      'distanceKm': 2.4,
      'totalCost': 8000,
    });
    expect(order.status, OrderStatus.inProgress);
    expect(order.driver?.name, 'Budi');
    expect(order.formattedTotalCost, 'Rp8.000');

    final notif = AppNotification.fromJson({
      'id': 'notif-1',
      'title': 'Driver menuju lokasi jemput',
      'body': 'Sedang menuju',
      'timeLabel': 'Baru saja',
      'type': 'driverHeadingToPickup',
      'orderId': '#KM-02418',
      'isRead': 0,
    });
    expect(notif.type, NotificationType.driverHeadingToPickup);
    expect(notif.isRead, isFalse);

    final spot = CampusSpot.fromJson({
      'id': 'spot-perpus',
      'name': 'Perpustakaan Pusat',
      'subtitle': 'Gedung Perpustakaan – UNAND',
      'category': 'perpustakaan',
      'distanceKm': 0.9,
      'latitude': -0.9142,
      'longitude': 100.4590,
      'source': 'gps',
    });
    expect(spot.category, SpotCategory.perpustakaan);
    expect(spot.formattedDistance, '0,9 km');
    expect(spot.latitude, -0.9142);
    expect(spot.longitude, 100.4590);
    expect(spot.source, 'gps');
  });

  test('FR-05 - CampusSpotProvider confirmCustomLocation sets GPS pickup and Map Pin destination', () {
    final provider = CampusSpotProvider(enableApi: false);

    final pickupRes = provider.confirmCustomLocation(
      name: 'Jl. Limau Manis, Padang',
      role: SpotRole.pickup,
      source: 'gps',
      latitude: -0.9145,
      longitude: 100.4588,
    );
    expect(pickupRes.role, SpotRole.pickup);
    expect(provider.pickupSpot?.name, 'Jl. Limau Manis, Padang');
    expect(provider.pickupSpot?.source, 'gps');
    expect(provider.pickupSpot?.latitude, -0.9145);

    final destRes = provider.confirmCustomLocation(
      name: 'Gedung Rektorat UNAND',
      role: SpotRole.destination,
      source: 'map_pin',
      latitude: -0.9130,
      longitude: 100.4605,
    );
    expect(destRes.role, SpotRole.destination);
    expect(provider.destinationSpot?.name, 'Gedung Rektorat UNAND');
    expect(provider.destinationSpot?.source, 'map_pin');
    expect(provider.destinationSpot?.longitude, 100.4605);
  });

  testWidgets('FR-05 - CampusSpotScreen shows GPS & Pin di Maps and displays selected route banner',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.explore_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Gunakan GPS'), findsOneWidget);
    expect(find.text('Pin di Maps'), findsOneWidget);

    await tester.tap(find.text('Pin di Maps'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Cari nama tempat'), findsOneWidget);
    expect(find.text('Lokasi dipilih'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Fakultas Teknik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih Lokasi Ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadikan Lokasi Jemput'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.explore_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Jemput: '), findsOneWidget);
    expect(find.text('Fakultas Teknik'), findsWidgets);
  });

  testWidgets('OrderFormPage fills Lokasi Jemput and Tujuan from CampusSpotScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _buildTestApp(home: const OrderFormPage(service: 'Antar Orang')),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Pilih dari Titik Populer, GPS, atau Peta'),
      findsOneWidget,
    );
    expect(find.text('Detail pesanan'), findsOneWidget);

    await tester.ensureVisible(
      find.text('Pilih dari Titik Populer, GPS, atau Peta'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari Titik Populer, GPS, atau Peta'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fakultas Teknologi Informasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih Lokasi Ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadikan Lokasi Jemput'));
    await tester.pumpAndSettle();

    expect(find.text('Fakultas Teknologi Informasi'), findsWidgets);
    expect(
      find.text('Lokasi jemput diisi: Fakultas Teknologi Informasi'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Pilih dari Titik Populer, GPS, atau Peta'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari Titik Populer, GPS, atau Peta'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari fakultas, kantin, gerbang...'),
      'Perpustakaan',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perpustakaan Pusat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih Lokasi Ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadikan Tujuan'));
    await tester.pumpAndSettle();

    expect(find.text('Perpustakaan Pusat'), findsWidgets);
    expect(find.text('Tujuan diisi: Perpustakaan Pusat'), findsOneWidget);
  });

  test('FCM - NotificationProvider.addIncomingNotification prepends and deduplicates', () {
    final provider = NotificationProvider(
      initialItems: const <AppNotification>[],
      enableApi: false,
    );
    provider.addIncomingNotification(
      id: 'msg-1',
      title: 'Driver sudah tiba',
      body: 'Driver Budi menunggu di FTI UNAND.',
      typeRaw: 'driverArrived',
      orderId: '#KM-02418',
    );
    provider.addIncomingNotification(
      id: 'msg-1',
      title: 'Duplikat',
      body: 'Harus diabaikan',
    );
    provider.addIncomingNotification(
      id: 'msg-2',
      title: 'Pesanan selesai',
      body: 'Perjalanan selesai.',
      typeRaw: 'orderCompleted',
      orderId: '#KM-02417',
    );

    expect(provider.items.length, 2);
    expect(provider.items.first.id, 'msg-2');
    expect(provider.items.first.type, NotificationType.orderCompleted);
    expect(provider.items[1].id, 'msg-1');
    expect(provider.items[1].type, NotificationType.driverArrived);
    expect(provider.hasUnread, isTrue);
    provider.markAllAsRead();
    expect(provider.hasUnread, isFalse);
  });

  testWidgets('FCM - NotificationScreen renders incoming notification and FcmStatusCard FID',
      (WidgetTester tester) async {
    final fidNotifier = ValueNotifier<String?>('sample-fid-abc-123');
    final authNotifier = ValueNotifier<AuthorizationStatus?>(
      AuthorizationStatus.authorized,
    );

    await tester.pumpWidget(
      _buildTestApp(
        initialNotifications: const [
          AppNotification(
            id: 'fcm-1',
            title: 'Driver menuju lokasi jemput',
            body: 'Driver Budi menuju titik jemput.',
            timeLabel: 'Baru saja',
            type: NotificationType.driverHeadingToPickup,
            orderId: '#KM-02418',
          ),
        ],
        home: NotificationScreen(
          installationIdListenable: fidNotifier,
          authorizationStatusListenable: authNotifier,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Driver menuju lokasi jemput'), findsOneWidget);
    expect(find.text('Status Perangkat FCM'), findsOneWidget);
    expect(find.text('Izin notifikasi: diizinkan'), findsOneWidget);
    expect(find.text('Aktif'), findsOneWidget);
    expect(find.text('sample-fid-abc-123'), findsOneWidget);
    expect(find.text('Salin Installation ID'), findsOneWidget);

    await tester.ensureVisible(find.text('Salin Installation ID'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salin Installation ID'));
    await tester.pumpAndSettle();
    expect(find.text('Installation ID berhasil disalin'), findsOneWidget);
  });

  testWidgets('Bottom nav on FavoriteAddress opens OrdersPage and HomePage',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pesanan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Riwayat pesanan'), findsOneWidget);

    await tester.tap(find.text('Beranda'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Mau ke mana hari ini?'), findsOneWidget);
  });

  testWidgets('DriverSuccessScreen Pantau Pesanan opens OrderTrackingScreen with driver',
      (WidgetTester tester) async {
    final activeOrder = app_order.Order(
      id: 125,
      orderNumber: '#KMH00125',
      service: 'Antar Orang',
      pickup: 'Fakultas Teknologi Informasi',
      destination: 'Perpustakaan Pusat UNAND',
      progress: app_order.OrderProgress.driverFound,
      createdAt: DateTime(2026, 12, 12, 18, 0),
    );
    const chosenDriver = DriverProfile(
      id: '3',
      name: 'Nadia',
      rating: 4.9,
      campus: 'Mahasiswa UNAND',
      vehicle: 'Honda Scoopy',
      plate: 'BA 1906 XX',
      experienceYears: 2,
      distanceKm: 1.1,
      etaMin: 4,
      etaMax: 6,
      review: 'Nyaman dan aman.',
    );

    await tester.pumpWidget(
      _buildTestApp(
        home: DriverSuccessScreen(
          order: activeOrder,
          driver: chosenDriver,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pantau Pesanan'), findsOneWidget);
    await tester.tap(find.text('Pantau Pesanan'));
    await tester.pumpAndSettle();

    expect(find.text('Pelacakan Pesanan'), findsOneWidget);
    expect(find.text('#KMH00125'), findsWidgets);
    expect(find.text('Nadia'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Fakultas Teknologi Informasi'), findsOneWidget);
    expect(find.text('Perpustakaan Pusat UNAND'), findsOneWidget);
  });

  test('Modul 2 - FareEstimator, AppNotification fareEstimateChanged, and NotificationProvider', () {
    const fti = CampusSpot(
      id: 'spot-fti',
      name: 'Fakultas Teknologi Informasi',
      subtitle: 'Gedung FTI – Kampus Limau Manis',
      category: SpotCategory.fakultas,
      distanceKm: 0.6,
      latitude: -0.9144,
      longitude: 100.4608,
    );
    const gerbang = CampusSpot(
      id: 'spot-gerbang-utama',
      name: 'Gerbang Utama UNAND',
      subtitle: 'Jl. Limau Manis',
      category: SpotCategory.gerbang,
      distanceKm: 1.2,
      latitude: -0.9154,
      longitude: 100.4508,
    );

    final estimate = FareEstimator.calculate(
      pickup: fti,
      destination: gerbang,
      service: 'Antar Orang',
    );
    expect(estimate.distanceKm, greaterThan(0.4));
    expect(estimate.estimatedFare, greaterThanOrEqualTo(6000));
    expect(estimate.formattedFare.startsWith('Rp'), isTrue);

    final parsed = AppNotification.fromJson({
      'id': 'notif-m2-test',
      'title': 'Estimasi tarif berubah',
      'body': 'Tarif berubah dari Rp8.000 menjadi Rp10.000.',
      'timeLabel': 'Baru saja',
      'type': 'fare_estimate_changed',
      'orderId': '',
      'modul_asal': 'modul_2',
    });
    expect(parsed.type, NotificationType.fareEstimateChanged);
    expect(parsed.sourceModule, 'modul_2');

    final provider = NotificationProvider(
      initialItems: const <AppNotification>[],
      enableApi: false,
    );
    final added = provider.addFareEstimateChanged(
      pickup: fti.name,
      destination: gerbang.name,
      oldFare: 8000,
      newFare: 10000,
      distanceKm: 1.4,
    );
    expect(added.type, NotificationType.fareEstimateChanged);
    expect(added.sourceModule, 'modul_2');
    expect(provider.items.first.title, 'Estimasi tarif berubah');
  });

  testWidgets('Modul 2 - NotificationScreen displays incoming FCM fare notification and navigates to FareEstimateScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _buildTestApp(
        initialNotifications: [
          ...OrderTrackingDummyData.notifications(),
          const AppNotification(
            id: 'fcm-fare-1',
            title: 'Estimasi tarif berubah',
            body:
                'Rute Fakultas Teknologi Informasi → Perpustakaan Pusat (1,5 km): tarif Antar Orang berubah dari Rp8.000 menjadi Rp10.000.',
            timeLabel: 'Baru saja',
            type: NotificationType.fareEstimateChanged,
            orderId: '',
            sourceModule: 'modul_2',
          ),
        ],
        home: const NotificationScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Simulasi Tarif Berubah'), findsNothing);
    expect(find.text('Estimasi tarif berubah'), findsOneWidget);
    expect(find.text('Modul 2 • Estimasi Tarif'), findsNothing);

    await tester.tap(find.text('Estimasi tarif berubah'));
    await tester.pumpAndSettle();

    expect(find.text('Estimasi Tarif'), findsOneWidget);
    expect(find.text('Rincian Estimasi Tarif'), findsOneWidget);
    expect(find.text('Perubahan Estimasi Tarif'), findsOneWidget);
  });

  test('FCM Payload - CampusSpotProvider.applyNotificationPayload sets spot, route, and fare alert', () {
    final provider = CampusSpotProvider(enableApi: false);
    provider.applyNotificationPayload({
      'type': 'fareEstimateChanged',
      'spotId': 'spot-perpus',
      'pickup': 'Fakultas Teknologi Informasi',
      'destination': 'Perpustakaan Pusat',
      'oldFare': '8000',
      'newFare': '10000',
    });

    expect(provider.selectedSpot?.id, 'spot-perpus');
    expect(provider.pickupSpot?.name, 'Fakultas Teknologi Informasi');
    expect(provider.destinationSpot?.name, 'Perpustakaan Pusat');
    expect(provider.currentEstimate, isNotNull);
    expect(provider.activeFareNotice, isNotNull);
    expect(provider.activeFareNotice?.oldFare, 8000);
    expect(provider.activeFareNotice?.newFare, 10000);
    expect(
      provider.fareAlertMessage,
      'Estimasi tarif berubah dari Rp8.000 menjadi Rp10.000.',
    );
  });

  testWidgets('Modul 3 FCM - driver_found notification displays and navigates to DriverSuccessScreen',
      (WidgetTester tester) async {
    expect(AppNotification.parseType('driver_found'), NotificationType.driverFound);
    expect(AppNotification.parseType('driverFound'), NotificationType.driverFound);

    await tester.pumpWidget(
      _buildTestApp(
        initialNotifications: const [
          AppNotification(
            id: 'fcm-driver-1',
            title: 'Driver Ditemukan!',
            body: 'Budi menerima pesanan Antar Orang (#KM-02418) dan akan tiba dalam 3–5 menit.',
            timeLabel: 'Baru saja',
            type: NotificationType.driverFound,
            orderId: '#KM-02418',
            sourceModule: 'modul_3',
          ),
        ],
        home: const NotificationScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Driver Ditemukan!'), findsOneWidget);
    await tester.tap(find.text('Driver Ditemukan!'));
    await tester.pumpAndSettle();

    expect(find.text('Driver Berhasil Dipilih'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Driver Ditemukan'), findsOneWidget);
  });

  testWidgets('Driver Chat - clicking Hubungi / Chat opens DriverChatScreen and sends message',
      (WidgetTester tester) async {
    DriverChatScreen.clearHistoryForTest();
    await tester.pumpWidget(
      _buildTestApp(
        home: const OrderTrackingScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hubungi / Chat'), findsOneWidget);
    await tester.ensureVisible(find.text('Hubungi / Chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hubungi / Chat'));
    await tester.pumpAndSettle();

    expect(find.byType(DriverChatScreen), findsOneWidget);
    expect(find.textContaining('Halo kak! Saya'), findsOneWidget);
    expect(find.text('Sudah di mana, kak?'), findsOneWidget);

    await tester.tap(find.text('Sudah di mana, kak?'));
    await tester.pump();
    expect(find.textContaining('sedang mengetik...'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(find.textContaining('Saya sudah dekat kak'), findsOneWidget);
  });

  testWidgets('PaymentMethodScreen supports Cash payment and records paid status',
      (WidgetTester tester) async {
    final payment = PaymentProvider(enableApi: false);
    final order = PaymentOrder(
      id: '#KMH00199',
      type: 'Antar Orang',
      date: DateTime(2026, 12, 13),
      pickup: 'Fakultas Teknologi Informasi',
      destination: 'Perpustakaan Pusat UNAND',
      totalCost: 8000,
      driverName: 'Budi',
    );

    await tester.pumpWidget(
      _buildTestApp(
        home: PaymentMethodScreen(order: order),
        paymentProvider: payment,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('QRIS'), findsOneWidget);
    expect(find.text('Cash / Tunai'), findsOneWidget);

    await tester.tap(find.text('Cash / Tunai'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Lanjutkan'));
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    expect(find.text('Pembayaran Cash'), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Rp20.000'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Rp20.000'));
    await tester.pumpAndSettle();
    expect(find.text('Rp12.000'), findsOneWidget);

    await tester.ensureVisible(find.text('Konfirmasi Pembayaran'));
    await tester.tap(find.text('Konfirmasi Pembayaran'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(payment.isOrderPaid('#KMH00199'), isTrue);
    expect(payment.paymentForOrder('#KMH00199')?.changeAmount, 12000);
    expect(find.text('Pembayaran Berhasil'), findsWidgets);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Rp12.000'), findsOneWidget);
    expect(find.text('Pembayaran Lunas'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
  });

  testWidgets('OrderFormPage integrates FavoriteAddress picker',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _buildTestApp(home: const OrderFormPage(service: 'Antar Orang')),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Favorit Jemput'));
    await tester.tap(find.text('Favorit Jemput'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Alamat Favorit (Jemput)'), findsOneWidget);
    await tester.tap(find.text('Kos FTI UNAND'));
    await tester.pumpAndSettle();

    expect(find.text('Kos FTI UNAND'), findsWidgets);
  });

  testWidgets('PaymentQrisScreen supports E-Wallet & Bank selection and confirms payment',
      (WidgetTester tester) async {
    final payment = PaymentProvider(enableApi: false);
    final order = PaymentOrder(
      id: '#KMH00201',
      type: 'Antar Orang',
      date: DateTime(2026, 12, 13),
      pickup: 'Fakultas Teknologi Informasi',
      destination: 'Perpustakaan Pusat UNAND',
      totalCost: 8000,
    );

    await tester.pumpWidget(
      _buildTestApp(
        home: Builder(
          builder: (context) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              context.read<PaymentProvider>().beginPayment(
                PaymentData(order: order, selectedMethod: PaymentMethod.qris),
              );
            });
            return PaymentQrisScreen(order: order);
          },
        ),
        paymentProvider: payment,
      ),
    );
    await tester.pumpAndSettle();

    final matrix = KomahQrMatrix.encode('KOMAH-QRIS|KMH00201|8000|GOPAY');
    expect(matrix.length, 29);
    expect(matrix.first.length, 29);
    // Finder pattern kiri atas (7x7) sudut [0][0] & tengah [3][3] harus dark.
    expect(matrix[0][0], isTrue);
    expect(matrix[3][3], isTrue);
    expect(matrix[1][1], isFalse);

    expect(find.text('1. Unduh QRIS KOMah'), findsOneWidget);
    expect(find.text('QR-KOMAH-KMH00201'), findsOneWidget);
    expect(find.byType(KomahQrCodeView), findsOneWidget);
    expect(find.text('Unduh QRIS (PNG)'), findsOneWidget);

    await tester.ensureVisible(find.text('Unduh QRIS (PNG)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unduh QRIS (PNG)'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('QRIS Diunduh'), findsOneWidget);
    expect(find.text('Unduh Ulang QRIS'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Buka GoPay & Bayar'), findsNothing);
    expect(find.text('2. Unggah Bukti Pembayaran'), findsOneWidget);

    await tester.ensureVisible(find.text('Kamera'));
    await tester.pumpAndSettle();
    expect(find.text('Kamera'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('Kirim Bukti & Konfirmasi'), findsOneWidget);

    await tester.ensureVisible(find.text('Kirim Bukti & Konfirmasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim Bukti & Konfirmasi'));
    await tester.pumpAndSettle();
    expect(
      find.text('Unggah foto atau screenshot bukti pembayaran terlebih dahulu.'),
      findsOneWidget,
    );
    expect(payment.isOrderPaid('#KMH00201'), isFalse);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    payment.setProofBytes(
      Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
        0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
        0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bukti Terlampir'), findsOneWidget);

    await tester.ensureVisible(find.text('Kirim Bukti & Konfirmasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim Bukti & Konfirmasi'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(payment.isOrderPaid('#KMH00201'), isTrue);
    expect(payment.paymentForOrder('#KMH00201')?.channel, 'QRIS');
    expect(payment.paymentForOrder('#KMH00201')?.hasProof, isTrue);
    expect(find.text('Pembayaran Berhasil'), findsWidgets);
    expect(find.text('QRIS'), findsOneWidget);
    expect(find.text('Foto Bukti Pembayaran'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
  });

  testWidgets('PaymentHistoryScreen shows paid records, E-Receipt detail, and archive soft delete',
      (WidgetTester tester) async {
    final payment = PaymentProvider(enableApi: false);
    final order = PaymentOrder(
      id: '#KMH00210',
      type: 'Antar Barang',
      date: DateTime(2026, 12, 13),
      pickup: 'Kos FTI UNAND',
      destination: 'Perpustakaan Pusat UNAND',
      totalCost: 11000,
    );
    payment.beginPayment(
      PaymentData(
        order: order,
        selectedMethod: PaymentMethod.qris,
        selectedChannel: 'DANA',
        referenceCode: 'QR-DANA-KMH00210',
      ),
    );
    final future = payment.verifyAndRecordPayment();
    await tester.pump(const Duration(seconds: 2));
    await future;

    await tester.pumpWidget(
      _buildTestApp(
        home: const PaymentHistoryScreen(),
        paymentProvider: payment,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Transaksi'), findsOneWidget);
    expect(find.text('#KMH00210 • QRIS • DANA'), findsOneWidget);

    await tester.tap(find.text('#KMH00210 • QRIS • DANA'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Transaksi'), findsOneWidget);
    expect(find.text('DANA'), findsOneWidget);
    expect(find.text('QR-DANA-KMH00210'), findsOneWidget);

    await tester.ensureVisible(find.text('Arsipkan Riwayat'));
    await tester.tap(find.text('Arsipkan Riwayat'));
    await tester.pumpAndSettle();

    expect(find.text('Arsipkan Riwayat Transaksi?'), findsOneWidget);
    await tester.tap(find.text('Arsipkan'));
    await tester.pumpAndSettle();

    expect(payment.isOrderPaid('#KMH00210'), isFalse);
    expect(find.text('Belum ada transaksi'), findsOneWidget);
  });

  testWidgets(
      'Modul 4 FCM - payment_verified notification displays and navigates to PaymentSuccessScreen',
      (WidgetTester tester) async {
    expect(
      AppNotification.parseType('payment_verified'),
      NotificationType.paymentStatus,
    );
    expect(
      AppNotification.parseType('payment_verifying'),
      NotificationType.paymentStatus,
    );
    expect(
      AppNotification.parseType('payment_pending'),
      NotificationType.paymentStatus,
    );
    expect(
      AppNotification.parseType('payment_failed'),
      NotificationType.paymentStatus,
    );

    await tester.pumpWidget(
      _buildTestApp(
        initialNotifications: const [
          AppNotification(
            id: 'fcm-payment-1',
            title: 'Pembayaran Berhasil!',
            body:
                'Pesanan #KMH00205 sebesar Rp8.000 telah dikonfirmasi lunas via Cash.',
            timeLabel: 'Baru saja',
            type: NotificationType.paymentStatus,
            orderId: '#KMH00205',
            sourceModule: 'modul_4',
          ),
        ],
        home: const NotificationScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pembayaran Berhasil!'), findsOneWidget);
    await tester.tap(find.text('Pembayaran Berhasil!'));
    await tester.pumpAndSettle();

    expect(find.text('Pembayaran Berhasil'), findsWidgets);
    expect(find.text('Pembayaran Lunas'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
  });

  testWidgets(
      'Navbar Chat - tapping Chat tab opens ChatListScreen integrated with DriverChatScreen',
      (WidgetTester tester) async {
    DriverChatScreen.clearHistoryForTest();
    DriverChatStore.instance.ensureThread(
      const DriverChatArgs(
        orderId: '#KMH00134',
        driverName: 'Nadia',
        driverVehicle: 'Honda Scoopy',
        driverPlate: 'BA 1906 XX',
        pickup: 'Fakultas Teknologi Informasi',
        destination: 'Gerbang Utama UNAND',
      ),
      () => const [
        DriverChatMessage(
          id: 'm1',
          text: 'Siap kak, saya jemput persis sesuai titik jemput di aplikasi ya!',
          isFromUser: false,
          timeLabel: '09.15',
        ),
      ],
    );

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Fitur ini dikerjakan modul lain.'), findsNothing);
    expect(find.text('Chat Driver'), findsOneWidget);
    expect(find.text('Nadia'), findsOneWidget);
    expect(find.textContaining('jemput persis sesuai titik'), findsOneWidget);

    await tester.tap(find.text('Nadia'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverChatScreen), findsOneWidget);
  });

  testWidgets('HomePage shows Riwayat Transaksi and opens PaymentHistoryScreen',
      (WidgetTester tester) async {
    final payment = PaymentProvider(enableApi: false);
    final order = PaymentOrder(
      id: '#KMH00305',
      type: 'Antar Orang',
      date: DateTime(2026, 12, 14),
      pickup: 'Fakultas Teknologi Informasi',
      destination: 'Gerbang Utama UNAND',
      totalCost: 9000,
    );
    payment.beginPayment(
      PaymentData(
        order: order,
        selectedMethod: PaymentMethod.qris,
        selectedChannel: 'GoPay',
        referenceCode: 'QR-GOPAY-KMH00305',
        proofBytes: Uint8List.fromList([
          0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00,
          0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00,
          0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89,
          0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63,
          0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4,
          0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60,
          0x82,
        ]),
      ),
    );
    final future = payment.verifyAndRecordPayment();
    await tester.pump(const Duration(seconds: 2));
    await future;

    await tester.pumpWidget(
      _buildTestApp(
        home: const HomePage(),
        paymentProvider: payment,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Transaksi'), findsWidgets);
    expect(find.text('#KMH00305 • QRIS • GoPay'), findsOneWidget);
    expect(find.text('Lunas • Bukti'), findsOneWidget);

    await tester.ensureVisible(find.text('Lihat Semua').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat Semua').last);
    await tester.pumpAndSettle();

    expect(find.byType(PaymentHistoryScreen), findsOneWidget);
    expect(find.text('#KMH00305 • QRIS • GoPay'), findsOneWidget);
    expect(find.text('Bukti foto terlampir'), findsOneWidget);
  });
}
