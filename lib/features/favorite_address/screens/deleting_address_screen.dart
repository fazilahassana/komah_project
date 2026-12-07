import 'package:flutter/material.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/favorite_address/models/favorite_address.dart';
import 'package:komah_project/features/favorite_address/providers/favorite_address_provider.dart';
import 'package:komah_project/features/favorite_address/widgets/loading_state.dart';
import 'package:provider/provider.dart';

/// Layar 25h - Proses Menghapus Alamat.
class DeletingAddressScreen extends StatefulWidget {
  const DeletingAddressScreen({super.key});

  static const String routeName = '/deleting-address';

  @override
  State<DeletingAddressScreen> createState() => _DeletingAddressScreenState();
}

class _DeletingAddressScreenState extends State<DeletingAddressScreen> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runDelete());
  }

  Future<void> _runDelete() async {
    if (_started || !mounted) return;
    _started = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    final navigator = Navigator.of(context);
    if (args is! FavoriteAddress) {
      navigator.pop();
      return;
    }

    final provider = context.read<FavoriteAddressProvider>();
    await provider.deleteAddress(args);
    if (!mounted) return;
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return const PopScope(
      canPop: false,
      child: KomahScaffold(
        title: 'Menghapus Alamat',
        subtitle: 'Sebentar, permintaanmu sedang diproses.',
        body: LoadingState(
          title: 'Menghapus alamat...',
          subtitle: 'Mohon tunggu sebentar, alamat favorit kamu sedang dihapus.',
          infoText: 'Jangan keluar dari halaman ini sampai proses selesai.',
        ),
      ),
    );
  }
}
