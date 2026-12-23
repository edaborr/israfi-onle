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
  return 'basket';
}

const _photos = {
  'milk', 'spinach', 'tomato', 'egg', 'cheese', 'bread', 'pasta',
  'milkWide', 'spinachWide', 'omelet',
};

const Map<String, String> _keys = {
  'süt': 'milk',
  'ayran': 'milk',
  'kefir': 'milk',
  'ıspanak': 'spinach',
  'domates': 'tomato',
  'yumurta': 'egg',
  'peynir': 'cheese',
  'kaşar': 'cheese',
  'ekmek': 'bread',
  'ekmeğ': 'bread',
  'simit': 'bread',
  'makarna': 'pasta',
  'spagetti': 'pasta',
  'su': 'water',
  'soda': 'soda',
  'kola': 'soda',
  'gazoz': 'soda',
  'yoğurt': 'yogurt',
  'tereyağ': 'butter',
  'muz': 'banana',
  'elma': 'apple',
  'armut': 'pear',
  'çilek': 'strawberry',
  'portakal': 'orange',
  'mandalina': 'orange',
  'limon': 'lemon',
  'üzüm': 'grapes',
  'karpuz': 'watermelon',
  'şeftali': 'peach',
  'kiraz': 'cherry',
  'vişne': 'cherry',
  'ananas': 'pineapple',
  'avokado': 'avocado',
  'salatalık': 'cucumber',
  'biber': 'pepper',
  'patates': 'potato',
  'soğan': 'onion',
  'sarımsak': 'garlic',
  'havuç': 'carrot',
  'patlıcan': 'eggplant',
  'marul': 'lettuce',
  'maydanoz': 'lettuce',
  'roka': 'lettuce',
  'mısır': 'corn',
  'mantar': 'mushroom',
  'brokoli': 'broccoli',
  'tavuk': 'chicken',
  'et': 'meat',
  'kıyma': 'meat',
  'köfte': 'meat',
  'balık': 'fish',
  'sucuk': 'sausage',
  'sosis': 'sausage',
  'salam': 'sausage',
  'pirinç': 'rice',
  'bulgur': 'grain',
  'un': 'grain',
  'fasulye': 'beans',
  'nohut': 'beans',
  'mercimek': 'beans',
  'zeytin': 'oil',
  'yağ': 'oil',
  'bal': 'honey',
  'tuz': 'salt',
  'kahve': 'coffee',
  'çay': 'tea',
  'çikolata': 'chocolate',
  'bisküvi': 'cookie',
  'kurabiye': 'cookie',
  'pasta': 'cake',
  'kek': 'cake',
  'dondurma': 'icecream',
  'konserve': 'can',
  'salça': 'can',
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
    var key = imageKey ?? productImageKey(name);
    if (width > height * 1.3 && (key == 'milk' || key == 'spinach')) {
      key = '${key}Wide';
    }
    final photo = _photos.contains(key);
    final fallback = Container(
      width: width,
      height: height,
      color: const Color(0xFFF1ECE2),
      padding: EdgeInsets.all(photo ? 0 : height * 0.12),
      child: Image.memory(
        appImage(key),
        fit: photo ? BoxFit.cover : BoxFit.contain,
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
