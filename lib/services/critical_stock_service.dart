import '../models/product_model.dart';
import '../models/lot_model.dart';

class CriticalStockService {
  // Kritik stok seviyesindeki ürünleri belirler.
  List<Map<String, dynamic>> getCriticalProducts({
    required List<ProductModel> products,
    required List<LotModel> lots,
    DateTime? referenceDate,
  }) {
    final now = (referenceDate ?? DateTime.now()).toLocal();
    final today = DateTime(now.year, now.month, now.day);

    final results = <Map<String, dynamic>>[];

    for (final product in products) {
      double totalQuantity = 0;
      bool hasExpiredTett = false;

      for (final lot in lots) {
        if (lot.productId != product.id) continue;
        if (lot.unit != product.unit) continue;
        if (!lot.quantity.isFinite || lot.quantity <= 0) {
          continue;
        }

        if (lot.dateType != 'STT' && lot.dateType != 'TETT') {
          continue;
        }

        final expiry = lot.expiryDate.toLocal();

        final expiryDay = DateTime(expiry.year, expiry.month, expiry.day);

        if (today.isAfter(expiryDay)) {
          if (lot.dateType == 'STT') continue;

          if (lot.dateType == 'TETT') {
            hasExpiredTett = true;
          }
        }

        totalQuantity += lot.quantity;
      }

      final minimumStock = product.minimumStock;

      if (!minimumStock.isFinite || minimumStock < 0) {
        continue;
      }

      if (totalQuantity == 0 || totalQuantity < minimumStock) {
        results.add({
          'productId': product.id,
          'productName': product.name,
          'unit': product.unit,
          'totalQuantity': totalQuantity,
          'minimumStock': minimumStock,
          'missingQuantity': minimumStock - totalQuantity,
          'hasExpiredTett': hasExpiredTett,
          'status': totalQuantity == 0 ? 'outOfStock' : 'critical',
        });
      }
    }

    return results;
  }
}
