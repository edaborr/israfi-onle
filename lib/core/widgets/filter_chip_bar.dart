import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Yatay kaydırılan filtre etiketleri (Tümü, Yaklaşan, Tarihi geçti...).
class FilterChipBar extends StatelessWidget {
  const FilterChipBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(labels[i]),
                selected: selectedIndex == i,
                onSelected: (_) => onSelected(i),
                labelStyle: TextStyle(
                  fontSize: 13,
                  color: selectedIndex == i
                      ? AppColors.white
                      : AppColors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}