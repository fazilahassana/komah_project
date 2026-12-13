import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/api_config.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../../../widgets/primary_button.dart';
import '../../../widgets/state_views.dart';
import '../../order_tracking/providers/order_provider.dart';
import '../models/emergency_contact.dart';
import '../models/m5_order_info.dart';
import '../providers/emergency_contact_provider.dart';
import '../widgets/m5_widgets.dart';
import 'emergency_contact_form_screen.dart';

/// Layar M5.23, M5.24, & M5.25 — Bagikan Perjalanan Aktif lewat WhatsApp atau SMS (tanpa GPS).
class ShareTripScreen extends StatefulWidget {
  const ShareTripScreen({
    super.key,
    this.initialTrip,
  });

  static const String routeName = '/bagikan-perjalanan';

  final M5OrderInfo? initialTrip;

  @override
  State<ShareTripScreen> createState() => _ShareTripScreenState();
}

class _ShareTripScreenState extends State<ShareTripScreen> {
  M5OrderInfo? _activeTrip;
  bool _loadingTrip = false;
  int? _selectedContactId;

  @override
  void initState() {
    super.initState();
    _activeTrip = widget.initialTrip;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EmergencyContactProvider>().loadContacts();
      if (_activeTrip == null) {
        final tracked = context.read<OrderProvider>().selectedOrder;
        final trackedDriver = tracked?.driver;
        if (tracked != null && trackedDriver != null) {
          setState(() {
            _activeTrip = M5OrderInfo(
              id: tracked.id,
              type: tracked.type,
              dateRaw: tracked.formattedDate,
              pickup: tracked.pickup,
              destination: tracked.destination,
              status: 'inProgress',
              driverName: trackedDriver.name,
              driverVehicle: trackedDriver.vehicle,
              driverPlate: trackedDriver.plate,
            );
          });
        } else {
          _loadActiveTrip();
        }
      }
    });
  }

  Future<void> _loadActiveTrip() async {
    setState(() => _loadingTrip = true);
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/m5/user-orders').replace(
        queryParameters: {
          'userId': ApiConfig.currentUserId,
          'status': 'active',
        },
      );
      final response =
          await http.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as List<dynamic>;
        if (decoded.isNotEmpty) {
          _activeTrip =
              M5OrderInfo.fromJson(decoded.first as Map<String, dynamic>);
        }
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() {
          _activeTrip ??= const M5OrderInfo(
            id: '#KM-02418',
            type: 'Antar orang',
            dateRaw: '2025-05-24',
            pickup: 'Gerbang UNAND, Limau Manis',
            destination: 'Perpustakaan Pusat UNAND',
            status: 'inProgress',
            driverName: 'Budi',
            driverVehicle: 'Honda BeAT',
            driverPlate: 'BA 2418 XX',
          );
          _loadingTrip = false;
        });
      }
    }
  }

  M5OrderInfo get _trip =>
      _activeTrip ??
      const M5OrderInfo(
        id: '#KM-02418',
        type: 'Antar orang',
        dateRaw: '2025-05-24',
        pickup: 'Gerbang UNAND, Limau Manis',
        destination: 'Perpustakaan Pusat UNAND',
        status: 'inProgress',
        driverName: 'Budi',
        driverVehicle: 'Honda BeAT',
        driverPlate: 'BA 2418 XX',
      );

  String get _shareMessage =>
      'Aku sedang dalam perjalanan dengan KOMAh dari ${_trip.shortPickup} ke ${_trip.shortDestination}. Driver: ${_trip.driverName}, ${_trip.driverVehicle} (${_trip.driverPlate}).';

  /// Ubah format nomor HP lokal (08xx / 0812-3450-2408) menjadi format internasional wa.me (628xx).
  String _formatWhatsAppPhone(String rawPhone) {
    var digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    }
    return digits;
  }

  /// Bersihkan tanda hubung/spasi untuk URI SMS.
  String _formatSmsPhone(String rawPhone) {
    return rawPhone.replaceAll(RegExp(r'[\s\-().]'), '');
  }

  Future<void> _sendViaWhatsApp(EmergencyContact contact) async {
    final waPhone = _formatWhatsAppPhone(contact.phone);
    final uri = Uri.parse(
      'https://wa.me/$waPhone?text=${Uri.encodeComponent(_shareMessage)}',
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      showM5Toast(
        context,
        launched
            ? 'Membuka WhatsApp untuk ${contact.name}.'
            : 'Simulasi: buka WhatsApp dengan pesan ini.',
      );
    } catch (_) {
      if (!mounted) return;
      showM5Toast(context, 'Simulasi: buka WhatsApp dengan pesan ini.');
    }
  }

  Future<void> _sendViaSms(EmergencyContact contact) async {
    final smsPhone = _formatSmsPhone(contact.phone);
    final uri = Uri.parse(
      'sms:$smsPhone?body=${Uri.encodeComponent(_shareMessage)}',
    );
    try {
      final launched = await launchUrl(uri);
      if (!mounted) return;
      showM5Toast(
        context,
        launched
            ? 'Membuka aplikasi SMS untuk ${contact.name}.'
            : 'Simulasi: buka SMS dengan pesan ini.',
      );
    } catch (_) {
      if (!mounted) return;
      showM5Toast(context, 'Simulasi: buka SMS dengan pesan ini.');
    }
  }

  Future<void> _openAddContact() async {
    final added = await Navigator.pushNamed(
      context,
      EmergencyContactFormScreen.routeName,
    );
    if (!mounted) return;
    if (added == true) {
      showM5Toast(context, 'Kontak darurat berhasil disimpan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final contactProvider = context.watch<EmergencyContactProvider>();
    final contacts = contactProvider.contacts;

    EmergencyContact? selectedContact;
    for (final c in contacts) {
      if (c.id == _selectedContactId) {
        selectedContact = c;
        break;
      }
    }

    final isEmptyContacts =
        !contactProvider.isLoading &&
        contactProvider.errorMessage == null &&
        contacts.isEmpty;

    return KomahHeaderPage(
      title: 'Bagikan Perjalanan',
      subtitle: 'Beri kabar ke kontak daruratmu',
      trailing: const M5BrandTrailing(),
      bottom: isEmptyContacts
          ? PrimaryButton(
              text: 'Tambah Kontak',
              onPressed: _openAddContact,
            )
          : (contactProvider.isLoading || contactProvider.errorMessage != null)
              ? null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    M5WhatsAppButton(
                      enabled: selectedContact != null,
                      onPressed: () {
                        if (selectedContact != null) {
                          _sendViaWhatsApp(selectedContact);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    M5SmsOutlineButton(
                      enabled: selectedContact != null,
                      onPressed: () {
                        if (selectedContact != null) {
                          _sendViaSms(selectedContact);
                        }
                      },
                    ),
                  ],
                ),
      body: _buildBody(contactProvider, selectedContact),
    );
  }

  Widget _buildBody(
    EmergencyContactProvider contactProvider,
    EmergencyContact? selectedContact,
  ) {
    if (_loadingTrip || contactProvider.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(message: 'Memuat data perjalanan & kontak...'),
      );
    }

    if (contactProvider.errorMessage != null) {
      return ErrorView(
        message: contactProvider.errorMessage!,
        onRetry: contactProvider.loadContacts,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ActiveTripCard(trip: _trip),
        const SizedBox(height: 16),
        if (contactProvider.contacts.isEmpty)
          const M5StateMessageCard(
            icon: Icons.verified_user_outlined,
            title: 'Belum ada kontak',
            subtitle:
                'Tambahkan kontak darurat sebelum memilih penerima pesan perjalanan.',
          )
        else ...[
          Text('Pilih kontak darurat', style: AppTextStyles.cardTitle),
          const SizedBox(height: 12),
          for (final contact in contactProvider.contacts) ...[
            _SelectableContactTile(
              contact: contact,
              selected: selectedContact?.id == contact.id,
              onTap: () {
                setState(() {
                  _selectedContactId = selectedContact?.id == contact.id
                      ? null
                      : contact.id;
                });
              },
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          // ── Kartu Pratinjau Pesan ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.infoBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pratinjau pesan',
                  style: AppTextStyles.cardTitle.copyWith(
                    color: AppColors.purple,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _shareMessage,
                  style: AppTextStyles.fieldLabel.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          if (selectedContact == null) ...[
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Pilih kontak untuk mengaktifkan tombol kirim.',
                textAlign: TextAlign.center,
                style: AppTextStyles.detailLabel,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _ActiveTripCard extends StatelessWidget {
  const _ActiveTripCard({required this.trip});

  final M5OrderInfo trip;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Perjalanan aktif', style: AppTextStyles.cardTitle),
              ),
              const M5StatusPill(label: 'Dalam perjalanan'),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.route_outlined,
                size: 20,
                color: AppColors.purple,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip.pickup,
                      style: AppTextStyles.fieldLabel.copyWith(
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      trip.destination,
                      style: AppTextStyles.fieldLabel.copyWith(
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          Row(
            children: [
              M5DriverAvatar(size: 40, driverName: trip.driverName),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip.driverName,
                      style: AppTextStyles.fieldLabel.copyWith(fontSize: 13),
                    ),
                    Text(
                      '${trip.driverVehicle}  ·  ${trip.driverPlate}',
                      style: AppTextStyles.detailLabel,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelectableContactTile extends StatelessWidget {
  const _SelectableContactTile({
    required this.contact,
    required this.selected,
    required this.onTap,
  });

  final EmergencyContact contact;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.infoBg : AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.purple),
          ),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.purple),
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: AppColors.purple,
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contact.name,
                      style: AppTextStyles.fieldLabel.copyWith(fontSize: 13),
                    ),
                    Text(
                      '${contact.relationship}  ·  ${contact.phone}',
                      style: AppTextStyles.detailLabel,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
