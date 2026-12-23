import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_images.dart';

/// Ürün adına karşılık gelen görselin anahtarı.
String productImageKey(String name) {
  final words = name
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .split(RegExp(r'\s+'));
  if (words.contains('suyu') && words.length > 1) return 'juice';
  for (final word in words) {
    for (final e in _keys.entries) {
      final match = e.key.length < 4 ? word == e.key : word.startsWith(e.key);
      if (match) return e.value;
    }
  }
  return '';
}

const Map<String, String> _keys = {
  'süt': 'milk',
  'ayran': 'ayran',
  'kefir': 'ayran',
  'yoğurt': 'yogurt',
  'kaşar': 'kashar',
  'peynir': 'cheese',
  'tereyağ': 'butter',
  'yumurta': 'egg',
  'krema': 'cream',
  'kaymak': 'cream',
  'zeytinyağ': 'oil',
  'zeytin': 'olive',
  'yağ': 'oil',
  'domates': 'tomato',
  'salatalık': 'cucumber',
  'biber': 'pepper',
  'patlıcan': 'eggplant',
  'kabak': 'zucchini',
  'patates': 'potato',
  'soğan': 'onion',
  'sarımsak': 'garlic',
  'havuç': 'carrot',
  'ıspanak': 'spinach',
  'marul': 'lettuce',
  'roka': 'lettuce',
  'maydanoz': 'parsley',
  'brokoli': 'broccoli',
  'mantar': 'mushroom',
  'limon': 'lemon',
  'elma': 'apple',
  'muz': 'banana',
  'portakal': 'orange',
  'mandalina': 'orange',
  'çilek': 'strawberry',
  'üzüm': 'grapes',
  'karpuz': 'watermelon',
  'armut': 'pear',
  'şeftali': 'peach',
  'avokado': 'avocado',
  'tavuk': 'chicken',
  'kıyma': 'mince',
  'köfte': 'mince',
  'et': 'meat',
  'balık': 'fish',
  'sucuk': 'sucuk',
  'sosis': 'sausage',
  'salam': 'sausage',
  'ekmek': 'bread',
  'ekmeğ': 'bread',
  'simit': 'simit',
  'makarna': 'pasta',
  'spagetti': 'pasta',
  'pirinç': 'rice',
  'bulgur': 'bulgur',
  'yulaf': 'oat',
  'mercimek': 'lentil',
  'nohut': 'chickpea',
  'fasulye': 'beans',
  'un': 'flour',
  'salça': 'paste',
  'bal': 'honey',
  'su': 'water',
};

/// Kullanıcının fotoğrafı varsa o, yoksa ürün adına uygun görsel.
class ProductVisual extends StatelessWidget {
  const ProductVisual({
    super.key,
    required this.name,
    this.imageUrl,
    this.imageKey,
    this.width = 64,
    this.height = 64,
  });

  final String name;
  final String? imageUrl;
  final String? imageKey;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final key = imageKey ?? productImageKey(name);
    // Fotoğrafı olmayan ürünlerde baş harf gösterilir.
    final initial = name.trim().isEmpty
        ? '?'
        : String.fromCharCode(name.trim().runes.first).toUpperCase();
    final fallback = Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      color: const Color(0xFFF1ECE2),
      child: key.isEmpty
          ? Text(
              initial,
              style: TextStyle(
                fontSize: height * 0.4,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryGreen,
              ),
            )
          : Image.memory(
              appImage(key),
              width: width,
              height: height,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
            ),
    );
    final url = imageUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: url == null || url.isEmpty
          ? fallback
          : Image.network(
              url,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => fallback,
            ),
    );
  }
}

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
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              ProductVisual(name: name, imageUrl: imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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
                Icon(
                  Icons.circle,
                  size: 9,
                  color: statusColor ?? AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(dateText!, style: const TextStyle(fontSize: 13)),
              ],
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
