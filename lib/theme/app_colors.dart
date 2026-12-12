import 'package:flutter/material.dart';

/// Design token warna KOMAH — sesuai CSS Figma.
class AppColors {
  AppColors._();

  // === Warna khusus halaman Login ===
  static const Color loginBackground = Color(0xFFFFF8F5);
  static const Color brandDarkPurple = Color(0xFF3B2A5A);
  static const Color mutedText = Color(0xFF8B82A0);
  static const Color fieldFill = Color(0xFFFFFBF2);
  static const Color fieldFillPassword = Color(0xFFF4EADD);
  static const Color focusBorder = Color(0xFFE07A67);
  static const Color loginCoral = Color(0xFFFF7659);
  static const Color loginOrange = Color(0xFFFEB04E);
  static const Color loginError = Color(0xFFD93025);

  // ── KOMah: Alamat Favorit ──
  static const Color kmCoral = Color(0xFFFF6B35);
  static const Color kmOrange = Color(0xFFFF9F5A);
  static const Color kmNavy = Color(0xFF2A2A6B);
  static const Color kmGrey = Color(0xFF8A8FA3);
  static const Color kmLavender = Color(0xFFE9E6F8);
  static const Color kmLavenderText = Color(0xFF5B4FC4);
  static const Color kmCream = Color(0xFFFFF5EE);
  static const Color kmPurpleStart = Color(0xFF4321A4);
  static const Color kmPurpleEnd = Color(0xFF7B42D6);
  static const LinearGradient kmHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [kmPurpleStart, kmPurpleEnd],
  );
  static const Color kmInk = Color(0xFF1E1B3A);
  static const Color kmBorder = Color(0xFFE6E8F0);
  static const Color kmPeachBg = Color(0xFFFCE5D8);
  static const Color kmPinPurple = Color(0xFF3E2480);
  static const Color kmLavenderBg = Color(0xFFEEECFA);
  static const Color kmLavenderFg = Color(0xFF473399);
  static const Color kmSpinnerTrack = Color(0xFFFCE6D8);
  static const Color kmSpinnerArc = Color(0xFFF5823B);
  static const Color kmDanger = Color(0xFFE94646);
  static const Color kmDangerBg = Color(0xFFFDE8E8);
  static const Color kmSuccessBg = Color(0xFFE6F7EE);
  static const Color kmSuccessFg = Color(0xFF2EAD69);
  static const Color kmSuccessText = Color(0xFF1D4E34);
  static const Color kmUndoOrange = Color(0xFFF28C38);
  // Base
  static const Color background = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  // Brand
  static const Color brandPurple = Color(0xFF57345B);

  // Primary gradient (tombol Lanjutkan & Masuk)
  static const Color primaryGradientStart = Color(0xFFFF7659);
  static const Color primaryGradientMiddle = Color(0xFFFF8E54);
  static const Color primaryGradientEnd = Color(0xFFFEB04E);

  // ── KOMah Design System (diambil dari file desain) ──
  static const Color navy = Color(0xFF1E1B4B);
  static const Color gray = Color(0xFF7A7A8C);
  static const Color border = Color(0xFFD9D9E3);
  static const Color orange = Color(0xFFF5883F);
  static const Color purple = Color(0xFF3B2A8C);
  static const Color peach = Color(0xFFFDE3D0);
  static const Color bgTint = Color(0xFFFFF9F5);
  static const Color infoBg = Color(0xFFEEEAFB);
  static const Color success = Color(0xFF22A06B);
  static const Color successSurface = Color(0xFFE2F5EB);
  static const Color errorRed = Color(0xFFE5484D);
  static const Color errorSurface = Color(0xFFFDE7E8);
  static const Color disabled = Color(0xFFD9D9D9);
  static const Color disabledText = Color(0xFF8A8A8A);
  static const Color stepOff = Color(0xFFB8B3C8);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF411F99), Color(0xFF672DD0)],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [Color(0xFFF28C55), Color(0xFFF5B04C)],
  );

  // Nama lama dipertahankan agar layar yang sudah ada tetap jalan.
  static const Color primary = orange;
  static const Color textPrimary = navy;
  static const Color textSecondary = gray;
  static const Color softPurple = infoBg;
  static const Color softOrange = peach;
  static const Color cardBorder = border;
  static const Color error = errorRed;

  // Button shadow
  static const Color buttonShadow = Color(0xFFFF7F57);

  // Accent (link "Lupa kata sandi?")
  static const Color accent = Color(0xFFF3766B);

  // Input fields
  static const Color inputBorder = Color(0xFFDB7767);
  static const Color inputBackground = Color(0xFFFFFCF5);
  static const Color passwordBackground = Color(0xFFF4EADD);

  // Gradient preset
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryGradientStart, primaryGradientMiddle, primaryGradientEnd],
    stops: [0.0, 0.4713, 0.9426],
  );
}
