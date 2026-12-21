import 'package:flutter_test/flutter_test.dart';

import 'package:israfi_onle/models/product_model.dart';
import 'package:israfi_onle/models/lot_model.dart';
import 'package:israfi_onle/models/movement_model.dart';
import 'package:israfi_onle/services/priority_service.dart';

void main() {
  final service = PriorityService();
  final now = DateTime(2026, 12, 21, 12);

  ProductModel product(String id) {
    return ProductModel(
      id: id,
      name: id,
      barcode: '',
      unit: 'litre',
      minimumStock: 5,
      unitCost: 10,
      category: 'Test',
      photoUrl: '',
    );
  }

  LotModel lot(
    String id,
    double quantity,
    int days, {
    String dateType = 'STT',
  }) {
    return LotModel(
      id: 'lot_$id',
      productId: id,
      quantity: quantity,
      unit: 'litre',
      expiryDate: now.add(Duration(days: days)),
      dateType: dateType,
      batchNumber: 'TEST',
    );
  }

  MovementModel movement(
    String id,
    double quantity,
    int daysAgo, {
    String type = 'consumption',
  }) {
    return MovementModel(
      id: '${id}_${daysAgo}_$type',
      lotId: 'lot_$id',
      type: type,
      quantity: quantity,
      userId: 'test_user',
      createdAt: now.subtract(Duration(days: daysAgo)),
    );
  }

  List<Map<String, dynamic>> calculate(
    List<ProductModel> products,
    List<LotModel> lots, [
    List<MovementModel> movements = const [],
  ]) {
    return service.calculatePriorities(
      products: products,
      lots: lots,
      movements: movements,
      referenceDate: now,
    );
  }

  test('1 - Tarihi yakin urun daha onceliklidir', () {
    final results = calculate(
      [product('A'), product('B')],
      [lot('A', 5, 1), lot('B', 5, 6)],
    );

    expect(results.first['productId'], 'A');
    expect(
      results.first['priorityScore'],
      greaterThan(results.last['priorityScore']),
    );
  });

  test('2 - Stok fazlaligi onceligi artirir', () {
    final results = calculate(
      [product('A'), product('B')],
      [lot('A', 10, 3), lot('B', 5, 3)],
    );

    expect(results.first['productId'], 'A');
    expect(results.first['stockRisk'], 1.0);
    expect(results.last['stockRisk'], 0.0);
  });

  test('3 - Dusuk tuketim hizi onceligi artirir', () {
    final results = calculate(
      [product('A'), product('B')],
      [lot('A', 10, 3), lot('B', 10, 3)],
      [
        movement('A', 10, 10, type: 'entry'),
        movement('B', 10, 10, type: 'entry'),
        movement('A', 1, 2),
        movement('B', 8, 2),
      ],
    );

    expect(results.first['productId'], 'A');
    expect(results.first['consumptionRisk'], closeTo(0.9, 0.000001));
    expect(results.last['consumptionRisk'], closeTo(0.2, 0.000001));
  });

  test('4 - STT gecmis urun onerilmez', () {
    final results = calculate([product('A')], [lot('A', 5, -1)]);

    expect(results, isEmpty);
  });

  test('5 - TETT gecmis urun uyari bilgisiyle gelir', () {
    final results = calculate(
      [product('A')],
      [lot('A', 5, -1, dateType: 'TETT')],
    );

    expect(results.length, 1);
    expect(results.first['hasExpiredTett'], isTrue);
    expect(results.first['daysRemaining'], -1);
  });

  test('6 - Sifir stoklu urun onerilmez', () {
    final results = calculate([product('A')], [lot('A', 0, 2)]);

    expect(results, isEmpty);
  });

  test('7 - Yetersiz gecmiste notr risk kullanilir', () {
    final results = calculate([product('A')], [lot('A', 5, 2)]);

    expect(results.first['hasSufficientHistory'], isFalse);
    expect(results.first['consumptionRisk'], 0.5);
  });

  test('8 - Oncelik puani 0 ile 100 arasindadir', () {
    final results = calculate(
      [product('A'), product('B'), product('C')],
      [lot('A', 100, 0), lot('B', 1, 30), lot('C', 10, -5, dateType: 'TETT')],
      [
        movement('A', 100, 10, type: 'entry'),
        movement('B', 10, 10, type: 'entry'),
        movement('B', 9, 2),
      ],
    );

    expect(results.length, 3);

    for (final result in results) {
      expect(result['priorityScore'], inInclusiveRange(0, 100));
    }
  });
}
