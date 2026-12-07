import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Token tipografi KOMAH menggunakan font Poppins.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle get brand => GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: AppColors.white,
      );

  static TextStyle get stepLabel => GoogleFonts.poppins(
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        color: AppColors.whiteMuted,
      );

  static TextStyle get headerTitle => GoogleFonts.poppins(
        fontSize: 22.0,
        fontWeight: FontWeight.w700,
        color: AppColors.white,
      );

  static TextStyle get headerSubtitle => GoogleFonts.poppins(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppColors.whiteMuted,
      );

  static TextStyle get sectionTitle => GoogleFonts.poppins(
        fontSize: 18.0,
        fontWeight: FontWeight.w700,
        color: AppColors.textTitle,
      );

  static TextStyle get successTitle => GoogleFonts.poppins(
        fontSize: 20.0,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: AppColors.textTitle,
      );

  static TextStyle get sheetTitle => GoogleFonts.poppins(
        fontSize: 15.0,
        fontWeight: FontWeight.w700,
        color: AppColors.textTitle,
      );

  static TextStyle get cardTitle => GoogleFonts.poppins(
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textTitle,
      );

  static TextStyle get cardSubtitle => GoogleFonts.poppins(
        fontSize: 12.0,
        fontWeight: FontWeight.w400,
        color: AppColors.textMuted,
      );

  static TextStyle get fieldLabel => GoogleFonts.poppins(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textTitle,
      );

  static TextStyle get fieldAsterisk => GoogleFonts.poppins(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.red,
      );

  static TextStyle get inputText => GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textTitle,
      );

  static TextStyle get inputHint => GoogleFonts.poppins(
        fontSize: 13.0,
        fontWeight: FontWeight.w400,
        color: AppColors.textMuted,
      );

  static TextStyle get errorText => GoogleFonts.poppins(
        fontSize: 11.5,
        fontWeight: FontWeight.w400,
        color: AppColors.red,
      );

  static TextStyle get counterText => GoogleFonts.poppins(
        fontSize: 11.5,
        fontWeight: FontWeight.w400,
        color: AppColors.textMuted,
      );

  static TextStyle get bodyMuted => GoogleFonts.poppins(
        fontSize: 13.0,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: AppColors.textMuted,
      );

  static TextStyle get infoText => GoogleFonts.poppins(
        fontSize: 12.0,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppColors.textTitle,
      );

  static TextStyle get summaryLabel => GoogleFonts.poppins(
        fontSize: 11.0,
        fontWeight: FontWeight.w400,
        color: AppColors.textMuted,
      );

  static TextStyle get summaryValue => GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textTitle,
      );

  static TextStyle get buttonPrimary => GoogleFonts.poppins(
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: AppColors.white,
      );

  static TextStyle get buttonSoft => GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: AppColors.purpleDark,
      );

  static TextStyle get buttonDanger => GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: AppColors.white,
      );

  static TextStyle get textAction => GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textTitle,
      );

  static TextStyle get sheetAction => GoogleFonts.poppins(
        fontSize: 14.0,
        fontWeight: FontWeight.w500,
        color: AppColors.textTitle,
      );

  static TextStyle get sheetActionDanger => GoogleFonts.poppins(
        fontSize: 14.0,
        fontWeight: FontWeight.w500,
        color: AppColors.red,
      );

  static TextStyle get bannerText => GoogleFonts.poppins(
        fontSize: 13.0,
        fontWeight: FontWeight.w500,
        color: AppColors.greenText,
      );

  static TextStyle get bannerUndo => GoogleFonts.poppins(
        fontSize: 13.0,
        fontWeight: FontWeight.w700,
        color: AppColors.orangeText,
      );

  static TextStyle get navLabelActive => GoogleFonts.poppins(
        fontSize: 11.0,
        fontWeight: FontWeight.w700,
        color: AppColors.purpleDark,
      );

  static TextStyle get navLabelInactive => GoogleFonts.poppins(
        fontSize: 11.0,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      );

  // Order Tracking & Notifikasi
  static TextStyle get headerTitleCompact => GoogleFonts.poppins(
        fontSize: 16.0,
        fontWeight: FontWeight.w700,
        color: AppColors.white,
      );

  static TextStyle get sectionLabel => GoogleFonts.poppins(
        fontSize: 12.0,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      );

  static TextStyle get notificationTime => GoogleFonts.poppins(
        fontSize: 11.0,
        fontWeight: FontWeight.w400,
        color: AppColors.textMuted,
      );

  static TextStyle get etaTitle => GoogleFonts.poppins(
        fontSize: 20.0,
        fontWeight: FontWeight.w700,
        color: AppColors.textTitle,
      );

  static TextStyle get orderIdHighlight => GoogleFonts.poppins(
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: AppColors.purpleDark,
      );

  static TextStyle get serviceType => GoogleFonts.poppins(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.purpleMid,
      );

  static TextStyle get chipPeach => GoogleFonts.poppins(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: AppColors.purpleDark,
      );

  static TextStyle get chipGreen => GoogleFonts.poppins(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: AppColors.greenText,
      );

  static TextStyle get outlinedButton => GoogleFonts.poppins(
        fontSize: 14.0,
        fontWeight: FontWeight.w700,
        color: AppColors.purpleDark,
      );

  static TextStyle get filterActive => GoogleFonts.poppins(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textTitle,
      );

  static TextStyle get filterInactive => GoogleFonts.poppins(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      );

  static TextStyle get actionLink => GoogleFonts.poppins(
        fontSize: 13.0,
        fontWeight: FontWeight.w700,
        color: AppColors.textTitle,
      );

  static TextStyle get statLabel => GoogleFonts.poppins(
        fontSize: 11.0,
        fontWeight: FontWeight.w400,
        color: AppColors.textMuted,
      );

  static TextStyle get statValue => GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textTitle,
      );

  static TextStyle get totalLabel => GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      );

  static TextStyle get totalValue => GoogleFonts.poppins(
        fontSize: 17.0,
        fontWeight: FontWeight.w700,
        color: AppColors.textTitle,
      );

  static TextStyle get floatingBarTitle => GoogleFonts.poppins(
        fontSize: 15.0,
        fontWeight: FontWeight.w700,
        color: AppColors.textTitle,
      );

  static TextStyle get mapPlaceLabel => GoogleFonts.poppins(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        color: AppColors.mapLabel,
      );

  static TextStyle get driverMeta => GoogleFonts.poppins(
        fontSize: 12.0,
        fontWeight: FontWeight.w400,
        color: AppColors.textMuted,
      );

  static TextStyle get driverVehicle => GoogleFonts.poppins(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textTitle,
      );

  // Titik Populer Kampus
  static TextStyle get buttonDisabled => GoogleFonts.poppins(
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: AppColors.disabledText,
      );

  static TextStyle get categoryChipActive => GoogleFonts.poppins(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.white,
      );

  static TextStyle get categoryChipInactive => GoogleFonts.poppins(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textTitle,
      );

  static TextStyle get spotSectionHeader => GoogleFonts.poppins(
        fontSize: 13.0,
        fontWeight: FontWeight.w700,
        color: AppColors.purpleDark,
      );

  static TextStyle get spotDistance => GoogleFonts.poppins(
        fontSize: 12.0,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      );

  static TextStyle get roleOptionTitle => GoogleFonts.poppins(
        fontSize: 14.0,
        fontWeight: FontWeight.w600,
        color: AppColors.textTitle,
      );

  static TextStyle get roleSheetSubtitle => GoogleFonts.poppins(
        fontSize: 13.0,
        fontWeight: FontWeight.w400,
        color: AppColors.textMuted,
      );
}
