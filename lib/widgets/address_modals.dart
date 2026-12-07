import 'package:flutter/material.dart';
import 'package:komah_project/models/favorite_address.dart';
import 'package:komah_project/theme/app_colors.dart';
import 'package:komah_project/theme/app_text_styles.dart';

enum AddressAction { edit, delete }

/// 25e - Menu Aksi Alamat (Bottom Sheet).
Future<AddressAction?> showAddressActionSheet(
  BuildContext context,
  FavoriteAddress address,
) {
  return showModalBottomSheet<AddressAction>(
    context: context,
    backgroundColor: Colors.white,
    barrierColor: Colors.black54,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.kmBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${address.label} – ${address.fullAddress}',
                style: AppTextStyles.km(
                  size: 15,
                  weight: FontWeight.w800,
                  color: AppColors.kmInk,
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => Navigator.of(ctx).pop(AddressAction.edit),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.edit_outlined, size: 20, color: AppColors.kmInk),
                      const SizedBox(width: 12),
                      Text(
                        'Ubah Alamat',
                        style: AppTextStyles.km(
                          size: 14,
                          weight: FontWeight.w500,
                          color: AppColors.kmInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              InkWell(
                onTap: () => Navigator.of(ctx).pop(AddressAction.delete),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.kmDanger),
                      const SizedBox(width: 12),
                      Text(
                        'Hapus Alamat',
                        style: AppTextStyles.km(
                          size: 14,
                          weight: FontWeight.w500,
                          color: AppColors.kmDanger,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 46,
                child: TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.kmLavenderBg,
                    foregroundColor: AppColors.kmLavenderFg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Batal',
                    style: AppTextStyles.km(
                      size: 14,
                      weight: FontWeight.w700,
                      color: AppColors.kmLavenderFg,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// 25f - Konfirmasi Hapus Alamat (Dialog).
Future<bool> showDeleteConfirmDialog(
  BuildContext context,
  FavoriteAddress address,
) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.kmDangerBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  size: 24,
                  color: AppColors.kmDanger,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hapus alamat ini?',
                textAlign: TextAlign.center,
                style: AppTextStyles.km(
                  size: 18,
                  weight: FontWeight.w800,
                  color: AppColors.kmInk,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Alamat '${address.fullAddress}' akan dihapus dari alamat favoritmu. Tindakan ini tidak dapat dibatalkan.",
                textAlign: TextAlign.center,
                style: AppTextStyles.km(
                  size: 12.5,
                  height: 1.45,
                  color: AppColors.kmGrey,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.kmLavenderBg,
                          foregroundColor: AppColors.kmLavenderFg,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: Text(
                          'Batal',
                          style: AppTextStyles.km(
                            size: 13.5,
                            weight: FontWeight.w700,
                            color: AppColors.kmLavenderFg,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.kmDanger,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: Text(
                          'Hapus',
                          style: AppTextStyles.km(
                            size: 13.5,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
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
  return result ?? false;
}

/// 25g - Alamat Sedang Digunakan (Dialog).
Future<void> showAddressInUseDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.kmLavenderBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 24,
                  color: AppColors.kmLavenderFg,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Alamat Sedang Digunakan',
                textAlign: TextAlign.center,
                style: AppTextStyles.km(
                  size: 18,
                  weight: FontWeight.w800,
                  color: AppColors.kmInk,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Alamat ini sedang dipakai pada pesanan yang berjalan, jadi belum bisa dihapus.',
                textAlign: TextAlign.center,
                style: AppTextStyles.km(
                  size: 12.5,
                  height: 1.45,
                  color: AppColors.kmGrey,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.kmLavenderBg,
                    foregroundColor: AppColors.kmLavenderFg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Mengerti',
                    style: AppTextStyles.km(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: AppColors.kmLavenderFg,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
