import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Miktar rozeti (örn. "1 Litre", "250 g").
/// urgent: şeftali zemin + kırmızı yazı. Değilse açık yeşil zemin + koyu yeşil yazı.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, this.urgent = false});

  final String label;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: urgent ? AppColors.peach : AppColors.lightGreen,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: urgent ? AppColors.alertRed : AppColors.primaryGreen,
        ),
      ),
    );
  }
}