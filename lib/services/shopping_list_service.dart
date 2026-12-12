import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/shopping_item_model.dart';

class ShoppingListService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Alışveriş listesine ürün ekler.
  Future<void> addItem(String workspaceId, ShoppingItemModel item) async {
    await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('shoppingList')
        .add(item.toMap());
  }

  // Alışveriş listesindeki ürünleri getirir.
  Future<List<ShoppingItemModel>> getItems(String workspaceId) async {
    final snapshot = await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('shoppingList')
        .get();

    return snapshot.docs.map((doc) {
      return ShoppingItemModel.fromMap(doc.id, doc.data());
    }).toList();
  }

  // Ürünün satın alınma durumunu günceller.
  Future<void> updatePurchaseStatus(
    String workspaceId,
    String itemId,
    bool isPurchased,
  ) async {
    await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('shoppingList')
        .doc(itemId)
        .update({'isPurchased': isPurchased});
  }

  // Alışveriş listesinden ürün siler.
  Future<void> deleteItem(String workspaceId, String itemId) async {
    await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('shoppingList')
        .doc(itemId)
        .delete();
  }
}
