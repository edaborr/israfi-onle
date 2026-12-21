import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/shopping_item_model.dart';

class ShoppingListService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Alışveriş listesine ürün ekler.
  Future<void> addItem(
    String workspaceId,
    ShoppingItemModel item,
  ) async {
    final name = item.name.trim();

    if (name.isEmpty) {
      throw Exception('Ürün adı boş olamaz.');
    }

    final collection = _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('shoppingList');

    final snapshot = await collection
        .where('isPurchased', isEqualTo: false)
        .get(const GetOptions(source: Source.server));

    final alreadyExists = snapshot.docs.any((doc) {
      final existingName = doc.data()['name'] as String;

      return existingName.trim().toLowerCase() ==
          name.toLowerCase();
    });

    if (alreadyExists) {
      throw Exception('Bu ürün zaten alışveriş listesinde.');
    }

    await collection.add({
      ...item.toMap(),
      'name': name,
    });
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
