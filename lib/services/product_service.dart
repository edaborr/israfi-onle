import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product_model.dart';

class ProductService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Firestore'a yeni ürün ekler.
  Future<void> addProduct(String workspaceId, ProductModel product) async {
    await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('products')
        .add(product.toMap());
  }

  // Çalışma alanındaki ürünleri getirir.
  Future<List<ProductModel>> getProducts(String workspaceId) async {
    final snapshot = await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('products')
        .get();

    return snapshot.docs.map((doc) {
      return ProductModel.fromMap(doc.id, doc.data());
    }).toList();
  }

  // Ürün bilgilerini günceller.
  Future<void> updateProduct(String workspaceId, ProductModel product) async {
    await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('products')
        .doc(product.id)
        .update(product.toMap());
  }

  // Ürünü listeden kaldırır (archived: true) veya geri getirir.
  Future<void> setArchived(
    String workspaceId,
    String productId,
    bool archived,
  ) async {
    await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('products')
        .doc(productId)
        .update({'archived': archived});
  }

  // Ürünü siler.
  Future<void> deleteProduct(String workspaceId, String productId) async {
    await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('products')
        .doc(productId)
        .delete();
  }
}
