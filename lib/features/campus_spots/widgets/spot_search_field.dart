import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Kolom pencarian titik populer kampus dengan ikon kaca pembesar dan tombol clear (09b).
class SpotSearchField extends StatelessWidget {
  const SpotSearchField({
    super.key,
    required this.controller,
    required this.showClear,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final bool showClear;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  OutlineInputBorder _border(Color color, {double width = AppSpacing.borderThin}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppTextStyles.inputText,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.white,
        hintText: 'Cari fakultas, kantin, gerbang...',
        hintStyle: AppTextStyles.inputHint,
        contentPadding: AppSpacing.inputPadding,
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.textMuted,
          size: AppSizes.iconMd,
        ),
        suffixIcon: showClear
            ? IconButton(
                onPressed: onClear,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textMuted,
                  size: AppSizes.iconSm,
                ),
                visualDensity: VisualDensity.compact,
                tooltip: 'Hapus pencarian',
              )
            : null,
        enabledBorder: _border(AppColors.border),
        focusedBorder: _border(AppColors.purpleMid, width: AppSpacing.borderFocus),
        border: _border(AppColors.border),
      ),
    );
  }
}
