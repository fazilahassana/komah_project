import 'package:flutter/material.dart';
import '../repositories/auth_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/form_rules.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/komah_inputs.dart';
import '../widgets/primary_button.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _authRepository = AuthRepository.instance;

  AuthStatus _status = AuthStatus.initial;
  bool get _isLoading => _status == AuthStatus.loading;

  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  @override
  void dispose() {
    _nameController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ));
  }

  // [INPUT/EVENT] Tombol "Daftar".
  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();

    // [VALIDATION] Semua field + checkbox.
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }

    setState(() => _status = AuthStatus.loading);
    try {
      final user = await _authRepository.register(
        name: _nameController.text.trim(),
        identifier: _identifierController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      setState(() => _status = AuthStatus.success);
      _showMessage('Registrasi berhasil! Silakan masuk.');

      // [NAVIGATION/RESULT] Kembali ke Login membawa email/HP.
      Navigator.pop<String>(context, user.identifier);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _status = AuthStatus.error);
      _showMessage(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _status = AuthStatus.error);
      _showMessage('Terjadi kesalahan. Coba lagi nanti.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return KomahHeaderPage(
      title: 'Buat akun kamu',
      subtitle: 'Yuk, jadi bagian dari teman kampus.',
      step: 1,
      totalSteps: 4,
      onBack: _isLoading ? () {} : null,
      body: Form(
        key: _formKey,
        autovalidateMode: _autovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FieldLabel('Nama Lengkap', required: true),
            KomahTextField(
              controller: _nameController,
              hint: 'Masukkan nama lengkap',
              enabled: !_isLoading,
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.next,
              validator: FormRules.name,
            ),
            const SizedBox(height: 18),
            const FieldLabel('Nomor HP atau Email', required: true),
            KomahTextField(
              controller: _identifierController,
              hint: 'Masukkan nomor hp atau email',
              enabled: !_isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: FormRules.identifier,
            ),
            const SizedBox(height: 18),
            const FieldLabel('Kata Sandi', required: true),
            KomahTextField(
              controller: _passwordController,
              hint: 'Masukkan kata sandi',
              enabled: !_isLoading,
              obscureText: true,
              textInputAction: TextInputAction.next,
              validator: FormRules.newPassword,
            ),
            const SizedBox(height: 18),
            const FieldLabel('Verifikasi Kata Sandi', required: true),
            KomahTextField(
              controller: _confirmController,
              hint: 'Masukkan verifikasi kata sandi',
              enabled: !_isLoading,
              obscureText: true,
              textInputAction: TextInputAction.done,
              validator: (v) =>
                  FormRules.confirm(v, _passwordController.text),
            ),
            const SizedBox(height: 16),

            // ── Persetujuan ──
            FormField<bool>(
              initialValue: false,
              validator: (v) => v == true
                  ? null
                  : 'Setujui ketentuan dan privasi untuk lanjut, ya.',
              builder: (state) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: state.value ?? false,
                          activeColor: AppColors.orange,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4)),
                          side: BorderSide(
                            color: state.hasError
                                ? AppColors.errorRed
                                : AppColors.border,
                            width: 1.5,
                          ),
                          onChanged:
                              _isLoading ? null : (v) => state.didChange(v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Saya menyetujui Ketentuan Layanan & Privasi',
                          style: AppTextStyles.screenSubtitle
                              .copyWith(color: AppColors.navy),
                        ),
                      ),
                    ],
                  ),
                  if (state.hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(state.errorText!,
                          style: AppTextStyles.errorText),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            text: 'Daftar',
            icon: Icons.arrow_forward_rounded,
            isLoading: _isLoading,
            onPressed: _handleRegister,
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: _isLoading ? null : () => Navigator.pop(context),
            child: Text('Sudah punya akun? Masuk sekarang',
                style: AppTextStyles.fieldLabel
                    .copyWith(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}