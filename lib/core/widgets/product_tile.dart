import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Stok listesindeki ürün satırı: fotoğraf, ad, miktar, tarih ve durum noktası.
class ProductTile extends StatelessWidget {
  const ProductTile({
    super.key,
    required this.name,
    required this.quantityText,
    this.dateText,
    this.statusColor,
    this.imageUrl,
    this.icon = Icons.inventory_2_outlined,
    this.onTap,
  });

  final String name;
  final String quantityText;
  final String? dateText;

  /// Tarih yanındaki nokta rengi (kırmızı, turuncu, yeşil).
  final Color? statusColor;

  /// Fotoğraf adresi yoksa veya yüklenemezse ikon gösterilir.
  final String? imageUrl;
  final IconData icon;
  final VoidCallback? onTap;

  Widget _leading() {
    final fallback = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: AppColors.primaryGreen),
    );

    final url = imageUrl;
    if (url == null || url.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _leading(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      quantityText,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (dateText != null) ...[
                if (statusColor != null) ...[
                  Icon(Icons.circle, size: 8, color: statusColor),
                  const SizedBox(width: 6),
                ],
                Text(dateText!, style: const TextStyle(fontSize: 13)),
              ],
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}