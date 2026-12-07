import 'package:flutter/material.dart';

/// Token warna & gradient aplikasi KOMAH.
class AppColors {
  AppColors._();

  // Gradient header ungu
  static const Color purpleDark = Color(0xFF3B1A8F);
  static const Color purpleMid = Color(0xFF5B2FC0);
  static const Color purpleLight = Color(0xFF7B4FD6);
  static const Color purpleSoft = Color(0xFFEDE9FB);

  // Aksen utama (koral -> amber)
  static const Color coral = Color(0xFFF37A5E);
  static const Color amber = Color(0xFFF7B24A);
  static const Color orangeText = Color(0xFFE68A2E);
  static const Color peach = Color(0xFFFDE3D3);

  // Teks & garis batas
  static const Color textTitle = Color(0xFF2A1463);
  static const Color textMuted = Color(0xFF6B6B7B);
  static const Color border = Color(0xFFE3E3EA);

  // Status
  static const Color red = Color(0xFFEF4444);
  static const Color redSoft = Color(0xFFFDECEC);
  static const Color green = Color(0xFF22C55E);
  static const Color greenSoft = Color(0xFFE6F6EC);
  static const Color greenText = Color(0xFF166534);

  // Order Tracking, peta ilustrasi, & chip status
  static const Color creamSoft = Color(0xFFFFF4EC);
  static const Color mapBackground = Color(0xFFFFF7F0);
  static const Color mapRoad = Color(0xFFFFFFFF);
  static const Color mapRoadBorder = Color(0xFFF3E6DA);
  static const Color mapPark = Color(0xFFE1F3E6);
  static const Color mapLabel = Color(0xFF9E9EB0);
  static const Color mapRoute = Color(0xFF3B1A8F);
  static const Color starOrange = Color(0xFFF59E0B);
  static const Color chipPeachText = Color(0xFF7C2D12);
  static const Color floatingShadow = Color(0x1F2A1463);
  static const Color illustrationBuilding = Color(0xFFDDD6FE);
  static const Color illustrationBuildingDark = Color(0xFFC4B5FD);
  static const Color illustrationRoad = Color(0xFFEDE9FB);

  // Titik Populer Kampus
  static const Color chipActiveOrange = Color(0xFFF07F3C);
  static const Color disabledBg = Color(0xFFD4D4D8);
  static const Color disabledText = Color(0xFF8E8E9A);
  static const Color spotHighlightPeach = Color(0xFFFDE8DA);
  static const Color roleTileBg = Color(0xFFFFF6F0);
  static const Color sheetScrim = Color(0x802A1463);

  // Permukaan & overlay
  static const Color white = Color(0xFFFFFFFF);
  static const Color transparent = Color(0x00000000);
  static const Color scrim = Color(0x73000000);
  static const Color whiteMuted = Color(0xE0FFFFFF);
  static const Color progressTrack = Color(0x59FFFFFF);
  static const Color headerCircleLight = Color(0x14FFFFFF);
  static const Color headerCircleSubtle = Color(0x10FFFFFF);
  static const Color buttonShadow = Color(0x59F37A5E);

  /// Gradient header ungu (kiri atas ke kanan bawah).
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [purpleDark, purpleMid, purpleLight],
  );

  /// Gradient tombol utama (koral ke amber, kiri ke kanan).
  static const LinearGradient primaryButtonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [coral, amber],
  );
}
