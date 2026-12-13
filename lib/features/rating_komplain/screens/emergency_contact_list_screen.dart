import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../../../widgets/primary_button.dart';
import '../../../widgets/state_views.dart';
import '../models/emergency_contact.dart';
import '../providers/emergency_contact_provider.dart';
import '../widgets/m5_widgets.dart';
import 'emergency_contact_form_screen.dart';

/// Layar M5.18, M5.19, & M5.22 — Daftar Kontak Darurat, state kosong, dan konfirmasi hapus.
class EmergencyContactListScreen extends StatefulWidget {
  const EmergencyContactListScreen({super.key});

  static const String routeName = '/kontak-darurat';

  @override
  State<EmergencyContactListScreen> createState() =>
      _EmergencyContactListScreenState();
}

class _EmergencyContactListScreenState
    extends State<EmergencyContactListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EmergencyContactProvider>().loadContacts();
    });
  }

  Future<void> _openAddForm() async {
    final saved = await Navigator.pushNamed(
      context,
      EmergencyContactFormScreen.routeName,
    );
    if (!mounted || saved != true) return;
    showM5Toast(context, 'Kontak darurat berhasil disimpan.');
  }

  Future<void> _openEditForm(EmergencyContact contact) async {
    final updated = await Navigator.pushNamed(
      context,
      EmergencyContactFormScreen.routeName,
      arguments: contact,
    );
    if (!mounted || updated != true) return;
    showM5Toast(context, 'Perubahan kontak darurat berhasil disimpan.');
  }

  Future<void> _confirmAndDelete(EmergencyContact contact) async {
    final confirmed = await showM5ConfirmDeleteSheet(
      context,
      title: 'Hapus kontak ini?',
      description: '${contact.name} akan dihapus dari kontak darurat.',
    );
    if (!confirmed || !mounted) return;

    final error =
        await context.read<EmergencyContactProvider>().deleteContact(contact.id);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }
    showM5Toast(context, 'Kontak darurat berhasil dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EmergencyContactProvider>();

    return KomahHeaderPage(
      title: 'Kontak Darurat',
      subtitle: 'Kelola kontak tepercaya untuk perjalananmu',
      trailing: const M5BrandTrailing(),
      bottom: PrimaryButton(
        text: 'Tambah Kontak',
        onPressed: _openAddForm,
      ),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(EmergencyContactProvider provider) {
    if (provider.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(message: 'Memuat kontak darurat...'),
      );
    }

    if (provider.errorMessage != null) {
      return ErrorView(
        message: provider.errorMessage!,
        onRetry: provider.loadContacts,
      );
    }

    if (provider.isEmpty) {
      return const M5StateMessageCard(
        icon: Icons.verified_user_outlined,
        title: 'Belum ada kontak',
        subtitle:
            'Tambahkan orang tepercaya agar kamu bisa membagikan info perjalanan dengan cepat.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Kontak tersimpan', style: AppTextStyles.cardTitle),
            ),
            Text(
              '${provider.contacts.length} kontak',
              style: AppTextStyles.detailLabel,
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final contact in provider.contacts) ...[
          _EmergencyContactCard(
            contact: contact,
            onEdit: () => _openEditForm(contact),
            onDelete: () => _confirmAndDelete(contact),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _EmergencyContactCard extends StatelessWidget {
  const _EmergencyContactCard({
    required this.contact,
    required this.onEdit,
    required this.onDelete,
  });

  final EmergencyContact contact;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.infoBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.purple,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(contact.name, style: AppTextStyles.cardTitle),
                    const SizedBox(height: 2),
                    Text(contact.relationship, style: AppTextStyles.detailLabel),
                    const SizedBox(height: 2),
                    Text(
                      contact.phone,
                      style: AppTextStyles.fieldLabel.copyWith(
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextButton(
                    onPressed: onEdit,
                    child: Text(
                      'Ubah',
                      style: AppTextStyles.fieldLabel.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextButton(
                    onPressed: onDelete,
                    child: Text(
                      'Hapus',
                      style: AppTextStyles.fieldLabel.copyWith(
                        fontWeight: FontWeight.w700,
                        color: M5Colors.deleteTextRed,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
