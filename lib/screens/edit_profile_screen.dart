import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../repositories/auth_repository.dart';
import '../theme/app_colors.dart';
import '../utils/form_rules.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/komah_inputs.dart';
import '../widgets/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nimController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  Uint8List? _photoBytes;
  String? _photoBase64;
  bool _photoChanged = false;
  bool _saving = false;
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    final user = AuthRepository.instance.currentUser;
    if (user != null) {
      _nameController.text = user.name;
      _nimController.text = user.nim;
      _emailController.text =
          user.email.isNotEmpty ? user.email : (user.isEmail ? user.identifier : '');
      _phoneController.text = user.phone.isNotEmpty
          ? user.phone
          : (!user.isEmail ? user.identifier : '');
      _photoBytes = user.photoBytes;
      _photoBase64 = user.photoBase64;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nimController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 600,
        imageQuality: 75,
        preferredCameraDevice: CameraDevice.front,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _photoBytes = bytes;
        _photoBase64 = base64Encode(bytes);
        _photoChanged = true;
      });
    } catch (_) {
      if (!mounted) return;
      _snack('Tidak dapat membuka kamera atau galeri.');
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }

    setState(() => _saving = true);
    try {
      await AuthRepository.instance.updateProfile(
        name: _nameController.text.trim(),
        nim: _nimController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        photoBase64: _photoBase64,
        includePhoto: _photoChanged,
      );
      if (!mounted) return;
      _snack('Profil berhasil diperbarui.');
      Navigator.pop(context, true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack('Gagal menyimpan perubahan profil.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return KomahHeaderPage(
      title: 'Kelola Profil',
      subtitle: 'Perbarui foto dan informasi dasar akunmu.',
      onBack: _saving ? () {} : null,
      body: Form(
        key: _formKey,
        autovalidateMode: _autovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                      color: AppColors.peach,
                      shape: BoxShape.circle,
                    ),
                    child: _photoBytes != null
                        ? ClipOval(
                            child: Image.memory(
                              _photoBytes!,
                              width: 96,
                              height: 96,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Icon(
                            Icons.person_rounded,
                            size: 48,
                            color: AppColors.purple,
                          ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton.icon(
                        onPressed:
                            _saving ? null : () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Kamera'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.purple,
                          side: const BorderSide(color: AppColors.purple),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed:
                            _saving ? null : () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Galeri'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.navy,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const FieldLabel('Nama Lengkap', required: true),
            KomahTextField(
              controller: _nameController,
              hint: 'Masukkan nama lengkap',
              enabled: !_saving,
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.next,
              validator: FormRules.name,
            ),
            const SizedBox(height: 16),
            const FieldLabel('NIM', required: true),
            KomahTextField(
              controller: _nimController,
              hint: 'Masukkan NIM mahasiswa',
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              validator: FormRules.nim,
            ),
            const SizedBox(height: 16),
            const FieldLabel('Email', required: true),
            KomahTextField(
              controller: _emailController,
              hint: 'Masukkan alamat email',
              enabled: !_saving,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: FormRules.email,
            ),
            const SizedBox(height: 16),
            const FieldLabel('Nomor HP', required: true),
            KomahTextField(
              controller: _phoneController,
              hint: 'Masukkan nomor HP (08xxxx)',
              enabled: !_saving,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              validator: FormRules.phone,
            ),
          ],
        ),
      ),
      bottom: PrimaryButton(
        text: 'Simpan Perubahan',
        icon: Icons.check_rounded,
        isLoading: _saving,
        onPressed: _save,
      ),
    );
  }
}
