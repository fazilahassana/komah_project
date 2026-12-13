import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Label field. [required] menambahkan tanda * merah.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.required = false});
  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text.rich(TextSpan(
        text: text,
        style: AppTextStyles.fieldLabel,
        children: [
          if (required)
            const TextSpan(
                text: ' *', style: TextStyle(color: AppColors.errorRed)),
        ],
      )),
    );
  }
}

OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );

InputDecoration komahDecoration({
  String? hint,
  IconData? prefixIcon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyles.screenSubtitle.copyWith(fontSize: 14),
    prefixIcon:
        prefixIcon == null ? null : Icon(prefixIcon, color: AppColors.gray),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: AppColors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: _border(AppColors.border),
    enabledBorder: _border(AppColors.border),
    disabledBorder: _border(AppColors.border),
    focusedBorder: _border(AppColors.orange, 1.5),
    errorBorder: _border(AppColors.errorRed),
    focusedErrorBorder: _border(AppColors.errorRed, 1.5),
    errorStyle: AppTextStyles.errorText,
    counterStyle: AppTextStyles.detailLabel,
  );
}

/// Kolom teks. [maxLength] memunculkan penghitung "0/500".
class KomahTextField extends StatelessWidget {
  const KomahTextField({
    super.key,
    required this.controller,
    this.hint,
    this.validator,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.enabled = true,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.textInputAction,
    this.inputFormatters,
    this.obscureText = false,
  });

  final TextEditingController controller;
  final String? hint;
  final String? Function(String?)? validator;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final bool enabled;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      validator: validator,
      maxLines: maxLines,
      minLines: maxLines > 1 ? maxLines : null,
      maxLength: maxLength,
      keyboardType: keyboardType,
      onChanged: onChanged,
      textInputAction: textInputAction,
      style: AppTextStyles.fieldLabel.copyWith(fontWeight: FontWeight.w400),
      decoration: komahDecoration(
        hint: hint,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
      ),
      inputFormatters: inputFormatters,
      obscureText: obscureText,
    );
  }
}

/// Dropdown pilihan. [value] hanya dipakai sebagai nilai awal.
class KomahDropdown extends StatelessWidget {
  const KomahDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint = 'Pilih salah satu',
    this.validator,
    this.enabled = true,
  });

  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final String hint;
  final String? Function(String?)? validator;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      validator: validator,
      onChanged: enabled ? onChanged : null,
      borderRadius: BorderRadius.circular(12),
      icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.gray),
      hint: Text(hint,
          style: AppTextStyles.screenSubtitle.copyWith(fontSize: 14)),
      style: AppTextStyles.fieldLabel.copyWith(fontWeight: FontWeight.w400),
      decoration: komahDecoration(),
      items: [
        for (final i in items)
          DropdownMenuItem(
              value: i, child: Text(i, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

/// Ringkasan error di atas tombol: "Cek lagi isian yang ditandai, ya."
class FormErrorSummary extends StatelessWidget {
  const FormErrorSummary({super.key, required this.visible});
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text('Cek lagi isian yang ditandai, ya.',
          style: AppTextStyles.errorText),
    );
  }
}