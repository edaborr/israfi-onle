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

    final prompt = '''
Sen gıda israfını azaltmaya yardımcı olan bir yemek asistanısın.

Mevcut ürünler:
$ingredients

Kurallar:
- Yalnızca Türk veya dünya mutfağında bilinen, gerçek bir yemek öner. Yemek uydurma.
- Öncelik puanı yüksek ürünlerden en az birini ana malzeme yap.
- Ürünlerin hepsini kullanmak zorunda değilsin. Birbirine uymayan ürünleri aynı tarifte birleştirme (örneğin balık ile süt ürünü veya ekmekli balık kızartması gibi zorlama karışımlar).
- "ingredients" listesine sadece verilen ürünleri yaz.
- Yemek için gereken ama listede olmayan malzemeleri "missingIngredients" listesine miktarıyla yaz (en fazla 5 tane).
- Miktarları 2 kişilik tut; stoğun tamamını kullanmaya çalışma.
- Mevcut stok miktarlarını aşma.
- Ürün kimliklerini ve birimlerini değiştirme.
- Türkçe tarif oluştur.
- Hazırlanışta yalnızca verilen ürünleri, "missingIngredients" listesindekileri, su, tuz, karabiber ve sıvı yağ kullan.
- Stokta tek ürün olsa bile eksik malzemeleri belirterek mutlaka bir tarif öner.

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
  "missingIngredients": [
    "2 diş sarımsak"
  ],
  "instructions": [
    "Birinci adım",
    "İkinci adım"
  ]
}
''';

    // Model kurala uymayan bir yanıt verirse bir kez daha dene.
    for (var attempt = 1; ; attempt++) {
      try {
        final response = await model.generateContent([Content.text(prompt)]);
        final recipe = response.text;

        if (recipe == null || recipe.trim().isEmpty) {
          throw Exception('Yapay zekâ tarif oluşturamadı.');
        }

        return validateRecipe(recipe, availableProducts);
      } catch (e) {
        if (attempt >= 2) rethrow;
      }
    }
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

      final shownQuantity = quantity == quantity.roundToDouble()
          ? quantity.toInt()
          : quantity;

      validatedIngredients.add(
        '- ${product['productName']}: $shownQuantity $unit',
      );
    }

    final steps = instructions
        .asMap()
        .entries
        .map((entry) => '${entry.key + 1}. ${entry.value}')
        .join('\n');

    final missing = data['missingIngredients'];
    final missingItems = missing is List
        ? missing.whereType<String>().where((item) => item.trim().isNotEmpty)
        : const <String>[];
    final missingSection = missingItems.isEmpty
        ? ''
        : '\nAlmanız gerekenler:\n'
              '${missingItems.map((item) => '- $item').join('\n')}\n';

    return '''
$name

Malzemeler:
${validatedIngredients.join('\n')}
$missingSection
Hazırlanışı:
$steps

Uyarı: Tüketmeden önce ürünlerin tarihlerini,
saklama koşullarını ve fiziksel durumlarını kontrol edin.
''';
  }
}
