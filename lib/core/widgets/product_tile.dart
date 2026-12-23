import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Ürünün fotoğrafı; yoksa adına uygun renkli zemin ve resim (emoji).
class ProductVisual extends StatelessWidget {
  const ProductVisual({
    super.key,
    required this.name,
    this.imageUrl,
    this.icon = Icons.inventory_2_outlined,
    this.width = 60,
    this.height = 60,
  });

  final String name;
  final String? imageUrl;
  final IconData icon;
  final double width;
  final double height;

  String? get _emoji {
    final words = name
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase()
        .split(RegExp(r'\s+'));
    for (final word in words) {
      for (final e in _emojis.entries) {
        final match = e.key.length < 4 ? word == e.key : word.startsWith(e.key);
        if (match) return e.value;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(name);
    final emoji = _emoji;
    final fallback = Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: emoji == null
          ? Icon(style.icon, color: style.foreground, size: height * 0.5)
          : Text(
              emoji,
              textScaler: TextScaler.noScaling,
              style: TextStyle(fontSize: height * 0.55),
            ),
    );

    final url = imageUrl;
    if (url == null || url.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.network(
        url,
        width: width,
        height: height,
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
}

const Map<String, String> _emojis = {
  'süt': '🥛',
  'ayran': '🥛',
  'kefir': '🥛',
  'su': '💧',
  'soda': '🥤',
  'peynir': '🧀',
  'yoğurt': '🥣',
  'tereyağ': '🧈',
  'yumurta': '🥚',
  'ekmek': '🍞',
  'ekmeğ': '🍞',
  'simit': '🥯',
  'kek': '🍰',
  'ıspanak': '🥬',
  'marul': '🥬',
  'domates': '🍅',
  'salatalık': '🥒',
  'biber': '🫑',
  'patates': '🥔',
  'soğan': '🧅',
  'havuç': '🥕',
  'patlıcan': '🍆',
  'muz': '🍌',
  'elma': '🍎',
  'armut': '🍐',
  'çilek': '🍓',
  'portakal': '🍊',
  'mandalina': '🍊',
  'limon': '🍋',
  'üzüm': '🍇',
  'tavuk': '🍗',
  'balık': '🐟',
  'et': '🥩',
  'kıyma': '🥩',
  'sucuk': '🌭',
  'sosis': '🌭',
  'makarna': '🍝',
  'pirinç': '🍚',
  'bulgur': '🌾',
  'un': '🌾',
};

/// Stok listesindeki ürün satırı.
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

  @override
  Widget build(BuildContext context) {
    final color = statusColor ?? AppColors.textSecondary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ProductVisual(name: name, imageUrl: imageUrl, icon: icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 17,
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
                    if (dateText != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          dateText!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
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