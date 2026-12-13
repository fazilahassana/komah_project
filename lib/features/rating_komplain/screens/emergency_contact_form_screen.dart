import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../../../widgets/komah_inputs.dart';
import '../../../widgets/primary_button.dart';
import '../models/emergency_contact.dart';
import '../providers/emergency_contact_provider.dart';
import '../widgets/m5_widgets.dart';

/// Layar M5.20, M5.21, & M5.26 — Form Tambah & Ubah Kontak Darurat beserta validasi.
class EmergencyContactFormScreen extends StatefulWidget {
  const EmergencyContactFormScreen({
    super.key,
    this.initialContact,
  });

  static const String routeName = '/form-kontak-darurat';

  final EmergencyContact? initialContact;

  bool get isEditing => initialContact != null;

  @override
  State<EmergencyContactFormScreen> createState() =>
      _EmergencyContactFormScreenState();
}

class _EmergencyContactFormScreenState
    extends State<EmergencyContactFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  String? _selectedRelationship;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialContact;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _phoneController = TextEditingController(text: initial?.phone ?? '');
    final initialRel = initial?.relationship;
    if (initialRel != null &&
        EmergencyContactProvider.relationshipOptions.contains(initialRel)) {
      _selectedRelationship = initialRel;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverError = null);
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final provider = context.read<EmergencyContactProvider>();
    final String? error;
    if (widget.isEditing) {
      error = await provider.updateContact(
        id: widget.initialContact!.id,
        name: _nameController.text,
        relationship: _selectedRelationship!,
        phone: _phoneController.text,
      );
    } else {
      error = await provider.addContact(
        name: _nameController.text,
        relationship: _selectedRelationship!,
        phone: _phoneController.text,
      );
    }

    if (!mounted) return;
    if (error != null) {
      setState(() => _serverError = error);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting =
        context.watch<EmergencyContactProvider>().isSubmitting;

    return KomahHeaderPage(
      title: widget.isEditing ? 'Ubah Kontak' : 'Tambah Kontak',
      subtitle: widget.isEditing
          ? 'Perbarui informasi kontak daruratmu'
          : 'Simpan orang yang dapat kamu hubungi',
      trailing: const M5BrandTrailing(),
      bottom: PrimaryButton(
        text: widget.isEditing ? 'Simpan Perubahan' : 'Simpan Kontak',
        isLoading: isSubmitting,
        onPressed: _submit,
      ),
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Informasi kontak', style: AppTextStyles.cardTitle),
            const SizedBox(height: 16),
            const FieldLabel('Nama lengkap', required: true),
            KomahTextField(
              controller: _nameController,
              hint: 'Contoh: Sari Putri',
              textInputAction: TextInputAction.next,
              validator: (val) {
                if ((val ?? '').trim().isEmpty) {
                  return 'Nama lengkap wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            const FieldLabel('Hubungan', required: true),
            KomahDropdown(
              value: _selectedRelationship,
              items: EmergencyContactProvider.relationshipOptions,
              hint: 'Pilih hubungan',
              onChanged: (val) => setState(() => _selectedRelationship = val),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Hubungan wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            const FieldLabel('Nomor ponsel', required: true),
            KomahTextField(
              controller: _phoneController,
              hint: 'Contoh: 0812-3450-2408',
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              validator: EmergencyContactProvider.validatePhone,
            ),
            if (_serverError != null) ...[
              const SizedBox(height: 12),
              Text(_serverError!, style: AppTextStyles.errorText),
            ],
          ],
        ),
      ),
    );
  }
}
