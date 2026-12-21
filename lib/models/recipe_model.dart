import 'package:cloud_firestore/cloud_firestore.dart';

class RecipeModel {
  final String id;
  final String name;
  final String description;
  final List<String> ingredients;
  final List<String> instructions;
  final DateTime createdAt;

  RecipeModel({
    required this.id,
    required this.name,
    required this.description,
    required this.ingredients,
    required this.instructions,
    required this.createdAt,
  });

  // Firestore verisini RecipeModel nesnesine dönüştürür.
  factory RecipeModel.fromMap(String id, Map<String, dynamic> map) {
    return RecipeModel(
      id: id,
      name: map['name'] as String,
      description: map['description'] as String,
      ingredients: List<String>.from(map['ingredients']),
      instructions: List<String>.from(map['instructions']),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }
}
