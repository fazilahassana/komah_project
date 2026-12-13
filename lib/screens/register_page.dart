import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final _nimController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _authRepository = AuthRepository.instance;

  AuthStatus _status = AuthStatus.initial;
  bool get _isLoading => _status == AuthStatus.loading;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  @override
  void dispose() {
    _nimController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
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

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }

    setState(() => _status = AuthStatus.loading);
    try {
      final user = await _authRepository.register(
        nim: _nimController.text.trim(),
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      setState(() => _status = AuthStatus.success);
      _showMessage('Registrasi berhasil! Silakan masuk.');

      Navigator.pop<String>(
        context,
        user.email.isNotEmpty ? user.email : user.identifier,
      );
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
      subtitle: 'Yuk, daftar dengan NIM dan data mahasiswa kamu.',
      step: 1,
      totalSteps: 4,
      onBack: _isLoading ? () {} : null,
      body: Form(
        key: _formKey,
        autovalidateMode: _autovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FieldLabel('NIM', required: true),
            KomahTextField(
              controller: _nimController,
              hint: 'Masukkan NIM mahasiswa (angka)',
              enabled: !_isLoading,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              validator: FormRules.nim,
            ),
            const SizedBox(height: 18),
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
            const FieldLabel('Email', required: true),
            KomahTextField(
              controller: _emailController,
              hint: 'Masukkan alamat email',
              enabled: !_isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: FormRules.email,
            ),
            const SizedBox(height: 18),
            const FieldLabel('Nomor HP', required: true),
            KomahTextField(
              controller: _phoneController,
              hint: 'Masukkan nomor HP (08xxxx)',
              enabled: !_isLoading,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: FormRules.phone,
            ),
            const SizedBox(height: 18),
            const FieldLabel('Kata Sandi', required: true),
            KomahTextField(
              controller: _passwordController,
              hint: 'Minimal 8 karakter (huruf & angka)',
              enabled: !_isLoading,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              validator: FormRules.newPassword,
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.gray,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const FieldLabel('Verifikasi Kata Sandi', required: true),
            KomahTextField(
              controller: _confirmController,
              hint: 'Masukkan verifikasi kata sandi',
              enabled: !_isLoading,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              validator: (v) =>
                  FormRules.confirm(v, _passwordController.text),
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
            const SizedBox(height: 16),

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