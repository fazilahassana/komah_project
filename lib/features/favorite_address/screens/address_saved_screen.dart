import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/favorite_address/providers/favorite_address_provider.dart';
import 'package:komah_project/features/favorite_address/screens/address_form_screen.dart';
import 'package:komah_project/features/favorite_address/screens/favorite_address_list_screen.dart';
import 'package:komah_project/features/favorite_address/widgets/step_progress_bar.dart';
import 'package:komah_project/features/favorite_address/widgets/success_state.dart';
import 'package:komah_project/features/favorite_address/widgets/summary_card.dart';
import 'package:provider/provider.dart';

/// Layar 25d - Alamat Berhasil Disimpan (Langkah 2 dari 2).
class AddressSavedScreen extends StatelessWidget {
  const AddressSavedScreen({super.key});

  static const String routeName = '/address-saved';

  void _backToList(BuildContext context) {
    context.read<FavoriteAddressProvider>().resetStatus();
    Navigator.popUntil(
      context,
      (route) =>
          route.settings.name == FavoriteAddressListScreen.routeName ||
          route.isFirst,
    );
  }

  void _addAnother(BuildContext context) {
    context.read<FavoriteAddressProvider>().prepareAdd();
    Navigator.popUntil(
      context,
      (route) =>
          route.settings.name == FavoriteAddressListScreen.routeName ||
          route.isFirst,
    );
    Navigator.pushNamed(context, AddressFormScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    final selected = context.watch<FavoriteAddressProvider>().selected;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToList(context);
      },
      child: KomahScaffold(
        title: 'Alamat Tersimpan',
        subtitle: 'Siap dipakai untuk perjalanan berikutnya.',
        progressWidget: const StepProgressBar(currentStep: 2),
        onBack: () => _backToList(context),
        body: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.xs),
              const SuccessState(),
              const SizedBox(height: AppSpacing.xl),
              SummaryCard(
                label: selected?.label ?? FavoriteAddressProvider.defaultLabel,
                fullAddress: selected?.fullAddress ?? '-',
                detail: selected?.detail,
              ),
              const SizedBox(height: AppSpacing.xxl),
              GradientButton(
                text: 'Kembali ke Alamat Favorit',
                onTap: () => _backToList(context),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => _addAnother(context),
                child: Text('Tambah Alamat Lain', style: AppTextStyles.textAction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
