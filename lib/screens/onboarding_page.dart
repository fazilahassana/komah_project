import 'package:flutter/material.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/info_banner.dart';
import '../widgets/primary_button.dart';

class _SlideData {
  const _SlideData({
    this.tag,
    this.banner,
    required this.title,
    required this.body,
  });
  final String? tag; // label kecil ungu di atas judul
  final String? banner; // banner info (menggantikan label)
  final String title;
  final String body;
}

const _slides = [
  _SlideData(
    tag: 'TEMAN PERJALANAN KAMU',
    title: 'Antar-jemput kuliah, harganya ramah di kantong anak kos.',
    body: 'Berangkat ke kelas atau pulang ke kos, kamu tinggal pesan. '
        'Kami yang antar.',
  ),
  _SlideData(
    tag: 'SATU KAMPUS, BANYAK KEBUTUHAN',
    title: 'Satu aplikasi untuk semua kebutuhan kampus.',
    body: 'Antar Orang, Antar Makanan, Antar Barang. '
        'Apa pun kebutuhan kamu, KOMah siap bantu.',
  ),
  _SlideData(
    banner: 'Driver kamu sedang menuju lokasi jemput.',
    title: 'Pantau pesanan secara real-time.',
    body: 'Lihat posisi driver dan kabar pesanan kamu, dari dijemput '
        'sampai tiba. Jadi, kamu nggak perlu tebak-tebakan.',
  ),
];

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _index = 0;
  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // [NAVIGATION] Ke login.
  void _goToLogin() => Navigator.pushNamed(context, AppRoutes.login);

  void _next() {
    if (_isLast) {
      _goToLogin();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgTint,
      body: SafeArea(
        child: Column(
          children: [
            // ── Lewati ──
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 12, 0),
                child: TextButton(
                  onPressed: _goToLogin,
                  child: Text('Lewati',
                      style: AppTextStyles.fieldLabel
                          .copyWith(fontWeight: FontWeight.w700)),
                ),
              ),
            ),

            // ── Slide ──
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => _OnboardSlide(data: _slides[i]),
              ),
            ),

            // ── Indikator ──
            _Dots(current: _index, count: _slides.length),
            const SizedBox(height: 24),

            // ── Tombol ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: PrimaryButton(
                text: _isLast ? 'Mulai Sekarang' : 'Lanjutkan',
                icon: Icons.arrow_forward_rounded,
                onPressed: _next,
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}

class _OnboardSlide extends StatelessWidget {
  const _OnboardSlide({required this.data});
  final _SlideData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: Image.asset(
                'assets/images/mitra_kampus.png',
                height: 260,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  width: 200,
                  height: 200,
                  decoration: const BoxDecoration(
                      color: AppColors.peach, shape: BoxShape.circle),
                  child: const Icon(Icons.two_wheeler,
                      size: 80, color: AppColors.purple),
                ),
              ),
            ),
          ),
          if (data.tag != null)
            Text(data.tag!,
                textAlign: TextAlign.center,
                style: AppTextStyles.detailLabel.copyWith(
                    color: AppColors.purple, fontWeight: FontWeight.w500)),
          if (data.banner != null) InfoBanner(text: data.banner!),
          const SizedBox(height: 22),
          Text(data.title,
              textAlign: TextAlign.center,
              style: AppTextStyles.screenTitle
                  .copyWith(fontSize: 24, height: 1.35)),
          const SizedBox(height: 14),
          Text(data.body,
              textAlign: TextAlign.center,
              style: AppTextStyles.screenSubtitle
                  .copyWith(fontSize: 14, height: 1.6)),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.current, required this.count});
  final int current;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 22 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? AppColors.orange : AppColors.border,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}