import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/recipe_model.dart';

class RecipeService {
  // Ürün isimlerini karşılaştırmaya uygun hale getirir.
  String _normalizeName(String name) {
    return name.trim().replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
  }

  // Firebase'deki tarifleri getirir.
  Future<List<RecipeModel>> getRecipes() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('recipes')
        .get();

    return snapshot.docs.map((doc) {
      return RecipeModel.fromMap(doc.id, doc.data());
    }).toList();
  }

  // Stoktaki ürünlere göre tarif önerileri oluşturur.
  List<Map<String, dynamic>> suggestRecipes({
    required List<RecipeModel> recipes,
    required List<Map<String, dynamic>> priorities,
  }) {
    final availableProducts = <String, double>{};

    for (final product in priorities) {
      final name = _normalizeName(product['productName'] as String);

      final score = (product['priorityScore'] as num).toDouble();

      final previousScore = availableProducts[name];

      if (previousScore == null || score > previousScore) {
        availableProducts[name] = score;
      }
    }

    final results = <Map<String, dynamic>>[];

    for (final recipe in recipes) {
      if (recipe.ingredients.isEmpty) continue;

      final matchedIngredients = <String>[];
      final missingIngredients = <String>[];

      double totalPriority = 0;

      for (final ingredient in recipe.ingredients) {
        final name = _normalizeName(ingredient);

        if (availableProducts.containsKey(name)) {
          matchedIngredients.add(ingredient);
          totalPriority += availableProducts[name]!;
        } else {
          missingIngredients.add(ingredient);
        }
      }

      if (matchedIngredients.isEmpty) continue;

      final matchRate = matchedIngredients.length / recipe.ingredients.length;

      final averagePriority = totalPriority / matchedIngredients.length;

      final recommendationScore =
          0.70 * matchRate * 100 + 0.30 * averagePriority;

      results.add({
        'recipeId': recipe.id,
        'recipeName': recipe.name,
        'description': recipe.description,
        'instructions': recipe.instructions,
        'matchedIngredients': matchedIngredients,
        'missingIngredients': missingIngredients,
        'matchPercentage': matchRate * 100,
        'recommendationScore': recommendationScore,
        'hasAllIngredients': missingIngredients.isEmpty,
      });
    }

    results.sort((a, b) {
      return (b['recommendationScore'] as double).compareTo(
        a['recommendationScore'] as double,
      );
    });

    return results;
  }
}
