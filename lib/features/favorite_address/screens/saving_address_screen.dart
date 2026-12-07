import 'package:flutter/material.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/favorite_address/providers/favorite_address_provider.dart';
import 'package:komah_project/features/favorite_address/screens/address_saved_screen.dart';
import 'package:komah_project/features/favorite_address/widgets/loading_state.dart';
import 'package:provider/provider.dart';

/// Layar 25c - Proses Menyimpan Alamat.
class SavingAddressScreen extends StatefulWidget {
  const SavingAddressScreen({super.key});

  static const String routeName = '/saving-address';

  @override
  State<SavingAddressScreen> createState() => _SavingAddressScreenState();
}

class _SavingAddressScreenState extends State<SavingAddressScreen> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runSave());
  }

  Future<void> _runSave() async {
    if (_started || !mounted) return;
    _started = true;
    final provider = context.read<FavoriteAddressProvider>();
    final navigator = Navigator.of(context);

    await provider.saveAddress();
    if (!mounted) return;
    navigator.pushReplacementNamed(AddressSavedScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return const PopScope(
      canPop: false,
      child: KomahScaffold(
        title: 'Menyimpan Alamat',
        subtitle: 'Sebentar, permintaanmu sedang diproses.',
        body: LoadingState(
          title: 'Menyimpan alamat...',
          subtitle: 'Alamat favoritmu sedang disimpan.',
          infoText: 'Jangan keluar dari halaman ini sampai proses selesai.',
        ),
      ),
    );
  }
}
