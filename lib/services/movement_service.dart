import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/movement_model.dart';

class MovementService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stok hareketi oluşturur ve stok miktarını günceller.
  Future<void> addMovement(String workspaceId, MovementModel movement) async {
    final lotRef = _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('lots')
        .doc(movement.lotId);

    final movementRef = _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('movements')
        .doc();

    await _db.runTransaction((transaction) async {
      final lotSnapshot = await transaction.get(lotRef);

      if (!lotSnapshot.exists) {
        throw Exception('Stok partisi bulunamadı.');
      }

      final lotData = lotSnapshot.data()!;

      final currentQuantity = (lotData['quantity'] as num).toDouble();
      final expiryDate = (lotData['expiryDate'] as Timestamp).toDate();
      final dateType = lotData['dateType'] as String;

      double newQuantity;

      if (movement.type == 'entry') {
        newQuantity = currentQuantity + movement.quantity;
      } else if (movement.type == 'consumption' || movement.type == 'waste') {
        // STT geçmiş ürünlerin tüketilmesini engeller.
        if (movement.type == 'consumption' &&
            dateType == 'STT' &&
            DateTime.now().isAfter(expiryDate)) {
          throw Exception('STT tarihi geçmiş ürün tüketilemez.');
        }

        // TETT geçmiş ürünlerde tüketim engellenmez.
        // Kullanıcıya ayrıca uyarı gösterilecektir.
        newQuantity = currentQuantity - movement.quantity;
      } else {
        throw Exception('Geçersiz stok hareketi türü.');
      }

      if (movement.quantity <= 0) {
        throw Exception('Hareket miktarı sıfırdan büyük olmalı.');
      }

      if (newQuantity < 0) {
        throw Exception('Yetersiz stok miktarı.');
      }

      transaction.update(lotRef, {'quantity': newQuantity});

      transaction.set(movementRef, movement.toMap());
    });
  }
}
