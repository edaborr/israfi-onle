import '../models/product_model.dart';
import '../models/lot_model.dart';
import '../models/movement_model.dart';

class PriorityService {
  // Risk değerlerini 0 ile 1 arasında sınırlar.
  double _normalize(double value) {
    return value.clamp(0.0, 1.0).toDouble();
  }

  // İki tarih arasındaki takvim günü farkını hesaplar.
  int _daysRemaining(DateTime expiryDate, DateTime now) {
    final local = expiryDate.toLocal();

    final today = DateTime.utc(now.year, now.month, now.day);

    final expiry = DateTime.utc(local.year, local.month, local.day);

    return expiry.difference(today).inDays;
  }

  // Öncelik puanının seviyesini belirler.
  String _priorityLevel(double score) {
    if (score >= 75) return 'high';
    if (score >= 50) return 'medium';
    return 'low';
  }

  // Ürünleri tüketim önceliğine göre sıralar.
  List<Map<String, dynamic>> calculatePriorities({
    required List<ProductModel> products,
    required List<LotModel> lots,
    required List<MovementModel> movements,
    DateTime? referenceDate,
  }) {
    final now = (referenceDate ?? DateTime.now()).toLocal();

    final sevenDaysAgo = now.subtract(const Duration(days: 7));

    final results = <Map<String, dynamic>>[];

    for (final product in products) {
      // Ürüne ait tüm stok partileri.
      final productLots = lots
          .where((lot) => lot.productId == product.id)
          .toList();

      // Tüketim önerisinde değerlendirilebilecek partiler.
      final availableLots = productLots.where((lot) {
        if (!lot.quantity.isFinite || lot.quantity <= 0) {
          return false;
        }

        if (lot.unit != product.unit) return false;

        if (lot.dateType != 'STT' && lot.dateType != 'TETT') {
          return false;
        }

        final days = _daysRemaining(lot.expiryDate, now);

        if (lot.dateType == 'STT' && days < 0) {
          return false;
        }

        return true;
      }).toList();

      if (availableLots.isEmpty) continue;

      // Değerlendirilebilir toplam stok.
      final totalQuantity = availableLots.fold<double>(
        0,
        (total, lot) => total + lot.quantity,
      );

      // Tarih riski hesaplaması.
      double dateRisk = 0;
      int? daysRemaining;
      bool hasExpiredTett = false;

      for (final lot in availableLots) {
        final days = _daysRemaining(lot.expiryDate, now);

        if (daysRemaining == null || days < daysRemaining) {
          daysRemaining = days;
        }

        if (lot.dateType == 'TETT' && days < 0) {
          hasExpiredTett = true;
        }

        // TETT için 3 günlük öncelik toleransı.
        final effectiveDays = lot.dateType == 'TETT' ? days + 3 : days;

        final risk = _normalize(1 - effectiveDays / 7);

        if (risk > dateRisk) {
          dateRisk = risk;
        }
      }

      // Minimum stok seviyesine göre stok fazlalığı.
      double stockRisk = 0.5;

      if (product.minimumStock.isFinite && product.minimumStock > 0) {
        stockRisk = _normalize(
          (totalQuantity - product.minimumStock) / product.minimumStock,
        );
      }

      // Geçmiş hareketlerin ürünle ilişkilendirilmesi.
      final lotIds = productLots
          .where((lot) => lot.unit == product.unit)
          .map((lot) => lot.id)
          .toSet();

      final productMovements = movements
          .where(
            (movement) =>
                lotIds.contains(movement.lotId) &&
                !movement.createdAt.isAfter(now),
          )
          .toList();

      // Son 7 günlük toplam tüketim.
      final recentConsumption = productMovements
          .where(
            (movement) =>
                movement.type == 'consumption' &&
                movement.quantity.isFinite &&
                movement.quantity > 0 &&
                !movement.createdAt.isBefore(sevenDaysAgo),
          )
          .fold<double>(0, (total, movement) => total + movement.quantity);

      // En az 7 günlük hareket geçmişi var mı?
      final hasSufficientHistory = productMovements.any(
        (movement) => !movement.createdAt.isAfter(sevenDaysAgo),
      );

      // Yetersiz geçmişte nötr risk değeri kullanılır.
      double consumptionRisk = 0.5;

      if (hasSufficientHistory) {
        consumptionRisk = _normalize(1 - recentConsumption / totalQuantity);
      }

      // Ağırlıklı tüketim öncelik puanı.
      final priorityScore =
          100 * (0.50 * dateRisk + 0.30 * stockRisk + 0.20 * consumptionRisk);

      results.add({
        'productId': product.id,
        'productName': product.name,
        'unit': product.unit,
        'totalQuantity': totalQuantity,
        'daysRemaining': daysRemaining,
        'dateRisk': dateRisk,
        'stockRisk': stockRisk,
        'consumptionRisk': consumptionRisk,
        'recentConsumption': recentConsumption,
        'hasSufficientHistory': hasSufficientHistory,
        'hasExpiredTett': hasExpiredTett,
        'priorityScore': priorityScore,
        'priorityLevel': _priorityLevel(priorityScore),
      });
    }

    // En yüksek öncelikli ürün ilk sırada gösterilir.
    results.sort((a, b) {
      final comparison = (b['priorityScore'] as double).compareTo(
        a['priorityScore'] as double,
      );

      if (comparison != 0) return comparison;

      final dateComparison = (a['daysRemaining'] as int).compareTo(
        b['daysRemaining'] as int,
      );

      if (dateComparison != 0) return dateComparison;

      return (a['productId'] as String).compareTo(b['productId'] as String);
    });

    return results;
  }
}
