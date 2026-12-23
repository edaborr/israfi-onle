class ProductModel {
  final String id;
  final String name;
  final String barcode;
  final String unit;
  final double minimumStock;
  final double unitCost;
  final String category;
  final String photoUrl;

  /// Listeden kaldırılan ürün. Geçmiş kayıtlar ve raporlar için silinmez.
  final bool archived;

  ProductModel({
    required this.id,
    required this.name,
    required this.barcode,
    required this.unit,
    required this.minimumStock,
    required this.unitCost,
    required this.category,
    required this.photoUrl,
    this.archived = false,
  });

  // Ürün bilgilerini Firestore'a uygun hale getirir.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'barcode': barcode,
      'unit': unit,
      'minimumStock': minimumStock,
      'unitCost': unitCost,
      'category': category,
      'photoUrl': photoUrl,
    };
  }

  // Firestore verisini ProductModel nesnesine dönüştürür.
  factory ProductModel.fromMap(String id, Map<String, dynamic> map) {
    return ProductModel(
      id: id,
      name: map['name'] as String,
      barcode: map['barcode'] as String,
      unit: map['unit'] as String,
      minimumStock: (map['minimumStock'] as num).toDouble(),
      unitCost: (map['unitCost'] as num).toDouble(),
      category: map['category'] as String,
      photoUrl: map['photoUrl'] as String,
      archived: map['archived'] == true,
    );
  }
}
