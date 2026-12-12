class ShoppingItemModel {
  final String id;
  final String name;
  final bool isPurchased;
  final DateTime createdAt;

  ShoppingItemModel({
    required this.id,
    required this.name,
    required this.isPurchased,
    required this.createdAt,
  });

  // Alışveriş ürününü Firestore'a uygun hale getirir.
  Map<String, dynamic> toMap() {
    return {'name': name, 'isPurchased': isPurchased, 'createdAt': createdAt};
  }

  // Firestore verisini ShoppingItemModel nesnesine dönüştürür.
  factory ShoppingItemModel.fromMap(String id, Map<String, dynamic> map) {
    return ShoppingItemModel(
      id: id,
      name: map['name'] as String,
      isPurchased: map['isPurchased'] as bool,
      createdAt: (map['createdAt'] as dynamic).toDate(),
    );
  }
}
