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
    final style = _styleFor(name);
    final fallback = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(style.icon, color: style.foreground, size: 26),
    );

    final url = imageUrl;
    if (url == null || url.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.network(
        url,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      ),
    );
  }

  /// Ürün adına göre ikon ve renk seçer. Yalnızca görünümü etkiler.
  _TileStyle _styleFor(String productName) {
    final words = productName
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase()
        .split(RegExp(r'\s+'));

    // Kısa kelimeler birebir aranır ("su", "sucuk" ile karışmasın).
    bool has(List<String> keys) => words.any(
      (w) => keys.any((k) => k.length < 4 ? w == k : w.startsWith(k)),
    );

    if (has(['süt', 'sütü', 'ayran', 'kefir'])) {
      return const _TileStyle(
        Icons.local_drink_outlined,
        Color(0xFFE3EEF7),
        Color(0xFF35668C),
      );
    }
    if (has(['su', 'suyu', 'soda'])) {
      return const _TileStyle(
        Icons.water_drop_outlined,
        Color(0xFFE0F1F3),
        Color(0xFF23747D),
      );
    }
    if (has(['peynir', 'yoğurt', 'tereyağ', 'kaymak', 'krema'])) {
      return const _TileStyle(
        Icons.breakfast_dining_outlined,
        Color(0xFFFBF0CF),
        Color(0xFF8A6A12),
      );
    }
    if (has(['yumurta'])) {
      return const _TileStyle(
        Icons.egg_outlined,
        Color(0xFFF8EBDD),
        Color(0xFF96613A),
      );
    }
    if (has(['ekmek', 'ekmeğ', 'simit', 'poğaça', 'kek'])) {
      return const _TileStyle(
        Icons.bakery_dining_outlined,
        Color(0xFFF6E6D2),
        Color(0xFF8C5A24),
      );
    }
    if (has([
      'ıspanak', 'domates', 'salatalık', 'biber', 'marul', 'patates',
      'soğan', 'havuç', 'patlıcan', 'kabak', 'sebze',
    ])) {
      return const _TileStyle(
        Icons.eco_outlined,
        Color(0xFFE3F0DC),
        Color(0xFF3F7233),
      );
    }
    if (has([
      'muz', 'elma', 'armut', 'çilek', 'portakal', 'limon', 'üzüm',
      'mandalina', 'meyve',
    ])) {
      return const _TileStyle(
        Icons.spa_outlined,
        Color(0xFFFBE4D7),
        Color(0xFFA8501F),
      );
    }
    if (has(['et', 'tavuk', 'balık', 'kıyma', 'sucuk', 'sosis', 'salam'])) {
      return const _TileStyle(
        Icons.set_meal_outlined,
        Color(0xFFF8DEDB),
        Color(0xFF9C3B32),
      );
    }
    if (has(['makarna', 'pirinç', 'bulgur', 'un', 'mercimek', 'nohut'])) {
      return const _TileStyle(
        Icons.dinner_dining_outlined,
        Color(0xFFF3ECCF),
        Color(0xFF76681F),
      );
    }
    return _TileStyle(icon, AppColors.lightGreen, AppColors.primaryGreen);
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

class _TileStyle {
  const _TileStyle(this.icon, this.background, this.foreground);

  final IconData icon;
  final Color background;
  final Color foreground;
}