import 'package:flutter/material.dart';
import '../repositories/auth_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/form_rules.dart';
import '../widgets/info_banner.dart';
import '../widgets/komah_inputs.dart';
import '../widgets/primary_button.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authRepository = AuthRepository.instance;

  // [STATE] initial -> loading -> success / error
  AuthStatus _status = AuthStatus.initial;
  bool get _isLoading => _status == AuthStatus.loading;

  // Error dari server, tampil di bawah kolom kata sandi.
  String? _serverError;
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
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

  // [INPUT/EVENT] Tombol "Masuk".
  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    _serverError = null;

    // [VALIDATION] Error tampil di bawah field.
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }

    setState(() => _status = AuthStatus.loading);
    try {
      final user = await _authRepository.login(
        identifier: _identifierController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      setState(() => _status = AuthStatus.success);
      _showMessage('Selamat datang, ${user.name}!');

      // [NAVIGATION] Ke Beranda, hapus riwayat.
      Navigator.pushNamedAndRemoveUntil(
          context, AppRoutes.home, (route) => false);
    } on AuthException catch (e) {
      _failWith(e.message);
    } catch (_) {
      _failWith('Terjadi kesalahan. Coba lagi nanti.');
    }
  }

  void _failWith(String message) {
    if (!mounted) return;
    setState(() {
      _status = AuthStatus.error;
      _serverError = message;
      _autovalidate = AutovalidateMode.onUserInteraction;
    });
    // Jalankan validasi lagi agar pesan server muncul di bawah field.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _formKey.currentState?.validate();
    });
  }

  // [NAVIGATION] Ke registrasi; terima email/HP jika berhasil daftar.
  Future<void> _handleRegister() async {
    final registered =
        await Navigator.pushNamed<String>(context, AppRoutes.register);
    if (!mounted) return;
    if (registered != null) {
      setState(() {
        _identifierController.text = registered;
        _passwordController.clear();
        _serverError = null;
        _status = AuthStatus.initial;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: Stack(
          children: [
            Positioned(
              top: -70,
              right: -70,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // ── Header: back + judul kanan ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 24, 24),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _isLoading
                              ? null
                              : () {
                                  if (Navigator.canPop(context)) {
                                    Navigator.pop(context);
                                  }
                                },
                          icon: const Icon(Icons.arrow_back,
                              color: AppColors.white),
                        ),
                        const Spacer(),
                        Text('Masuk ke akun kamu',
                            style: AppTextStyles.cardTitle
                                .copyWith(color: AppColors.white)),
                      ],
                    ),
                  ),

                  // ── Lembar putih ──
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: AppColors.white,
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(32)),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              padding:
                                  const EdgeInsets.fromLTRB(24, 32, 24, 16),
                              child: Form(
                                key: _formKey,
                                autovalidateMode: _autovalidate,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Senang kamu kembali!',
                                        style: AppTextStyles.screenTitle),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Masuk untuk melanjutkan\nperjalanan kamu.',
                                      style: AppTextStyles.screenSubtitle
                                          .copyWith(fontSize: 14),
                                    ),
                                    const SizedBox(height: 24),
                                    const FieldLabel('Email, Nomor HP, atau NIM',
                                        required: true),
                                    KomahTextField(
                                      controller: _identifierController,
                                      hint: 'Masukkan email, nomor HP, atau NIM',
                                      enabled: !_isLoading,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      validator: FormRules.identifier,
                                    ),
                                    const SizedBox(height: 18),
                                    const FieldLabel('Kata sandi',
                                        required: true),
                                    KomahTextField(
                                      controller: _passwordController,
                                      hint: 'Masukkan kata sandi',
                                      enabled: !_isLoading,
                                      obscureText: true,
                                      textInputAction: TextInputAction.done,
                                      onChanged: (_) => _serverError = null,
                                      validator: (v) =>
                                          _serverError ??
                                          FormRules.loginPassword(v),
                                    ),
                                    const SizedBox(height: 22),
                                    Center(
                                      child: GestureDetector(
                                        onTap: _isLoading
                                            ? null
                                            : () => _showMessage(
                                                'Fitur lupa kata sandi belum tersedia'),
                                        child: Text('Lupa kata sandi?',
                                            style: AppTextStyles.fieldLabel
                                                .copyWith(
                                                    fontWeight:
                                                        FontWeight.w700)),
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    const InfoBanner(
                                      text:
                                          'Pakai nomor HP atau email yang terdaftar di akun KOMah kamu.',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // ── Tombol + link ──
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PrimaryButton(
                                  text: 'Masuk',
                                  icon: Icons.arrow_forward_rounded,
                                  isLoading: _isLoading,
                                  onPressed: _handleLogin,
                                ),
                                const SizedBox(height: 16),
                                GestureDetector(
                                  onTap: _isLoading ? null : _handleRegister,
                                  child: Text('Belum punya akun? Daftar sekarang',
                                      style: AppTextStyles.fieldLabel.copyWith(
                                          fontWeight: FontWeight.w700)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}