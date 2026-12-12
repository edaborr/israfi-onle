class MovementModel {
  final String id;
  final String lotId;
  final String type;
  final double quantity;
  final String userId;
  final DateTime createdAt;

  MovementModel({
    required this.id,
    required this.lotId,
    required this.type,
    required this.quantity,
    required this.userId,
    required this.createdAt,
  });

  // Stok hareketini Firestore'a uygun hale getirir.
  Map<String, dynamic> toMap() {
    return {
      'lotId': lotId,
      'type': type,
      'quantity': quantity,
      'userId': userId,
      'createdAt': createdAt,
    };
  }

  // Firestore verisini MovementModel nesnesine dönüştürür.
  factory MovementModel.fromMap(String id, Map<String, dynamic> map) {
    return MovementModel(
      id: id,
      lotId: map['lotId'] as String,
      type: map['type'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      userId: map['userId'] as String,
      createdAt: (map['createdAt'] as dynamic).toDate(),
    );
  }
}
