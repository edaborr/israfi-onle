import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:israfi_onle/services/ai_recipe_service.dart';

void main() {
  final service = AiRecipeService();

  final availableProducts = <String, Map<String, dynamic>>{
    'p1': {'productName': 'Yumurta', 'totalQuantity': 2.0, 'unit': 'adet'},
    'p2': {'productName': 'Domates', 'totalQuantity': 3.0, 'unit': 'adet'},
  };

  String createRecipe(List<Map<String, dynamic>> ingredients) {
    return jsonEncode({
      'name': 'Test Tarifi',
      'ingredients': ingredients,
      'instructions': ['Malzemeleri hazırla ve pişir.'],
    });
  }

  group('Yapay zekâ tarif doğrulama testleri', () {
    test('Geçerli tarif kabul edilmeli', () {
      final recipe = createRecipe([
        {'productId': 'p1', 'quantity': 2, 'unit': 'adet'},
        {'productId': 'p2', 'quantity': 3, 'unit': 'adet'},
      ]);

      final result = service.validateRecipe(recipe, availableProducts);

      expect(result, contains('Test Tarifi'));
      expect(result, contains('Yumurta'));
      expect(result, contains('Domates'));
    });

    test('Stokta olmayan malzeme reddedilmeli', () {
      final recipe = createRecipe([
        {'productId': 'p99', 'quantity': 1, 'unit': 'adet'},
      ]);

      expect(
        () => service.validateRecipe(recipe, availableProducts),
        throwsException,
      );
    });

    test('Stok miktarını aşan tarif reddedilmeli', () {
      final recipe = createRecipe([
        {'productId': 'p1', 'quantity': 5, 'unit': 'adet'},
      ]);

      expect(
        () => service.validateRecipe(recipe, availableProducts),
        throwsException,
      );
    });

    test('Yanlış ölçü birimi reddedilmeli', () {
      final recipe = createRecipe([
        {'productId': 'p1', 'quantity': 1, 'unit': 'kg'},
      ]);

      expect(
        () => service.validateRecipe(recipe, availableProducts),
        throwsException,
      );
    });

    test('Negatif miktar reddedilmeli', () {
      final recipe = createRecipe([
        {'productId': 'p1', 'quantity': -1, 'unit': 'adet'},
      ]);

      expect(
        () => service.validateRecipe(recipe, availableProducts),
        throwsException,
      );
    });

    test('Tekrarlı malzemenin toplam miktarı kontrol edilmeli', () {
      final recipe = createRecipe([
        {'productId': 'p1', 'quantity': 2, 'unit': 'adet'},
        {'productId': 'p1', 'quantity': 1, 'unit': 'adet'},
      ]);

      expect(
        () => service.validateRecipe(recipe, availableProducts),
        throwsException,
      );
    });

    test('Eksik tarif bilgileri reddedilmeli', () {
      final recipe = jsonEncode({
        'name': '',
        'ingredients': [],
        'instructions': [],
      });

      expect(
        () => service.validateRecipe(recipe, availableProducts),
        throwsException,
      );
    });
  });
}
