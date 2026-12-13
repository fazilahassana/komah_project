import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Warna aksen merah tombol/teks hapus sesuai spesifikasi Figma Modul 5.
class M5Colors {
  M5Colors._();

  static const Color deleteTextRed = Color(0xFFAA2539);
  static const Color deleteButtonRed = Color(0xFFB52F43);
  static const Color whatsappGreen = Color(0xFF167346);
  static const Color starAmber = Color(0xFFF59E0B);
  static const Color reviewIconBrown = Color(0xFF8C3D19);
}

/// Teks brand "KOMah" di kanan atas header ungu sesuai frame Figma M5.
class M5BrandTrailing extends StatelessWidget {
  const M5BrandTrailing({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(
        'KOMah',
        style: AppTextStyles.cardTitle.copyWith(color: AppColors.white),
      ),
    );
  }
}

/// Kartu menu pada layar M5.01 Pusat Bantuan.
class M5MenuCard extends StatelessWidget {
  const M5MenuCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.iconBackground = AppColors.infoBg,
    this.iconColor = AppColors.purple,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Color iconBackground;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.cardTitle),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTextStyles.detailLabel),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.purple,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu pesan state kosong / sukses berwarna ungu lembut (#EEEAFB) sesuai Figma M5.05, M5.09, M5.14, M5.19, M5.25.
class M5StateMessageCard extends StatelessWidget {
  const M5StateMessageCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconColor = AppColors.purple,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: iconColor),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.screenTitle,
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.screenSubtitle.copyWith(
              fontSize: 14,
              color: AppColors.purple,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet konfirmasi hapus sesuai Figma M5.08 & M5.22 (Batal & Hapus merah #B52F43).
Future<bool> showM5ConfirmDeleteSheet(
  BuildContext context, {
  required String title,
  required String description,
}) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.errorSurface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: M5Colors.deleteButtonRed,
                  size: 24,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.screenTitle,
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: AppTextStyles.screenSubtitle.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: TextButton(
                        onPressed: () => Navigator.pop(sheetContext, false),
                        child: Text(
                          'Batal',
                          style: AppTextStyles.fieldLabel.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(sheetContext, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: M5Colors.deleteButtonRed,
                          foregroundColor: AppColors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: Text('Hapus', style: AppTextStyles.buttonText),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return confirmed == true;
}

/// Snackbar putih berbingkai dengan ikon centang hijau sesuai gaya toast Figma M5.
void showM5Toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.check_rounded,
              color: AppColors.success,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.detailLabel.copyWith(
                  color: AppColors.navy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Foto profil lingkaran driver sesuai aset Figma Modul 5.
/// Menampilkan foto Budi untuk driver Budi, dan inisial berwarna ungu-peach khas KOMah untuk driver lain (Nadia, Rizky, Fahri).
class M5DriverAvatar extends StatelessWidget {
  const M5DriverAvatar({
    super.key,
    this.size = 64,
    this.driverName,
  });

  final double size;
  final String? driverName;

  @override
  Widget build(BuildContext context) {
    final trimmed = (driverName ?? 'Budi').trim();
    final isBudi = trimmed.isEmpty || trimmed.toLowerCase() == 'budi';

    if (!isBudi) {
      final initial = trimmed[0].toUpperCase();
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.infoBg,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.purple.withValues(alpha: 0.25)),
        ),
        alignment: Alignment.center,
        child: Text(
          initial,
          style: AppTextStyles.screenTitle.copyWith(
            fontSize: size * 0.4,
            color: AppColors.purple,
          ),
        ),
      );
    }

    return ClipOval(
      child: Image.asset(
        'assets/images/driver_budi.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            color: AppColors.peach,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.person_rounded,
            size: size * 0.55,
            color: AppColors.purple,
          ),
        ),
      ),
    );
  }
}

/// Chip pilihan berbentuk pill dengan bingkai ungu (#3B2A8C) & latar terpilih (#EEEAFB) sesuai Figma M5.
class M5SelectableChip extends StatelessWidget {
  const M5SelectableChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 40,
    this.fontSize = 14,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.infoBg : AppColors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.purple),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: AppColors.purple,
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.detailLabel.copyWith(
                    fontSize: fontSize,
                    color: AppColors.purple,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Badge status pill hijau lembut (#E2F5EB / #1A6348) sesuai Figma M5.10, M5.15–M5.17, dan M5.24.
class M5StatusPill extends StatelessWidget {
  const M5StatusPill({
    super.key,
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.successSurface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        label,
        style: AppTextStyles.detailLabel.copyWith(
          color: const Color(0xFF1A6348),
        ),
      ),
    );
  }
}

/// Kartu ringkasan pesanan (#KM-02418 · tanggal · rute · Driver: Budi) sesuai komponen M5 di Figma.
/// Mendukung aksi opsional [onTapChange] bila ada lebih dari satu pesanan yang bisa dipilih.
class M5OrderSummaryCard extends StatelessWidget {
  const M5OrderSummaryCard({
    super.key,
    required this.orderId,
    required this.dateLabel,
    required this.routeLabel,
    required this.driverName,
    this.vehicleInfo,
    this.onTapChange,
  });

  final String orderId;
  final String dateLabel;
  final String routeLabel;
  final String driverName;
  final String? vehicleInfo;
  final VoidCallback? onTapChange;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTapChange,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      orderId,
                      style: AppTextStyles.fieldLabel.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  Text(dateLabel, style: AppTextStyles.detailLabel),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                routeLabel,
                style: AppTextStyles.fieldLabel.copyWith(
                  fontWeight: FontWeight.w400,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      vehicleInfo == null || vehicleInfo!.isEmpty
                          ? 'Driver: $driverName'
                          : 'Driver: $driverName ($vehicleInfo)',
                      style: AppTextStyles.detailLabel,
                    ),
                  ),
                  if (onTapChange != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Pilih pesanan',
                          style: AppTextStyles.detailLabel.copyWith(
                            color: AppColors.purple,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.purple,
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol hijau WhatsApp (#167346) sesuai komponen M5 / Tombol / whatsapp di Figma.
class M5WhatsAppButton extends StatelessWidget {
  const M5WhatsAppButton({
    super.key,
    required this.enabled,
    required this.onPressed,
    this.label = 'Kirim lewat WhatsApp',
  });

  final bool enabled;
  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.65,
      child: Material(
        color: M5Colors.whatsappGreen,
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(28),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: AppTextStyles.buttonText),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chat_rounded,
                  size: 20,
                  color: AppColors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol outline ungu SMS (#3B2A8C) sesuai komponen M5 / Tombol / sms di Figma.
class M5SmsOutlineButton extends StatelessWidget {
  const M5SmsOutlineButton({
    super.key,
    required this.enabled,
    required this.onPressed,
    this.label = 'Kirim lewat SMS',
  });

  final bool enabled;
  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.65,
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(28),
          child: Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.purple),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: AppTextStyles.buttonText.copyWith(
                    color: AppColors.purple,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.sms_outlined,
                  size: 20,
                  color: AppColors.purple,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
