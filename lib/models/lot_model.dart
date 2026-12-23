import 'package:cloud_firestore/cloud_firestore.dart';

class LotModel {
  final String id;
  final String productId;
  final double quantity;
  final String unit;
  final DateTime expiryDate;
  final String dateType;
  final String batchNumber;

  /// Partinin üzerinde en az bir stok hareketi olduysa true.
  /// Firestore'da 'lastMovementId' alanı hareketle birlikte yazılır ve
  /// güvenlik kuralları hareket görmüş partinin silinmesine izin vermez.
  final bool hasMovement;

  LotModel({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.unit,
    required this.expiryDate,
    required this.dateType,
    required this.batchNumber,
    this.hasMovement = false,
  });

  // Stok partisini Firestore'a uygun hale getirir.
  // hasMovement bilerek yazılmaz: bu alanı yalnızca stok hareketleri yönetir.
  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'quantity': quantity,
      'unit': unit,
      'expiryDate': Timestamp.fromDate(expiryDate),
      'dateType': dateType,
      'batchNumber': batchNumber,
    };
  }

  // Firestore verisini LotModel nesnesine dönüştürür.
  factory LotModel.fromMap(String id, Map<String, dynamic> map) {
    return LotModel(
      id: id,
      productId: map['productId'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      unit: map['unit'] as String,
      expiryDate: (map['expiryDate'] as Timestamp).toDate(),
      dateType: map['dateType'] as String,
      batchNumber: map['batchNumber'] as String,
      hasMovement: map.containsKey('lastMovementId'),
    );
  }
}