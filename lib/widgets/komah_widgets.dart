import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:komah_project/models/favorite_address.dart';
import 'package:komah_project/theme/app_colors.dart';
import 'package:komah_project/theme/app_text_styles.dart';

/// Ikon sesuai label alamat.
IconData iconForLabel(String? label) {
  switch (label) {
    case 'Kos':
    case 'Rumah':
      return Icons.home_rounded;
    case 'Kampus':
      return Icons.school_rounded;
    case 'Kantin':
      return Icons.restaurant_rounded;
    default:
      return Icons.location_on_rounded;
  }
}

/// Feedback singkat berupa SnackBar.
void showAppSnack(
  BuildContext context,
  String message, {
  bool isError = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: AppTextStyles.km(size: 13, color: Colors.white)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.red.shade600 : AppColors.kmNavy,
        action: actionLabel == null
            ? null
            : SnackBarAction(label: actionLabel, textColor: Colors.white, onPressed: onAction ?? () {}),
      ),
    );
}

/// Shell halaman KOMah dengan header gradasi ungu dan sheet putih melengkung.
class KomahHeaderScaffold extends StatelessWidget {
  const KomahHeaderScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.body,
    this.onBack,
    this.currentStep,
    this.totalSteps,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset = true,
  });

  final String title;
  final String subtitle;
  final Widget body;
  final VoidCallback? onBack;
  final int? currentStep;
  final int? totalSteps;
  final Widget? bottomNavigationBar;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final hasSteps = currentStep != null && totalSteps != null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        bottomNavigationBar: bottomNavigationBar,
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.kmHeaderGradient),
          child: Stack(
            children: [
              // Lingkaran dekoratif halus pada area header ungu.
              Positioned(
                top: -28,
                right: -24,
                child: IgnorePointer(
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 64,
                right: 36,
                child: IgnorePointer(
                  child: Container(
                    width: 190,
                    height: 190,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
                                onPressed: onBack ??
                                    () {
                                      final nav = Navigator.of(context);
                                      if (nav.canPop()) nav.pop();
                                    },
                              ),
                              if (hasSteps) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Row(
                                    children: [
                                      for (var i = 1; i <= totalSteps!; i++) ...[
                                        if (i > 1) const SizedBox(width: 6),
                                        Expanded(
                                          child: Container(
                                            height: 3.5,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(2),
                                              color: i <= currentStep!
                                                  ? Colors.white
                                                  : Colors.white.withValues(alpha: 0.35),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '$currentStep dari $totalSteps',
                                  style: AppTextStyles.km(
                                    size: 11.5,
                                    weight: FontWeight.w500,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ] else ...[
                                const Spacer(),
                                Text(
                                  'KOMah',
                                  style: AppTextStyles.km(
                                    size: 13.5,
                                    weight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: AppTextStyles.km(
                                    size: 22,
                                    weight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  subtitle,
                                  style: AppTextStyles.km(
                                    size: 12.5,
                                    height: 1.4,
                                    color: Colors.white.withValues(alpha: 0.88),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                        child: body,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu alamat datar dengan border halus dan menu aksi titik tiga.
class AddressCard extends StatelessWidget {
  const AddressCard({
    super.key,
    required this.address,
    this.onMorePressed,
  });

  final FavoriteAddress address;
  final VoidCallback? onMorePressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.kmBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.kmPeachBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.location_on_outlined,
              color: AppColors.kmPinPurple,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  address.label,
                  style: AppTextStyles.km(
                    size: 14.5,
                    weight: FontWeight.w700,
                    color: AppColors.kmInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  address.fullAddress,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.km(size: 12, color: AppColors.kmGrey),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onMorePressed,
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.kmGrey, size: 20),
            visualDensity: VisualDensity.compact,
            tooltip: 'Menu alamat',
          ),
        ],
      ),
    );
  }
}

class InfoBox extends StatelessWidget {
  const InfoBox({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.kmLavenderBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: AppColors.kmLavenderFg,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.km(
                size: 12,
                height: 1.4,
                color: AppColors.kmInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cincin loading oranye pada track peach lembut.
class KomahLoadingRing extends StatelessWidget {
  const KomahLoadingRing({super.key, this.size = 52});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CircularProgressIndicator(
        strokeWidth: 4.5,
        strokeCap: StrokeCap.round,
        backgroundColor: AppColors.kmSpinnerTrack,
        valueColor: AlwaysStoppedAnimation<Color>(AppColors.kmSpinnerArc),
      ),
    );
  }
}

/// Lingkaran peach lembut dengan ikon pin ungu dan badge centang opsional.
class PeachPinCircle extends StatelessWidget {
  const PeachPinCircle({
    super.key,
    this.size = 96,
    this.showCheckBadge = false,
  });

  final double size;
  final bool showCheckBadge;

  @override
  Widget build(BuildContext context) {
    final badgeSize = size * 0.28;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              color: AppColors.kmPeachBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.location_on_outlined,
              size: size * 0.36,
              color: AppColors.kmPinPurple,
            ),
          ),
          if (showCheckBadge)
            Positioned(
              right: 2,
              bottom: 2,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  color: AppColors.kmSuccessBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: badgeSize * 0.62,
                  color: AppColors.kmSuccessFg,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Navigasi bawah empat tab. Tab selain Profil membuka PlaceholderScreen.
class BottomNavBar extends StatelessWidget {
  const BottomNavBar({super.key, this.currentIndex = 3});
  final int currentIndex;

  static const _tabs = [
    (Icons.home_outlined, 'Beranda'),
    (Icons.assignment_outlined, 'Pesanan'),
    (Icons.chat_bubble_outline_rounded, 'Chat'),
    (Icons.person_outline_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.kmBorder)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () {
                      if (i == currentIndex) return;
                      Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => PlaceholderScreen(title: _tabs[i].$2),
                      ));
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _tabs[i].$1,
                          size: 22,
                          color: i == currentIndex ? AppColors.kmLavenderFg : AppColors.kmGrey,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _tabs[i].$2,
                          style: AppTextStyles.km(
                            size: 11,
                            weight: i == currentIndex ? FontWeight.w700 : FontWeight.w500,
                            color: i == currentIndex ? AppColors.kmLavenderFg : AppColors.kmGrey,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == currentIndex ? AppColors.kmCoral : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Indikator langkah: [step] segmen terisi (1..total); [full] mengisi semua.
class StepProgressBar extends StatelessWidget {
  const StepProgressBar({super.key, required this.step, this.total = 4, this.full = false});
  final int step;
  final int total;
  final bool full;

  @override
  Widget build(BuildContext context) {
    final filled = full ? total : step;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= total; i++)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            width: (i == filled || full) ? 26 : 8,
            height: 6,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              gradient: i <= filled
                  ? const LinearGradient(colors: [AppColors.kmCoral, AppColors.kmOrange])
                  : null,
              color: i <= filled ? null : AppColors.kmNavy.withValues(alpha: 0.12),
            ),
          ),
      ],
    );
  }
}

/// Ilustrasi pin dari ikon Flutter (tanpa gambar eksternal).
class PinIllustration extends StatelessWidget {
  const PinIllustration({super.key, this.size = 120, this.showBadge = false});
  final double size;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 0.86,
            height: size * 0.86,
            decoration: BoxDecoration(color: AppColors.kmCoral.withValues(alpha: 0.10), shape: BoxShape.circle),
          ),
          Positioned(
              left: size * 0.04,
              bottom: size * 0.16,
              child: Icon(Icons.home_work_rounded, size: size * 0.26, color: AppColors.kmOrange)),
          Positioned(
              right: size * 0.04,
              bottom: size * 0.16,
              child: Icon(Icons.apartment_rounded,
                  size: size * 0.28, color: AppColors.kmLavenderText.withValues(alpha: 0.6))),
          Icon(Icons.location_on_rounded, size: size * 0.6, color: AppColors.kmCoral),
          if (showBadge)
            Positioned(
              top: size * 0.2,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(Icons.check_rounded, size: size * 0.2, color: AppColors.kmCoral),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tombol kembali yang aman jika tidak ada halaman sebelumnya.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back_rounded, color: AppColors.kmNavy),
      onPressed: onPressed ??
          () {
            final nav = Navigator.of(context);
            if (nav.canPop()) nav.pop();
          },
    );
  }
}

class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const AppBackButton(),
        title: Text(title, style: AppTextStyles.km(size: 18, weight: FontWeight.w700, color: AppColors.kmInk)),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Halaman $title belum tersedia.',
              textAlign: TextAlign.center, style: AppTextStyles.km(color: AppColors.kmGrey)),
        ),
      ),
    );
  }
}
