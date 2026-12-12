import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/lot_model.dart';

class LotService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Yeni stok partisi ekler.
  Future<void> addLot(String workspaceId, LotModel lot) async {
    await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('lots')
        .add(lot.toMap());
  }

  // Çalışma alanındaki stok partilerini getirir.
  Future<List<LotModel>> getLots(String workspaceId) async {
    final snapshot = await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('lots')
        .get();

    return snapshot.docs.map((doc) {
      return LotModel.fromMap(doc.id, doc.data());
    }).toList();
  }

  // Stok partisini günceller.
  Future<void> updateLot(String workspaceId, LotModel lot) async {
    await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('lots')
        .doc(lot.id)
        .update(lot.toMap());
  }

  // Stok partisini siler.
  Future<void> deleteLot(String workspaceId, String lotId) async {
    await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('lots')
        .doc(lotId)
        .delete();
  }
}
