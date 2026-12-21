import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

class AiRecipeService {
  Future<String> generateRecipe({
    required List<Map<String, dynamic>> priorities,
  }) async {
    final sortedProducts = priorities.where((product) {
      final quantity = product['totalQuantity'];

      return product['hasExpiredTett'] == false &&
          quantity is num &&
          quantity.isFinite &&
          quantity > 0;
    }).toList();

    if (sortedProducts.isEmpty) {
      throw Exception('Tarif önerilecek uygun ürün bulunamadı.');
    }

    sortedProducts.sort(
      (a, b) =>
          (b['priorityScore'] as num).compareTo(a['priorityScore'] as num),
    );

    final selectedProducts = sortedProducts.take(10).toList();

    final availableProducts = {
      for (final product in selectedProducts)
        product['productId'] as String: product,
    };

    final ingredients = jsonEncode(
      selectedProducts.map((product) {
        return {
          'productId': product['productId'],
          'name': product['productName'],
          'quantity': product['totalQuantity'],
          'unit': product['unit'],
          'priorityScore': product['priorityScore'],
        };
      }).toList(),
    );

    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash-lite',
      generationConfig: GenerationConfig(responseMimeType: 'application/json'),
    );

    final response = await model.generateContent([
      Content.text('''
Sen gıda israfını azaltmaya yardımcı olan bir yemek asistanısın.

Mevcut ürünler:
$ingredients

Kurallar:
- Öncelik puanı yüksek ürünleri değerlendirmeye çalış.
- Sadece verilen ürünleri kullan.
- Mevcut stok miktarlarını aşma.
- Ürün kimliklerini ve birimlerini değiştirme.
- Türkçe tarif oluştur.
- Hazırlanışta başka malzeme kullanma.
- Uygun tarif yoksa boş JSON nesnesi döndür.

Yanıtı şu JSON formatında oluştur:
{
  "name": "Tarif adı",
  "ingredients": [
    {
      "productId": "ürün kimliği",
      "quantity": 1,
      "unit": "ürün birimi"
    }
  ],
  "instructions": [
    "Birinci adım",
    "İkinci adım"
  ]
}
'''),
    ]);

    final recipe = response.text;

    if (recipe == null || recipe.trim().isEmpty) {
      throw Exception('Yapay zekâ tarif oluşturamadı.');
    }

    return validateRecipe(recipe, availableProducts);
  }

  String validateRecipe(
    String recipe,
    Map<String, Map<String, dynamic>> availableProducts,
  ) {
    final data = jsonDecode(recipe);

    if (data is! Map<String, dynamic>) {
      throw Exception('Geçersiz tarif formatı.');
    }

    final name = data['name'];
    final recipeIngredients = data['ingredients'];
    final instructions = data['instructions'];

    if (name is! String ||
        name.trim().isEmpty ||
        recipeIngredients is! List ||
        recipeIngredients.isEmpty ||
        instructions is! List ||
        instructions.isEmpty ||
        instructions.any((step) => step is! String || step.trim().isEmpty)) {
      throw Exception('Tarif bilgileri eksik.');
    }

    final usedQuantities = <String, double>{};
    final validatedIngredients = <String>[];

    for (final ingredient in recipeIngredients) {
      if (ingredient is! Map<String, dynamic>) {
        throw Exception('Geçersiz malzeme bilgisi.');
      }

      final productId = ingredient['productId'];
      final quantity = ingredient['quantity'];
      final unit = ingredient['unit'];

      if (productId is! String || !availableProducts.containsKey(productId)) {
        throw Exception('Stokta bulunmayan malzeme.');
      }

      final product = availableProducts[productId]!;

      if (quantity is! num || !quantity.isFinite || quantity <= 0) {
        throw Exception('Geçersiz malzeme miktarı.');
      }

      if (unit != product['unit']) {
        throw Exception('Malzeme birimi uyuşmuyor.');
      }

      final totalUsed = (usedQuantities[productId] ?? 0) + quantity.toDouble();

      if (totalUsed > (product['totalQuantity'] as num)) {
        throw Exception('Tarif mevcut stok miktarını aşıyor.');
      }

      usedQuantities[productId] = totalUsed;

      validatedIngredients.add('- ${product['productName']}: $quantity $unit');
    }

    final steps = instructions
        .asMap()
        .entries
        .map((entry) => '${entry.key + 1}. ${entry.value}')
        .join('\n');

    return '''
$name

Malzemeler:
${validatedIngredients.join('\n')}

Hazırlanışı:
$steps

Uyarı: Tüketmeden önce ürünlerin tarihlerini,
saklama koşullarını ve fiziksel durumlarını kontrol edin.
''';
  }
}
