import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Input teks berbingkai dengan state error, tombol hapus (x), ikon pin, dan counter.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.isRequired = false,
    this.hintText,
    this.errorText,
    this.onChanged,
    this.showClear = false,
    this.onClear,
    this.showPinIcon = false,
    this.onPinTap,
    this.minLines = AppSizes.singleLine,
    this.maxLines = AppSizes.singleLine,
    this.maxLength,
  });

  final String label;
  final TextEditingController controller;
  final bool isRequired;
  final String? hintText;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final bool showClear;
  final VoidCallback? onClear;
  final bool showPinIcon;
  final VoidCallback? onPinTap;
  final int minLines;
  final int maxLines;
  final int? maxLength;

  OutlineInputBorder _border(Color color, {double width = AppSpacing.borderThin}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    final hasSuffix = showClear || showPinIcon;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: AppTextStyles.fieldLabel,
            children: [
              if (isRequired)
                TextSpan(text: ' *', style: AppTextStyles.fieldAsterisk),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: controller,
          minLines: minLines,
          maxLines: maxLines,
          maxLength: maxLength,
          onChanged: onChanged,
          style: AppTextStyles.inputText,
          buildCounter: maxLength == null
              ? null
              : (
                  context, {
                  required currentLength,
                  required isFocused,
                  required maxLength,
                }) =>
                    Padding(
                      padding: AppSpacing.counterPadding,
                      child: Text(
                        '$currentLength/${maxLength ?? AppSizes.detailMaxLength}',
                        style: AppTextStyles.counterText,
                      ),
                    ),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.white,
            hintText: hintText,
            hintStyle: AppTextStyles.inputHint,
            contentPadding: maxLines > AppSizes.singleLine
                ? AppSpacing.multilinePadding
                : AppSpacing.inputPadding,
            enabledBorder: _border(hasError ? AppColors.red : AppColors.border),
            focusedBorder: _border(
              hasError ? AppColors.red : AppColors.purpleMid,
              width: AppSpacing.borderFocus,
            ),
            border: _border(AppColors.border),
            suffixIcon: hasSuffix
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (showClear)
                        IconButton(
                          onPressed: onClear,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: AppSizes.iconSm,
                            color: AppColors.textMuted,
                          ),
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Hapus alamat',
                        ),
                      if (showPinIcon)
                        IconButton(
                          onPressed: onPinTap,
                          icon: const Icon(
                            Icons.location_on_outlined,
                            size: AppSizes.iconMd,
                            color: AppColors.purpleDark,
                          ),
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Pilih lokasi',
                        ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                  )
                : null,
          ),
        ),
        if (errorText != null)
          Padding(
            padding: AppSpacing.errorPadding,
            child: Text(errorText!, style: AppTextStyles.errorText),
          ),
      ],
    );
  }
}
