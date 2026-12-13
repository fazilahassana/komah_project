import 'package:flutter/material.dart';

import '../repositories/auth_repository.dart';
import '../theme/app_colors.dart';
import '../utils/form_rules.dart';
import '../widgets/info_banner.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/komah_inputs.dart';
import '../widgets/primary_button.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _saving = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _serverError;
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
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

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    _serverError = null;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }

    setState(() => _saving = true);
    try {
      final message = await AuthRepository.instance.changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      _snack(message);
      Navigator.pop(context, true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _serverError = e.message;
        _autovalidate = AutovalidateMode.onUserInteraction;
      });
      _formKey.currentState?.validate();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack('Gagal mengubah kata sandi. Coba lagi nanti.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return KomahHeaderPage(
      title: 'Ubah Kata Sandi',
      subtitle: 'Jaga keamanan akun KOMah kamu.',
      onBack: _saving ? () {} : null,
      body: Form(
        key: _formKey,
        autovalidateMode: _autovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FieldLabel('Kata Sandi Lama', required: true),
            KomahTextField(
              controller: _currentController,
              hint: 'Masukkan kata sandi saat ini',
              enabled: !_saving,
              obscureText: _obscureCurrent,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _serverError = null,
              validator: (v) => _serverError ?? FormRules.loginPassword(v),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscureCurrent = !_obscureCurrent),
                icon: Icon(
                  _obscureCurrent
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.gray,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const FieldLabel('Kata Sandi Baru', required: true),
            KomahTextField(
              controller: _newController,
              hint: 'Minimal 8 karakter (huruf & angka)',
              enabled: !_saving,
              obscureText: _obscureNew,
              textInputAction: TextInputAction.next,
              validator: (v) {
                final baseError = FormRules.newPassword(v);
                if (baseError != null) return baseError;
                if (v == _currentController.text) {
                  return 'Kata sandi baru harus berbeda dari kata sandi lama.';
                }
                return null;
              },
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscureNew = !_obscureNew),
                icon: Icon(
                  _obscureNew
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.gray,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const FieldLabel('Konfirmasi Kata Sandi Baru', required: true),
            KomahTextField(
              controller: _confirmController,
              hint: 'Ulangi kata sandi baru',
              enabled: !_saving,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              validator: (v) => FormRules.confirm(v, _newController.text),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.gray,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const InfoBanner(
              text:
                  'Gunakan kombinasi huruf dan angka minimal 8 karakter agar akun lebih aman.',
            ),
          ],
        ),
      ),
      bottom: PrimaryButton(
        text: 'Simpan Kata Sandi',
        icon: Icons.lock_reset_rounded,
        isLoading: _saving,
        onPressed: _submit,
      ),
    );
  }
}
