import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../../../widgets/komah_inputs.dart';
import '../../../widgets/primary_button.dart';
import '../models/complaint.dart';
import '../models/m5_order_info.dart';
import '../providers/complaint_provider.dart';
import '../widgets/m5_widgets.dart';
import 'complaint_success_screen.dart';

/// Layar M5.11, M5.12, & M5.13 — Form Ajukan Komplain (tanpa foto & tanpa kamera).
/// Terintegrasi penuh dengan daftar pesanan & driver terpilih dari Modul 1 & Modul 3.
class ComplaintFormScreen extends StatefulWidget {
  const ComplaintFormScreen({
    super.key,
    this.args,
  });

  static const String routeName = '/ajukan-komplain';

  final ComplaintFormArgs? args;

  @override
  State<ComplaintFormScreen> createState() => _ComplaintFormScreenState();
}

class _ComplaintFormScreenState extends State<ComplaintFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _descController = TextEditingController();
  String? _selectedCategory;
  bool _showCategoryError = false;
  String? _serverError;

  List<M5OrderInfo> _orders = [];
  String _orderId = '#KM-02418';
  String _driverName = 'Budi';
  String _routeLabel = 'Gerbang UNAND → Perpustakaan Pusat';
  String _dateLabel = '24 Mei 2025';
  String? _vehicleInfo;

  @override
  void initState() {
    super.initState();
    final a = widget.args;
    if (a?.orderId != null && a!.orderId!.trim().isNotEmpty) {
      _orderId = a.orderId!;
    }
    if (a?.driverName != null && a!.driverName!.trim().isNotEmpty) {
      _driverName = a.driverName!;
    }
    if (a?.routeLabel != null && a!.routeLabel!.trim().isNotEmpty) {
      _routeLabel = a.routeLabel!;
    }
    if (a?.dateLabel != null && a!.dateLabel!.trim().isNotEmpty) {
      _dateLabel = a.dateLabel!;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final list =
          await context.read<ComplaintProvider>().fetchEligibleOrders();
      if (!mounted) return;
      M5OrderInfo? match;
      if (widget.args?.orderId != null) {
        for (final o in list) {
          if (o.id == widget.args!.orderId) {
            match = o;
            break;
          }
        }
      }
      match ??= list.isNotEmpty ? list.first : null;

      setState(() {
        _orders = list;
        if (match != null && widget.args?.orderId == null) {
          _applyPickedOrder(match);
        } else if (match != null) {
          _vehicleInfo = match.driverVehicle;
          if (widget.args?.driverName == null) {
            _driverName = match.driverName;
          }
        }
      });
    });
  }

  void _applyPickedOrder(M5OrderInfo order) {
    _orderId = order.id;
    _driverName = order.driverName;
    _routeLabel = order.routeLabel;
    _dateLabel = order.formattedDateLabel;
    _vehicleInfo = order.driverVehicle;
  }

  Future<void> _pickOrder() async {
    if (_orders.length <= 1) return;
    final picked = await showModalBottomSheet<M5OrderInfo>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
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
                Text(
                  'Pilih pesanan yang dikomplain',
                  style: AppTextStyles.cardTitle,
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final item = _orders[index];
                      final isSelected = item.id == _orderId;
                      return InkWell(
                        onTap: () => Navigator.pop(sheetCtx, item),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.infoBg : AppColors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.purple
                                  : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              M5DriverAvatar(
                                size: 42,
                                driverName: item.driverName,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.id}  ·  Driver: ${item.driverName}',
                                      style: AppTextStyles.fieldLabel.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      item.routeLabel,
                                      style: AppTextStyles.detailLabel,
                                    ),
                                    Text(
                                      item.formattedDateLabel,
                                      style: AppTextStyles.detailLabel,
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.purple,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() => _applyPickedOrder(picked));
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverError = null);

    final categoryMissing =
        _selectedCategory == null || _selectedCategory!.trim().isEmpty;
    setState(() => _showCategoryError = categoryMissing);

    final formValid = _formKey.currentState?.validate() ?? false;
    if (categoryMissing || !formValid) return;

    final result = await context.read<ComplaintProvider>().addComplaint(
          orderId: _orderId,
          driverName: _driverName,
          routeLabel: _routeLabel,
          dateLabel: _dateLabel,
          category: _selectedCategory!,
          description: _descController.text,
        );

    if (!mounted) return;
    if (result.error != null) {
      setState(() => _serverError = result.error);
      return;
    }

    Navigator.pushReplacementNamed(
      context,
      ComplaintSuccessScreen.routeName,
      arguments: result.item?.complaintNumber ?? '#KP-00521',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context.watch<ComplaintProvider>().isSubmitting;
    const cats = ComplaintProvider.categoryOptions;

    return KomahHeaderPage(
      title: 'Ajukan Komplain',
      subtitle: 'Ceritakan kendala perjalananmu',
      trailing: const M5BrandTrailing(),
      bottom: PrimaryButton(
        text: 'Kirim Komplain',
        isLoading: isSubmitting,
        onPressed: _submit,
      ),
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            M5OrderSummaryCard(
              orderId: _orderId,
              dateLabel: _dateLabel,
              routeLabel: _routeLabel,
              driverName: _driverName,
              vehicleInfo: _vehicleInfo,
              onTapChange: _orders.length > 1 ? _pickOrder : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kategori komplain',
                    style: AppTextStyles.cardTitle,
                  ),
                ),
                if (_showCategoryError)
                  Text(
                    'Pilih kategori komplain',
                    style: AppTextStyles.errorText.copyWith(
                      fontSize: 11,
                      color: M5Colors.deleteTextRed,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: M5SelectableChip(
                    label: cats[0],
                    selected: _selectedCategory == cats[0],
                    height: 48,
                    fontSize: 12,
                    onTap: () => setState(() {
                      _selectedCategory = cats[0];
                      _showCategoryError = false;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: M5SelectableChip(
                    label: cats[1],
                    selected: _selectedCategory == cats[1],
                    height: 48,
                    fontSize: 12,
                    onTap: () => setState(() {
                      _selectedCategory = cats[1];
                      _showCategoryError = false;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: M5SelectableChip(
                    label: cats[2],
                    selected: _selectedCategory == cats[2],
                    height: 48,
                    fontSize: 12,
                    onTap: () => setState(() {
                      _selectedCategory = cats[2];
                      _showCategoryError = false;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: M5SelectableChip(
                    label: cats[3],
                    selected: _selectedCategory == cats[3],
                    height: 48,
                    fontSize: 12,
                    onTap: () => setState(() {
                      _selectedCategory = cats[3];
                      _showCategoryError = false;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: M5SelectableChip(
                    label: cats[4],
                    selected: _selectedCategory == cats[4],
                    height: 48,
                    fontSize: 12,
                    onTap: () => setState(() {
                      _selectedCategory = cats[4];
                      _showCategoryError = false;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(child: SizedBox.shrink()),
              ],
            ),
            const SizedBox(height: 16),
            const FieldLabel('Deskripsi', required: true),
            KomahTextField(
              controller: _descController,
              hint: 'Ceritakan apa yang terjadi…',
              maxLines: 4,
              maxLength: 500,
              validator: (val) {
                if ((val ?? '').trim().isEmpty) {
                  return 'Deskripsi wajib diisi.';
                }
                return null;
              },
            ),
            if (_serverError != null) ...[
              const SizedBox(height: 8),
              Text(_serverError!, style: AppTextStyles.errorText),
            ],
          ],
        ),
      ),
    );
  }
}
