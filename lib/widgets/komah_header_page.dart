import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Kerangka layar KOMah: header ungu + lembar putih.
/// [step]/[totalSteps] menampilkan stepper pill dan teks "x dari N".
class KomahHeaderPage extends StatelessWidget {
  const KomahHeaderPage({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.step,
    this.totalSteps = 3,
    this.onBack,
    this.showBack = true,
    this.trailing,
    this.bottom,
    this.bottomNav,
  });

  final String title;
  final String? subtitle;
  final int? step;
  final int totalSteps;
  final VoidCallback? onBack;
  final bool showBack;
  final Widget? trailing; // ikon di kanan atas (Beranda)
  final Widget body; // isi yang bisa di-scroll
  final Widget? bottom; // tombol yang menempel di bawah lembar
  final Widget? bottomNav; // navigasi bawah di luar lembar

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.purple,
      bottomNavigationBar: bottomNav,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: Stack(
          children: [
            Positioned(
              top: -70,
              right: -50,
              child: _Circle(size: 200, alpha: 0.08),
            ),
            Positioned(
              top: 90,
              left: -70,
              child: _Circle(size: 190, alpha: 0.06),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // ── Header ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 12, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (showBack)
                              IconButton(
                                icon: const Icon(Icons.arrow_back,
                                    color: AppColors.white),
                                onPressed:
                                    onBack ?? () => Navigator.maybePop(context),
                              )
                            else
                              const SizedBox(width: 12, height: 48),
                            if (step != null) ...[
                              Expanded(
                                  child: StepPills(
                                      current: step!, total: totalSteps)),
                              const SizedBox(width: 12),
                              Text('$step dari $totalSteps',
                                  style: AppTextStyles.headerSubtitle
                                      .copyWith(fontSize: 12)),
                              const SizedBox(width: 8),
                            ] else
                              const Spacer(),
                            if (trailing != null) trailing!,
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 12, top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: AppTextStyles.headerTitle),
                              if (subtitle != null) ...[
                                const SizedBox(height: 6),
                                Text(subtitle!,
                                    style: AppTextStyles.headerSubtitle),
                              ],
                            ],
                          ),
                        ),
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
                      child: SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 24, 20, 16),
                                child: body,
                              ),
                            ),
                            if (bottom != null)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 4, 20, 16),
                                child: bottom,
                              ),
                          ],
                        ),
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

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.alpha});
  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: alpha),
        ),
      );
}

/// Indikator langkah berbentuk pill. Langkah <= current berwarna oranye.
class StepPills extends StatelessWidget {
  const StepPills({super.key, required this.current, required this.total});
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= total; i++) ...[
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= current
                    ? AppColors.orange
                    : Colors.white.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (i < total) const SizedBox(width: 6),
        ],
      ],
    );
  }
}