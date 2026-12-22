import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Ana sayfadaki özet kartı (Toplam ürün, Tüketilmeli, Alışveriş listesi).
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.urgent = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;

  /// true ise şeftali zemin ve kırmızı vurgu kullanılır.
  final bool urgent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = urgent ? AppColors.alertRed : AppColors.textPrimary;

    return Card(
      color: urgent ? AppColors.peach : AppColors.white,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}