import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/movement_model.dart';

class MovementService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Tarihin geçip geçmediğini saatten bağımsız kontrol eder.
  bool _isExpired(DateTime expiryDate) {
    final now = DateTime.now();
    final localExpiryDate = expiryDate.toLocal();

    final today = DateTime(now.year, now.month, now.day);

    final expiryDay = DateTime(
      localExpiryDate.year,
      localExpiryDate.month,
      localExpiryDate.day,
    );

    return today.isAfter(expiryDay);
  }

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
            _isExpired(expiryDate)) {
          throw Exception('STT tarihi geçmiş ürün tüketilemez.');
        }

        // TETT geçmiş ürünlerde tüketim engellenmez.
        // Kullanıcıya ayrıca uyarı gösterilecektir.
        newQuantity = currentQuantity - movement.quantity;
      } else {
        throw Exception('Geçersiz stok hareketi türü.');
      }

      if (!movement.quantity.isFinite || movement.quantity <= 0) {
        throw Exception('Hareket miktarı sıfırdan büyük olmalı.');
      }

      if (!newQuantity.isFinite || newQuantity < 0) {
        throw Exception('Yetersiz stok miktarı.');
      }

      transaction.update(lotRef, {
        'quantity': newQuantity,
        'lastMovementId': movementRef.id,
      });

      transaction.set(movementRef, movement.toMap());
    });
  }

  // Çalışma alanındaki tüm stok hareketlerini getirir.
  Future<List<MovementModel>> getMovements(String workspaceId) async {
    final snapshot = await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('movements')
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      return MovementModel.fromMap(doc.id, doc.data());
    }).toList();
  }

  // Belirli bir stok partisine ait hareketleri getirir.
  Future<List<MovementModel>> getMovementsByLot(
    String workspaceId,
    String lotId,
  ) async {
    final snapshot = await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('movements')
        .where('lotId', isEqualTo: lotId)
        .get();

    final movements = snapshot.docs.map((doc) {
      return MovementModel.fromMap(doc.id, doc.data());
    }).toList();

    movements.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return movements;
  }

  // Tarihi en yakin stok partisinden baslayarak tuketim yapar.
  Future<void> consumeByFefo({
    required String workspaceId,
    required String productId,
    required double quantity,
    required String userId,
  }) async {
    if (!quantity.isFinite || quantity <= 0) {
      throw Exception('Tüketim miktarı sıfırdan büyük ve geçerli olmalı.');
    }

    final workspaceRef =
        _db.collection('workspaces').doc(workspaceId);

    final lotSnapshot = await workspaceRef
        .collection('lots')
        .where('productId', isEqualTo: productId)
        .get(const GetOptions(source: Source.server));

    await _db.runTransaction((transaction) async {
      final candidates = <({
        DocumentReference<Map<String, dynamic>> ref,
        double quantity,
        DateTime expiryDate,
        String unit,
      })>[];

      // Tum stok belgelerini yazma isleminden once okur.
      for (final doc in lotSnapshot.docs) {
        final snapshot = await transaction.get(doc.reference);

        if (!snapshot.exists) continue;

        final data = snapshot.data()!;

        if (data['productId'] != productId) continue;

        final stock = (data['quantity'] as num).toDouble();
        final expiryDate =
            (data['expiryDate'] as Timestamp).toDate();
        final dateType = data['dateType'] as String;

        if (!stock.isFinite || stock <= 0) continue;

        if (dateType != 'STT' && dateType != 'TETT') {
          throw Exception('Geçersiz tarih türü.');
        }

        if (dateType == 'STT' && _isExpired(expiryDate)) {
          continue;
        }

        candidates.add((
          ref: doc.reference,
          quantity: stock,
          expiryDate: expiryDate,
          unit: data['unit'] as String,
        ));
      }

      // Farkli olcu birimlerinin birlikte kullanilmasini engeller.
      if (candidates.map((lot) => lot.unit).toSet().length > 1) {
        throw Exception('Stok partilerinin ölçü birimleri farklı.');
      }

      // Tarihi en yakin parti once gelir.
      candidates.sort((a, b) {
        final result = a.expiryDate.compareTo(b.expiryDate);
        return result != 0
            ? result
            : a.ref.id.compareTo(b.ref.id);
      });

      final totalAvailable = candidates.fold<double>(
        0,
        (total, lot) => total + lot.quantity,
      );

      if (totalAvailable < quantity) {
        throw Exception('Yetersiz kullanılabilir stok miktarı.');
      }

      double remaining = quantity;
      final createdAt = DateTime.now();

      for (final lot in candidates) {
        if (remaining <= 0) break;

        final consumed = remaining < lot.quantity
            ? remaining
            : lot.quantity;

        final newQuantity = lot.quantity - consumed;

        final movementRef =
            workspaceRef.collection('movements').doc();

        transaction.update(lot.ref, {
          'quantity': newQuantity,
          'lastMovementId': movementRef.id,
        });

        final movement = MovementModel(
          id: movementRef.id,
          lotId: lot.ref.id,
          type: 'consumption',
          quantity: consumed,
          userId: userId,
          createdAt: createdAt,
        );

        transaction.set(movementRef, movement.toMap());

        remaining -= consumed;
      }

      if (remaining > 0) {
        throw Exception('Tüketim miktarı tamamlanamadı.');
      }
    });
  }
}
