import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/favorite_address/providers/favorite_address_provider.dart';
import 'package:komah_project/features/favorite_address/screens/map_picker_screen.dart';
import 'package:komah_project/features/favorite_address/screens/saving_address_screen.dart';
import 'package:komah_project/features/favorite_address/widgets/app_text_field.dart';
import 'package:komah_project/features/favorite_address/widgets/label_dropdown.dart';
import 'package:komah_project/features/favorite_address/widgets/step_progress_bar.dart';
import 'package:provider/provider.dart';

/// Layar 25b - Tambah / Ubah Alamat (Langkah 1 dari 2).
class AddressFormScreen extends StatefulWidget {
  const AddressFormScreen({super.key});

  static const String routeName = '/address-form';

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  late final TextEditingController _fullAddressController;
  late final TextEditingController _detailController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<FavoriteAddressProvider>();
    _fullAddressController = TextEditingController(text: provider.formFullAddress);
    _detailController = TextEditingController(text: provider.formDetail);
  }

  @override
  void dispose() {
    _fullAddressController.dispose();
    _detailController.dispose();
    super.dispose();
  }

  void _handleClearAddress(FavoriteAddressProvider provider) {
    _fullAddressController.clear();
    provider.clearFormFullAddress();
  }

  Future<void> _openMapPicker(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final result = await Navigator.pushNamed(context, MapPickerScreen.routeName);
    if (!context.mounted || result is! Map) return;
    final address = result['address'];
    final lat = (result['latitude'] as num?)?.toDouble();
    final lng = (result['longitude'] as num?)?.toDouble();
    if (address is String && address.trim().isNotEmpty) {
      final cleaned = address.trim();
      _fullAddressController.text = cleaned;
      context.read<FavoriteAddressProvider>().applyMapAddress(
            cleaned,
            latitude: lat,
            longitude: lng,
          );
    }
  }

  void _handleSubmit(BuildContext context) {
    FocusScope.of(context).unfocus();
    final provider = context.read<FavoriteAddressProvider>();
    if (provider.validateForm()) {
      Navigator.pushNamed(context, SavingAddressScreen.routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FavoriteAddressProvider>();

    return KomahScaffold(
      title: provider.isEditMode ? 'Ubah Alamat' : 'Tambah Alamat',
      subtitle: 'Lengkapi informasi alamat favoritmu.',
      progressWidget: const StepProgressBar(currentStep: 1),
      onBack: () => Navigator.maybePop(context),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: AppSpacing.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LabelDropdown(
                    label: 'Label Alamat',
                    value: provider.formLabel,
                    options: FavoriteAddressProvider.labelOptions,
                    onChanged: (value) {
                      if (value != null) provider.setFormLabel(value);
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Alamat Lengkap',
                    isRequired: true,
                    controller: _fullAddressController,
                    hintText: 'Masukkan alamat lengkap',
                    errorText: provider.fullAddressError,
                    showClear: provider.hasFullAddress,
                    onClear: () => _handleClearAddress(provider),
                    showPinIcon: true,
                    onPinTap: () => _openMapPicker(context),
                    maxLines: AppSizes.addressMaxLines,
                    onChanged: provider.updateFormFullAddress,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Detail Lokasi (opsional)',
                    controller: _detailController,
                    hintText: 'Patokan, nomor rumah, atau warna pagar...',
                    minLines: AppSizes.detailLines,
                    maxLines: AppSizes.detailLines,
                    maxLength: AppSizes.detailMaxLength,
                    onChanged: provider.updateFormDetail,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: AppSpacing.footerPadding,
            child: GradientButton(
              text: 'Simpan Alamat',
              onTap: () => _handleSubmit(context),
            ),
          ),
        ],
      ),
    );
  }
}
