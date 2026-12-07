import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Dropdown berbingkai untuk memilih label alamat favorit.
class LabelDropdown extends StatelessWidget {
  const LabelDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.isRequired = true,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String?> onChanged;
  final bool isRequired;

  OutlineInputBorder _border(Color color, {double width = AppSpacing.borderThin}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedValue = options.contains(value) ? value : options.first;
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
        DropdownButtonFormField<String>(
          key: ValueKey(selectedValue),
          initialValue: selectedValue,
          isExpanded: true,
          style: AppTextStyles.inputText,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textMuted,
          ),
          borderRadius: BorderRadius.circular(AppRadius.input),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.white,
            contentPadding: AppSpacing.inputPadding,
            enabledBorder: _border(AppColors.border),
            focusedBorder: _border(
              AppColors.purpleMid,
              width: AppSpacing.borderFocus,
            ),
            border: _border(AppColors.border),
          ),
          items: [
            for (final option in options)
              DropdownMenuItem<String>(
                value: option,
                child: Text(option, style: AppTextStyles.inputText),
              ),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}
