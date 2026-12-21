import 'package:flutter_test/flutter_test.dart';
import 'package:israfi_onle/models/product_model.dart';
import 'package:israfi_onle/models/lot_model.dart';
import 'package:israfi_onle/models/recipe_model.dart';
import 'package:israfi_onle/services/recipe_service.dart';
import 'package:israfi_onle/services/ai_recipe_service.dart';
import 'package:israfi_onle/services/hybrid_recipe_service.dart';

class FakeRecipeService extends RecipeService {
  final bool shouldFail;

  FakeRecipeService({this.shouldFail = false});

  @override
  Future<List<RecipeModel>> getRecipes() async {
    if (shouldFail) {
      throw Exception('Firebase test hatası');
    }

    return [
      RecipeModel(
        id: 'r1',
        name: 'Omlet',
        description: 'Yumurta ile yapılan tarif',
        ingredients: ['Yumurta'],
        instructions: ['Yumurtayı pişir.'],
        createdAt: DateTime.now(),
      ),
    ];
  }
}

class FakeAiRecipeService extends AiRecipeService {
  final bool shouldFail;

  FakeAiRecipeService({this.shouldFail = false});

  @override
  Future<String> generateRecipe({
    required List<Map<String, dynamic>> priorities,
  }) async {
    if (shouldFail) {
      throw Exception('Gemini test hatası');
    }

    return 'Yapay zekâ omlet tarifi';
  }
}

void main() {
  final products = [
    ProductModel(
      id: 'p1',
      name: 'Yumurta',
      barcode: '',
      unit: 'adet',
      minimumStock: 1,
      unitCost: 5,
      category: 'Gıda',
      photoUrl: '',
    ),
  ];

  final lots = [
    LotModel(
      id: 'l1',
      productId: 'p1',
      quantity: 2,
      unit: 'adet',
      expiryDate: DateTime.now().add(const Duration(days: 2)),
      dateType: 'STT',
      batchNumber: 'B1',
    ),
  ];

  group('Hibrit tarif sistemi hata testleri', () {
    test('Gemini hata verirse kayıtlı tarif sunulmalı', () async {
      final service = HybridRecipeService(
        recipeService: FakeRecipeService(),
        aiRecipeService: FakeAiRecipeService(shouldFail: true),
      );

      final result = await service.getRecipeSuggestions(
        products: products,
        lots: lots,
        movements: [],
      );

      expect(result['aiAvailable'], false);
      expect(result['aiRecipe'], isNull);
      expect(result['aiError'], isNotNull);
      expect(result['savedRecipeError'], isNull);
      expect(result['savedRecipes'], hasLength(1));
      expect(result['savedRecipes'][0]['recipeName'], 'Omlet');
    });

    test('Firebase hata verirse Gemini çalışmalı', () async {
      final service = HybridRecipeService(
        recipeService: FakeRecipeService(shouldFail: true),
        aiRecipeService: FakeAiRecipeService(),
      );

      final result = await service.getRecipeSuggestions(
        products: products,
        lots: lots,
        movements: [],
      );

      expect(result['aiAvailable'], true);
      expect(result['aiRecipe'], 'Yapay zekâ omlet tarifi');
      expect(result['aiError'], isNull);
      expect(result['savedRecipes'], isEmpty);
      expect(result['savedRecipeError'], isNotNull);
    });

    test('İki servis de hata verirse uygulama çökmemeli', () async {
      final service = HybridRecipeService(
        recipeService: FakeRecipeService(shouldFail: true),
        aiRecipeService: FakeAiRecipeService(shouldFail: true),
      );

      final result = await service.getRecipeSuggestions(
        products: products,
        lots: lots,
        movements: [],
      );

      expect(result['aiAvailable'], false);
      expect(result['aiRecipe'], isNull);
      expect(result['savedRecipes'], isEmpty);
      expect(result['aiError'], isNotNull);
      expect(result['savedRecipeError'], isNotNull);
    });
  });
}
