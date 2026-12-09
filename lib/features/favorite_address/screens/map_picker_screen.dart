import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/utils/location_helper.dart';
import 'package:latlong2/latlong.dart';

const String _kUserAgentPackageName = 'com.example.komah_project';
const LatLng _kUnandCenter = LatLng(-0.9142, 100.4590);

/// Pemilih lokasi interaktif berbasis FlutterMap.
/// Mengembalikan Map `{'address': String, 'latitude': double, 'longitude': double}`.
class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key});

  static const String routeName = '/map-picker';

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final MapController _map = MapController();
  final TextEditingController _search = TextEditingController();

  bool _mapReady = false;
  LatLng? _pendingMove;
  double? _pendingZoom;

  LatLng _center = _kUnandCenter;
  LatLng? _userPos;
  String? _address;
  LatLng? _addressPoint;
  bool _loading = false;
  bool _locating = false;
  bool _usedGps = false;
  bool _stale = true;
  bool _fallback = false;
  bool _searching = false;
  int _requestId = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _locateUser());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _map.dispose();
    super.dispose();
  }

  void _showSnack(
    String message, {
    bool isError = false,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: AppTextStyles.buttonPrimary.copyWith(fontSize: 13.0),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? AppColors.red : AppColors.textTitle,
          action: actionLabel == null
              ? null
              : SnackBarAction(
                  label: actionLabel,
                  textColor: AppColors.white,
                  onPressed: onAction ?? () {},
                ),
        ),
      );
  }

  void _onMapReady() {
    _mapReady = true;
    final pending = _pendingMove;
    if (pending != null) {
      _pendingMove = null;
      _map.move(pending, _pendingZoom ?? 16);
    }
    _scheduleReverse();
  }

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    _center = camera.center;
    if (hasGesture) {
      _usedGps = false;
    }
    _requestId++;
    if (!_stale) {
      _stale = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    _scheduleReverse();
  }

  void _scheduleReverse() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _reverse);
  }

  Future<void> _reverse() async {
    if (!mounted) return;
    final id = ++_requestId;
    final point = _center;
    setState(() => _loading = true);
    final res = await LocationHelper.reverse(point);
    if (!mounted || id != _requestId) return;
    setState(() {
      _address = res.address;
      _addressPoint = point;
      _fallback = res.isFallback;
      _loading = false;
      _stale = false;
    });
  }

  void _moveTo(LatLng point, {double? zoom}) {
    if (!_mapReady) {
      _pendingMove = point;
      _pendingZoom = zoom;
      return;
    }
    _map.move(point, zoom ?? _map.camera.zoom);
  }

  Future<void> _locateUser() async {
    if (_locating) return;
    setState(() => _locating = true);
    final res = await LocationHelper.getCurrentPosition();
    if (!mounted) return;
    setState(() => _locating = false);
    switch (res.status) {
      case LocationStatus.ok:
        final pos = res.position!;
        setState(() {
          _userPos = pos;
          _usedGps = true;
        });
        _moveTo(pos, zoom: res.isApproximate ? 16 : 17);
      case LocationStatus.serviceDisabled:
        _showSnack(
          'GPS belum aktif. Aktifkan lokasi untuk memakai posisi kamu.',
          actionLabel: kIsWeb ? null : 'Buka Pengaturan',
          onAction: kIsWeb ? null : LocationHelper.openLocationSettings,
        );
      case LocationStatus.denied:
        _showSnack('Izin lokasi ditolak. Peta tetap menampilkan area UNAND.');
      case LocationStatus.deniedForever:
        _showSnack(
          'Izin lokasi ditolak permanen. Aktifkan lewat pengaturan.',
          actionLabel: kIsWeb ? null : 'Buka Pengaturan',
          onAction: kIsWeb ? null : LocationHelper.openAppSettings,
        );
      case LocationStatus.error:
        _showSnack('Gagal mengambil lokasi terkini. Pastikan internet atau GPS aktif.', isError: true);
    }
  }

  Future<void> _searchPlace() async {
    final query = _search.text.trim();
    if (query.isEmpty || _searching) return;
    FocusScope.of(context).unfocus();
    setState(() => _searching = true);
    final res = await LocationHelper.search(query);
    if (!mounted) return;
    setState(() => _searching = false);
    if (res.position != null) {
      _usedGps = false;
      _moveTo(res.position!, zoom: 17);
    } else if (res.networkError) {
      _showSnack(
        'Gagal mencari tempat. Periksa koneksi internet kamu.',
        isError: true,
      );
    } else {
      _showSnack('Tempat tidak ditemukan.');
    }
  }

  void _confirmSelection() {
    final point = _addressPoint;
    final address = _address;
    if (point == null || address == null) return;
    Navigator.of(context).pop({
      'address': address,
      'latitude': point.latitude,
      'longitude': point.longitude,
      'source': _usedGps ? 'gps' : 'map_pin',
    });
  }

  @override
  Widget build(BuildContext context) {
    final canSelect = !_loading && !_stale && _address != null;
    return Scaffold(
      backgroundColor: AppColors.white,
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: _kUnandCenter,
                    initialZoom: 16,
                    minZoom: 3,
                    maxZoom: 19,
                    onMapReady: _onMapReady,
                    onPositionChanged: _onPositionChanged,
                    onTap: (_, point) {
                      _usedGps = false;
                      _moveTo(point);
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: _kUserAgentPackageName,
                      maxZoom: 19,
                    ),
                    if (_userPos != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _userPos!,
                            width: AppSizes.iconLg,
                            height: AppSizes.iconLg,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.purpleMid,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.white,
                                  width: AppSpacing.borderBadge,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    SimpleAttributionLayer.singleLink(
                      alignment: Alignment.bottomLeft,
                      text: 'OpenStreetMap contributors',
                    ),
                  ],
                ),
                const IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: AppSizes.dialogIconCircle),
                      child: Icon(
                        Icons.location_on_rounded,
                        size: AppSizes.dialogIconCircle,
                        color: AppColors.coral,
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      AppSpacing.sm,
                      AppSpacing.md,
                      0,
                    ),
                    child: Row(
                      children: [
                        Material(
                          color: AppColors.white,
                          shape: const CircleBorder(),
                          elevation: AppSpacing.xs,
                          child: IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: AppColors.textTitle,
                              size: AppSizes.iconLg,
                            ),
                            tooltip: 'Kembali',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Material(
                            elevation: AppSpacing.xs,
                            borderRadius: BorderRadius.circular(AppRadius.input),
                            child: TextField(
                              controller: _search,
                              textInputAction: TextInputAction.search,
                              onSubmitted: (_) => _searchPlace(),
                              style: AppTextStyles.inputText,
                              decoration: InputDecoration(
                                hintText: 'Cari nama tempat',
                                hintStyle: AppTextStyles.inputHint,
                                filled: true,
                                fillColor: AppColors.white,
                                contentPadding: AppSpacing.inputPadding,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(AppRadius.input),
                                  borderSide: BorderSide.none,
                                ),
                                suffixIcon: _searching
                                    ? const Padding(
                                        padding: EdgeInsets.all(AppSpacing.md),
                                        child: SizedBox(
                                          width: AppSizes.iconSm,
                                          height: AppSizes.iconSm,
                                          child: CircularProgressIndicator(
                                            strokeWidth: AppSpacing.borderBadge,
                                            color: AppColors.coral,
                                          ),
                                        ),
                                      )
                                    : IconButton(
                                        icon: const Icon(
                                          Icons.search_rounded,
                                          color: AppColors.textTitle,
                                        ),
                                        onPressed: _searchPlace,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  right: AppSpacing.md,
                  bottom: AppSpacing.xxxl,
                  child: FloatingActionButton.extended(
                    heroTag: 'komah_lokasi_saya',
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.textTitle,
                    onPressed: _locating ? null : _locateUser,
                    icon: _locating
                        ? const SizedBox(
                            width: AppSizes.iconSm,
                            height: AppSizes.iconSm,
                            child: CircularProgressIndicator(
                              strokeWidth: AppSpacing.borderBadge,
                              color: AppColors.coral,
                            ),
                          )
                        : const Icon(Icons.my_location_rounded),
                    label: Text(
                      _locating ? 'Mencari...' : 'Lokasi Saya',
                      style: AppTextStyles.fieldLabel,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: AppSpacing.screenPadding,
            decoration: const BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppRadius.contentTop),
              ),
              border: Border(
                top: BorderSide(
                  color: AppColors.border,
                  width: AppSpacing.borderThin,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Lokasi dipilih', style: AppTextStyles.cardTitle),
                      const SizedBox(width: AppSpacing.sm),
                      if (_loading || _stale)
                        const SizedBox(
                          width: AppSpacing.mlg,
                          height: AppSpacing.mlg,
                          child: CircularProgressIndicator(
                            strokeWidth: AppSpacing.borderBadge,
                            color: AppColors.coral,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _address ?? 'Memuat alamat...',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMuted,
                  ),
                  if (_fallback)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Text(
                        'Alamat tidak ditemukan, memakai koordinat.',
                        style: AppTextStyles.summaryLabel.copyWith(
                          color: AppColors.purpleMid,
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  GradientButton(
                    text: 'Pilih Lokasi Ini',
                    enabled: canSelect,
                    onTap: _confirmSelection,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
