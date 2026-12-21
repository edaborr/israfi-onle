import 'package:flutter_test/flutter_test.dart';
import 'package:israfi_onle/models/product_model.dart';
import 'package:israfi_onle/models/lot_model.dart';
import 'package:israfi_onle/services/critical_stock_service.dart';

void main() {
  final service = CriticalStockService();
  final now = DateTime(2026, 12, 21, 12);

  final product = ProductModel(
    id: 'p1',
    name: 'Süt',
    barcode: '',
    unit: 'litre',
    minimumStock: 3,
    unitCost: 10,
    category: 'Test',
    photoUrl: '',
  );

  LotModel lot(double quantity, int days, {String dateType = 'STT'}) {
    return LotModel(
      id: 'lot1',
      productId: product.id,
      quantity: quantity,
      unit: 'litre',
      expiryDate: now.add(Duration(days: days)),
      dateType: dateType,
      batchNumber: 'TEST',
    );
  }

  List<Map<String, dynamic>> calculate(List<LotModel> lots) {
    return service.getCriticalProducts(
      products: [product],
      lots: lots,
      referenceDate: now,
    );
  }

  test('1 - Minimum stok altinda kritik stok', () {
    final results = calculate([lot(1, 5)]);

    expect(results.length, 1);
    expect(results.first['status'], 'critical');
    expect(results.first['missingQuantity'], 2.0);
  });

  test('2 - Sifir stokta urun tukendi', () {
    final results = calculate([lot(0, 5)]);

    expect(results.length, 1);
    expect(results.first['status'], 'outOfStock');
    expect(results.first['missingQuantity'], 3.0);
  });

  test('3 - Minimum stoga esit miktar yeterlidir', () {
    final results = calculate([lot(3, 5)]);

    expect(results, isEmpty);
  });

  test('4 - Minimum stok ustunde uyari verilmez', () {
    final results = calculate([lot(5, 5)]);

    expect(results, isEmpty);
  });

  test('5 - STT gecmis stok hesaba katilmaz', () {
    final results = calculate([lot(5, -1)]);

    expect(results.length, 1);
    expect(results.first['totalQuantity'], 0.0);
    expect(results.first['status'], 'outOfStock');
  });

  test('6 - TETT gecmis stok uyariyla hesaplanir', () {
    final results = calculate([lot(2, -1, dateType: 'TETT')]);

    expect(results.length, 1);
    expect(results.first['totalQuantity'], 2.0);
    expect(results.first['hasExpiredTett'], isTrue);
    expect(results.first['status'], 'critical');
    expect(results.first['missingQuantity'], 1.0);
  });
}
