import '../models/product_model.dart';
import '../models/lot_model.dart';
import '../models/movement_model.dart';

import 'product_service.dart';
import 'lot_service.dart';
import 'movement_service.dart';

class WasteReportService {
  Future<Map<String, dynamic>> getWasteReport({
    required String workspaceId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final productsFuture =
        ProductService().getProducts(workspaceId);

    final lotsFuture =
        LotService().getLots(workspaceId);

    final movementsFuture =
        MovementService().getMovements(workspaceId);

    final (products, lots, movements) = await (
      productsFuture,
      lotsFuture,
      movementsFuture,
    ).wait;

    return calculateWasteReport(
      products: products,
      lots: lots,
      movements: movements,
      startDate: startDate,
      endDate: endDate,
    );
  }

  Map<String, dynamic> calculateWasteReport({
    required List<ProductModel> products,
    required List<LotModel> lots,
    required List<MovementModel> movements,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    if (startDate != null && endDate != null && startDate.isAfter(endDate)) {
      throw Exception('Geçersiz tarih aralığı.');
    }

    final productMap = {for (final product in products) product.id: product};

    final lotMap = {for (final lot in lots) lot.id: lot};

    final quantitiesByUnit = <String, double>{};
    final productReports = <String, Map<String, dynamic>>{};

    double totalWasteCost = 0;
    int wasteMovementCount = 0;
    int unmatchedMovementCount = 0;
    int unpricedMovementCount = 0;

    for (final movement in movements) {
      // Sadece israf hareketlerini değerlendir.
      if (movement.type != 'waste') continue;

      if (!movement.quantity.isFinite || movement.quantity <= 0) {
        continue;
      }

      // Tarih aralığı kontrolü.
      if (startDate != null && movement.createdAt.isBefore(startDate)) {
        continue;
      }

      if (endDate != null && movement.createdAt.isAfter(endDate)) {
        continue;
      }

      wasteMovementCount++;

      final lot = lotMap[movement.lotId];

      if (lot == null) {
        unmatchedMovementCount++;
        continue;
      }

      final product = productMap[lot.productId];

      if (product == null || product.unit != lot.unit) {
        unmatchedMovementCount++;
        continue;
      }

      final quantity = movement.quantity;

      // Ölçü birimine göre israf miktarı.
      quantitiesByUnit[lot.unit] = (quantitiesByUnit[lot.unit] ?? 0) + quantity;

      // Tahmini maddi kayıp.
      double wasteCost = 0;

      if (product.unitCost.isFinite && product.unitCost >= 0) {
        wasteCost = quantity * product.unitCost;
        totalWasteCost += wasteCost;
      } else {
        unpricedMovementCount++;
      }

      // Ürün bazında raporlama.
      final report = productReports.putIfAbsent(
        product.id,
        () => {
          'productId': product.id,
          'productName': product.name,
          'category': product.category,
          'unit': product.unit,
          'wasteQuantity': 0.0,
          'wasteCost': 0.0,
          'movementCount': 0,
        },
      );

      report['wasteQuantity'] = (report['wasteQuantity'] as double) + quantity;

      report['wasteCost'] = (report['wasteCost'] as double) + wasteCost;

      report['movementCount'] = (report['movementCount'] as int) + 1;
    }

    // En fazla maddi kayba neden olan ürün ilk sırada.
    final sortedReports = productReports.values.toList();

    sortedReports.sort(
      (a, b) => (b['wasteCost'] as double).compareTo(a['wasteCost'] as double),
    );

    return {
      'totalWasteCost': totalWasteCost,
      'quantitiesByUnit': quantitiesByUnit,
      'wasteMovementCount': wasteMovementCount,
      'wastedProductCount': sortedReports.length,
      'unmatchedMovementCount': unmatchedMovementCount,
      'unpricedMovementCount': unpricedMovementCount,
      'productReports': sortedReports,
      'mostCostlyProduct': sortedReports.isEmpty ? null : sortedReports.first,
    };
  }
}
