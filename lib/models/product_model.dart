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
  // Eksik ya da yanlış türde bir alan tüm listeyi çökertmesin.
  factory ProductModel.fromMap(String id, Map<String, dynamic> map) {
    String text(String key) => map[key]?.toString() ?? '';

    double number(String key) {
      final value = map[key];
      if (value is num) return value.toDouble();
      return double.tryParse('$value'.replaceAll(',', '.')) ?? 0;
    }

    return ProductModel(
      id: id,
      name: text('name'),
      barcode: text('barcode'),
      unit: text('unit'),
      minimumStock: number('minimumStock'),
      unitCost: number('unitCost'),
      category: text('category'),
      photoUrl: text('photoUrl'),
      archived: map['archived'] == true,
    );
  }
}