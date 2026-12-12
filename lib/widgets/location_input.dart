import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'komah_inputs.dart';

/// Kolom lokasi (teks). Nanti bisa diganti layar Lokasi & Titik Populer
/// milik modul peta tanpa mengubah layar Detail Pesanan.
class LocationInput extends StatelessWidget {
  const LocationInput({
    super.key,
    required this.controller,
    required this.hint,
    required this.isPickup,
    this.validator,
    this.enabled = true,
    this.onChanged,
    this.suffixIcon,
    this.maxLength = 100, // ← baru
  });

  final TextEditingController controller;
  final String hint;
  final bool isPickup;
  final String? Function(String?)? validator;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final Widget? suffixIcon;
  final int maxLength; // ← baru

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      validator: validator,
      onChanged: onChanged,
      maxLength: maxLength, // ← baru: batasi ketikan + tampilkan "0/100"
      textInputAction: TextInputAction.next,
      style: AppTextStyles.fieldLabel.copyWith(fontWeight: FontWeight.w400),
      decoration: komahDecoration(hint: hint).copyWith(
        prefixIcon: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Icon(Icons.circle,
              size: 10,
              color: isPickup ? AppColors.orange : AppColors.purple),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 42),
        suffixIcon: suffixIcon,
      ),
    );
  }
}