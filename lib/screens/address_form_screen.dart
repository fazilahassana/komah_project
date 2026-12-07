import 'package:flutter/material.dart';
import 'package:komah_project/data/address_repository.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:komah_project/theme/app_colors.dart';
import 'package:komah_project/theme/app_spacing.dart';
import 'package:komah_project/theme/app_text_styles.dart';
import 'package:komah_project/utils/validators.dart';
import 'package:komah_project/widgets/gradient_button.dart';
import 'package:komah_project/widgets/komah_widgets.dart';
import 'package:provider/provider.dart';

/// Rute: /alamat/tambah (25b)
class AddressFormScreen extends StatelessWidget {
  const AddressFormScreen({super.key});

  static const _labels = ['Kos', 'Kampus', 'Kantin', 'Rumah', 'Lainnya'];

  Future<void> _openMap(BuildContext context) async {
    final form = context.read<AddressFormController>();
    FocusScope.of(context).unfocus();
    final result = await Navigator.of(context).pushNamed(AppRoutes.alamatPeta);
    // Hasil map picker diperiksa dengan `is Map`, bukan pushNamed bertipe.
    if (result is Map) form.applyMapResult(result);
  }

  void _submit(BuildContext context) {
    FocusScope.of(context).unfocus();
    final form = context.read<AddressFormController>();
    if (form.validate(
      (value) => Validators.requiredField(value, fieldName: 'Label alamat'),
      (value) => Validators.requiredField(value, fieldName: 'Alamat lengkap'),
    )) {
      Navigator.of(context).pushNamed(AppRoutes.alamatMenyimpan);
    }
  }

  OutlineInputBorder _inputBorder(Color color, {double width = 1}) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final form = context.watch<AddressFormController>();
    final hasAddressText = form.addressText.text.isNotEmpty;
    final labelHasError = form.labelError != null;
    final addressHasError = form.addressError != null;

    return KomahHeaderScaffold(
      title: form.isEditing ? 'Ubah Alamat' : 'Tambah Alamat',
      subtitle: 'Lengkapi informasi alamat favoritmu.',
      currentStep: 1,
      totalSteps: 2,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FieldTitle('Label Alamat', required: true),
                  DropdownButtonFormField<String>(
                    key: ValueKey(_labels.contains(form.label) ? form.label : null),
                    initialValue: _labels.contains(form.label) ? form.label : null,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.kmGrey),
                    borderRadius: BorderRadius.circular(12),
                    style: AppTextStyles.km(size: 13.5, weight: FontWeight.w500, color: AppColors.kmInk),
                    hint: Text(
                      'Pilih label alamat',
                      style: AppTextStyles.km(
                        size: 13.5,
                        color: labelHasError ? AppColors.kmDanger : AppColors.kmGrey,
                      ),
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      enabledBorder: _inputBorder(labelHasError ? AppColors.kmDanger : AppColors.kmBorder),
                      focusedBorder: _inputBorder(
                        labelHasError ? AppColors.kmDanger : AppColors.kmLavenderFg,
                        width: 1.4,
                      ),
                      border: _inputBorder(AppColors.kmBorder),
                    ),
                    items: [
                      for (final label in _labels)
                        DropdownMenuItem(
                          value: label,
                          child: Text(label),
                        ),
                    ],
                    onChanged: form.setLabel,
                  ),
                  if (form.labelError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 2),
                      child: Text(
                        form.labelError!,
                        style: AppTextStyles.km(size: 11.5, color: AppColors.kmDanger),
                      ),
                    ),
                  const SizedBox(height: 18),
                  const _FieldTitle('Alamat Lengkap', required: true),
                  TextField(
                    controller: form.addressText,
                    minLines: 1,
                    maxLines: 2,
                    onChanged: form.onAddressChanged,
                    style: AppTextStyles.km(size: 13.5, weight: FontWeight.w500, color: AppColors.kmInk),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      hintText: 'Masukkan alamat lengkap',
                      hintStyle: AppTextStyles.km(size: 13.5, color: AppColors.kmGrey),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      enabledBorder: _inputBorder(addressHasError ? AppColors.kmDanger : AppColors.kmBorder),
                      focusedBorder: _inputBorder(
                        addressHasError ? AppColors.kmDanger : AppColors.kmLavenderFg,
                        width: 1.4,
                      ),
                      border: _inputBorder(AppColors.kmBorder),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasAddressText)
                            IconButton(
                              onPressed: form.clearAddress,
                              icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.kmGrey),
                              tooltip: 'Hapus alamat',
                              visualDensity: VisualDensity.compact,
                            ),
                          IconButton(
                            onPressed: () => _openMap(context),
                            icon: const Icon(
                              Icons.location_on_outlined,
                              size: 20,
                              color: AppColors.kmPinPurple,
                            ),
                            tooltip: 'Pilih dari peta',
                            visualDensity: VisualDensity.compact,
                          ),
                          const SizedBox(width: 4),
                        ],
                      ),
                    ),
                  ),
                  if (form.addressError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 2),
                      child: Text(
                        form.addressError!,
                        style: AppTextStyles.km(size: 11.5, color: AppColors.kmDanger),
                      ),
                    ),
                  const SizedBox(height: 18),
                  const _FieldTitle('Detail Lokasi (opsional)'),
                  TextField(
                    controller: form.detailText,
                    minLines: 4,
                    maxLines: 4,
                    maxLength: 100,
                    style: AppTextStyles.km(size: 13.5, color: AppColors.kmInk),
                    buildCounter: (
                      context, {
                      required currentLength,
                      required isFocused,
                      required maxLength,
                    }) =>
                        Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '$currentLength/${maxLength ?? 100}',
                        style: AppTextStyles.km(size: 11.5, color: AppColors.kmGrey),
                      ),
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      hintText: 'Patokan, nomor rumah, atau warna pagar...',
                      hintStyle: AppTextStyles.km(size: 13, color: AppColors.kmGrey),
                      contentPadding: const EdgeInsets.all(14),
                      enabledBorder: _inputBorder(AppColors.kmBorder),
                      focusedBorder: _inputBorder(AppColors.kmLavenderFg, width: 1.4),
                      border: _inputBorder(AppColors.kmBorder),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: GradientButton(
                text: 'Simpan Alamat',
                icon: Icons.arrow_forward_rounded,
                height: AppSpacing.kmButtonHeight,
                radius: AppSpacing.kmButtonRadius,
                softShadow: true,
                onPressed: () => _submit(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldTitle extends StatelessWidget {
  const _FieldTitle(this.text, {this.required = false});
  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          text: text,
          style: AppTextStyles.km(
            size: 12.5,
            weight: FontWeight.w700,
            color: AppColors.kmInk,
          ),
          children: [
            if (required)
              TextSpan(
                text: ' *',
                style: AppTextStyles.km(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: AppColors.kmDanger,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
