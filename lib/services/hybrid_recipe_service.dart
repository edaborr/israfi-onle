import 'package:flutter/foundation.dart';

import '../models/product_model.dart';
import '../models/lot_model.dart';
import '../models/movement_model.dart';

import 'priority_service.dart';
import 'recipe_service.dart';
import 'ai_recipe_service.dart';

class HybridRecipeService {
  final _priorityService = PriorityService();
  final RecipeService _recipeService;
  final AiRecipeService _aiRecipeService;

  HybridRecipeService({
    RecipeService? recipeService,
    AiRecipeService? aiRecipeService,
  }) : _recipeService = recipeService ?? RecipeService(),
       _aiRecipeService = aiRecipeService ?? AiRecipeService();

  Future<Map<String, dynamic>> getRecipeSuggestions({
    required List<ProductModel> products,
    required List<LotModel> lots,
    required List<MovementModel> movements,
  }) async {
    final priorities = _priorityService.calculatePriorities(
      products: products,
      lots: lots,
      movements: movements,
    );

    // TETT tarihi geçmiş parti içeren ürünleri ele.
    final availableProducts = priorities.where((product) {
      return product['hasExpiredTett'] == false;
    }).toList();

    if (availableProducts.isEmpty) {
      return {
        'aiRecipe': null,
        'savedRecipes': [],
        'aiAvailable': false,
        'message': 'Tarif önerilecek uygun ürün bulunamadı.',
      };
    }

    List<Map<String, dynamic>> savedRecipes = [];
    String? aiRecipe;
    String? savedRecipeError;
    String? aiError;

    // Firebase'deki kayıtlı tarifleri getir.
    try {
      final recipes = await _recipeService.getRecipes();

      savedRecipes = _recipeService.suggestRecipes(
        recipes: recipes,
        priorities: availableProducts,
      );
    } catch (e) {
      savedRecipeError = 'Kayıtlı tarifler alınamadı.';
    }

    // Gemini ile yeni tarif oluştur.
    try {
      aiRecipe = await _aiRecipeService
          .generateRecipe(priorities: availableProducts)
          .timeout(const Duration(seconds: 40));
    } catch (e) {
      debugPrint('Yapay zeka tarif hatasi: $e');
      aiError = 'Yapay zekâ tarifi şu anda oluşturulamıyor.';
    }

    return {
      'aiRecipe': aiRecipe,
      'savedRecipes': savedRecipes,
      'aiAvailable': aiRecipe != null,
      'aiError': aiError,
      'savedRecipeError': savedRecipeError,
    };
  }
}
