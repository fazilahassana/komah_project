import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'category_chip.dart';

/// Baris chip kategori yang dapat di-scroll horizontal (09b).
class CategoryChipRow extends StatelessWidget {
  const CategoryChipRow({
    super.key,
    required this.labels,
    required this.activeIndex,
    required this.onSelect,
  });

  final List<String> labels;
  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            CategoryChip(
              label: labels[i],
              isActive: i == activeIndex,
              onTap: () => onSelect(i),
            ),
          ],
        ],
      ),
    );
  }
}
