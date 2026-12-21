import 'package:flutter_test/flutter_test.dart';
import 'package:israfi_onle/models/recipe_model.dart';
import 'package:israfi_onle/services/recipe_service.dart';

void main() {
  final service = RecipeService();

  RecipeModel recipe(String id, List<String> ingredients) {
    return RecipeModel(
      id: id,
      name: id,
      description: 'Test tarifi',
      ingredients: ingredients,
      instructions: ['Malzemeleri hazırla.'],
      createdAt: DateTime(2026, 12, 21),
    );
  }

  Map<String, dynamic> product(String name, double score) {
    return {'productName': name, 'priorityScore': score};
  }

  test('1 - Tum malzemeler mevcut', () {
    final results = service.suggestRecipes(
      recipes: [
        recipe('Omlet', ['Yumurta', 'Domates', 'Biber']),
      ],
      priorities: [
        product('Yumurta', 80),
        product('Domates', 70),
        product('Biber', 60),
      ],
    );

    expect(results.length, 1);
    expect(results.first['matchPercentage'], 100.0);
    expect(results.first['hasAllIngredients'], isTrue);
    expect(results.first['missingIngredients'], isEmpty);
  });

  test('2 - Eksik malzemeler belirlenir', () {
    final results = service.suggestRecipes(
      recipes: [
        recipe('Omlet', ['Yumurta', 'Domates', 'Biber']),
      ],
      priorities: [product('Yumurta', 80), product('Domates', 70)],
    );

    expect(results.length, 1);
    expect(results.first['matchPercentage'], closeTo(66.6667, 0.001));
    expect(results.first['missingIngredients'], ['Biber']);
    expect(results.first['hasAllIngredients'], isFalse);
  });

  test('3 - Eslesen malzeme yoksa tarif onerilmez', () {
    final results = service.suggestRecipes(
      recipes: [
        recipe('Omlet', ['Yumurta', 'Domates']),
      ],
      priorities: [product('Pirinç', 80)],
    );

    expect(results, isEmpty);
  });

  test('4 - Buyuk ve kucuk harf farki engel olmaz', () {
    final results = service.suggestRecipes(
      recipes: [
        recipe('Salata', ['BİBER', 'DOMATES']),
      ],
      priorities: [product('  biber  ', 80), product('domates', 70)],
    );

    expect(results.length, 1);
    expect(results.first['matchPercentage'], 100.0);
  });

  test('5 - Yuksek tuketim onceligi tarif puanini artirir', () {
    final results = service.suggestRecipes(
      recipes: [
        recipe('Tarif A', ['Yumurta']),
        recipe('Tarif B', ['Domates']),
      ],
      priorities: [product('Yumurta', 90), product('Domates', 20)],
    );

    expect(results.length, 2);
    expect(results.first['recipeId'], 'Tarif A');
    expect(results.first['recommendationScore'], closeTo(97.0, 0.000001));
    expect(results.last['recommendationScore'], closeTo(76.0, 0.000001));
  });

  test('6 - Bos malzeme listesi onerilmez', () {
    final results = service.suggestRecipes(
      recipes: [recipe('Bos Tarif', [])],
      priorities: [product('Yumurta', 80)],
    );

    expect(results, isEmpty);
  });
}
