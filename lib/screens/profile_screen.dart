import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/komah_header_page.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _loadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _refreshProfile();
  }

  Future<void> _refreshProfile() async {
    try {
      await AuthRepository.instance.fetchProfile();
      if (mounted) setState(() {});
    } catch (_) {
    }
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

  Future<void> _pickAndSavePhoto(ImageSource source) async {
    final user = AuthRepository.instance.currentUser;
    if (user == null) {
      _snack('Silakan login untuk memperbarui foto profil.');
      return;
    }
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 600,
        imageQuality: 75,
        preferredCameraDevice: CameraDevice.front,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      final encoded = base64Encode(bytes);
      setState(() => _loadingPhoto = true);
      await AuthRepository.instance.updateProfile(
        name: user.name,
        nim: user.nim.isNotEmpty ? user.nim : '2311521001',
        email: user.email.isNotEmpty ? user.email : 'mahasiswa@komah.com',
        phone: user.phone.isNotEmpty ? user.phone : '081234567890',
        photoBase64: encoded,
        includePhoto: true,
      );
      if (!mounted) return;
      setState(() => _loadingPhoto = false);
      _snack('Foto profil berhasil diperbarui.');
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _loadingPhoto = false);
      _snack(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPhoto = false);
      _snack('Gagal mengambil foto profil.');
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Ubah Foto Profil', style: AppTextStyles.cardTitle),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.peach,
                  child: Icon(Icons.camera_alt_outlined, color: AppColors.purple),
                ),
                title: Text('Ambil Foto via Kamera', style: AppTextStyles.fieldLabel),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickAndSavePhoto(ImageSource.camera);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.infoBg,
                  child: Icon(Icons.photo_library_outlined, color: AppColors.purple),
                ),
                title: Text('Pilih dari Galeri', style: AppTextStyles.fieldLabel),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickAndSavePhoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openAndRefresh(String route) async {
    await Navigator.pushNamed(context, route);
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk kembali untuk melanjutkan pemesanan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorRed),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    AuthRepository.instance.logout();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (r) => false);
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'KM';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final UserModel? user = AuthRepository.instance.currentUser;
    final photoBytes = user?.photoBytes;
    final displayName = user?.name.isNotEmpty == true ? user!.name : 'Mahasiswa KOMah';
    final displayNim = user?.nim.isNotEmpty == true ? user!.nim : 'Belum diatur';
    final displayEmail = user?.email.isNotEmpty == true
        ? user!.email
        : (user?.identifier.contains('@') == true ? user!.identifier : 'Belum diatur');
    final displayPhone = user?.phone.isNotEmpty == true
        ? user!.phone
        : (user?.identifier.contains('@') == false ? user!.identifier : 'Belum diatur');

    return KomahHeaderPage(
      title: 'Profil',
      subtitle: 'Kelola akun dan preferensi KOMah kamu.',
      showBack: false,
      bottomNav: const AppBottomNav(current: 3),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _loadingPhoto ? null : _showPhotoOptions,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: const BoxDecoration(
                          color: AppColors.peach,
                          shape: BoxShape.circle,
                        ),
                        child: _loadingPhoto
                            ? const Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.orange,
                                ),
                              )
                            : photoBytes != null
                                ? ClipOval(
                                    child: Image.memory(
                                      photoBytes,
                                      width: 72,
                                      height: 72,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : Center(
                                    child: Text(
                                      _initials(displayName),
                                      style: AppTextStyles.sectionTitle.copyWith(
                                        color: AppColors.purple,
                                        fontSize: 22,
                                      ),
                                    ),
                                  ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.orange,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 14,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(displayName, style: AppTextStyles.cardTitle),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.infoBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'NIM: $displayNim',
                          style: AppTextStyles.detailLabel.copyWith(
                            color: AppColors.purple,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        displayEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.detailLabel,
                      ),
                      Text(
                        displayPhone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.detailLabel,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text('Akun & Keamanan', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 10),
          _ProfileMenuCard(
            children: [
              _ProfileMenuTile(
                icon: Icons.person_outline_rounded,
                title: 'Kelola Profil Dasar',
                subtitle: 'Ubah foto kamera, nama, NIM, email & no. HP',
                onTap: () => _openAndRefresh(AppRoutes.editProfile),
              ),
              const Divider(height: 1, color: AppColors.border),
              _ProfileMenuTile(
                icon: Icons.lock_outline_rounded,
                title: 'Ubah Kata Sandi',
                subtitle: 'Perbarui kata sandi akun kamu',
                onTap: () => _openAndRefresh(AppRoutes.changePassword),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text('Fitur & Layanan', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 10),
          _ProfileMenuCard(
            children: [
              _ProfileMenuTile(
                icon: Icons.bookmark_border_rounded,
                title: 'Alamat Favorit',
                subtitle: 'Kelola lokasi yang sering dituju',
                onTap: () => _openAndRefresh(AppRoutes.favoriteAddresses),
              ),
              const Divider(height: 1, color: AppColors.border),
              _ProfileMenuTile(
                icon: Icons.explore_outlined,
                title: 'Titik Populer Kampus',
                subtitle: 'Lihat dan pilih area kampus UNAND',
                onTap: () => _openAndRefresh(AppRoutes.campusSpots),
              ),
              const Divider(height: 1, color: AppColors.border),
              _ProfileMenuTile(
                icon: Icons.notifications_none_rounded,
                title: 'Notifikasi',
                subtitle: 'Riwayat kabar pesanan & estimasi tarif',
                onTap: () => _openAndRefresh(AppRoutes.notifications),
              ),
              const Divider(height: 1, color: AppColors.border),
              _ProfileMenuTile(
                icon: Icons.support_agent_outlined,
                title: 'Pusat Bantuan & Komplain',
                subtitle: 'Ulasan, komplain, dan kontak darurat',
                onTap: () => _openAndRefresh(AppRoutes.helpCenter),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _confirmLogout,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text(
                'Keluar dari Akun',
                style: AppTextStyles.fieldLabel.copyWith(
                  color: AppColors.errorRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.errorRed,
                side: const BorderSide(color: AppColors.errorRed),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuCard extends StatelessWidget {
  const _ProfileMenuCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.peach,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 22, color: AppColors.purple),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.fieldLabel.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTextStyles.detailLabel),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.gray,
            ),
          ],
        ),
      ),
    );
  }
}
