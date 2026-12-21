import 'package:flutter_test/flutter_test.dart';
import 'package:israfi_onle/models/product_model.dart';
import 'package:israfi_onle/models/lot_model.dart';
import 'package:israfi_onle/models/movement_model.dart';
import 'package:israfi_onle/services/waste_report_service.dart';

void main() {
  final service = WasteReportService();
  final now = DateTime(2026, 12, 21);

  ProductModel product(String id, String name, String unit, double cost) {
    return ProductModel(
      id: id,
      name: name,
      barcode: '',
      unit: unit,
      minimumStock: 1,
      unitCost: cost,
      category: 'Gıda',
      photoUrl: '',
    );
  }

  LotModel lot(String id, String productId, String unit) {
    return LotModel(
      id: id,
      productId: productId,
      quantity: 10,
      unit: unit,
      expiryDate: now,
      dateType: 'STT',
      batchNumber: id,
    );
  }

  MovementModel movement(
    String id,
    String lotId,
    String type,
    double quantity, {
    DateTime? date,
  }) {
    return MovementModel(
      id: id,
      lotId: lotId,
      type: type,
      quantity: quantity,
      userId: 'test_user',
      createdAt: date ?? now,
    );
  }

  final products = [
    product('p1', 'Süt', 'litre', 35),
    product('p2', 'Yumurta', 'adet', 6),
    product('p3', 'Domates', 'kg', 40),
  ];

  final lots = [
    lot('l1', 'p1', 'litre'),
    lot('l2', 'p2', 'adet'),
    lot('l3', 'p3', 'kg'),
  ];

  group('İsraf raporlama testleri', () {
    test('Toplam maddi kayıp doğru hesaplanmalı', () {
      final result = service.calculateWasteReport(
        products: products,
        lots: lots,
        movements: [
          movement('m1', 'l1', 'waste', 2),
          movement('m2', 'l2', 'waste', 3),
          movement('m3', 'l3', 'waste', 1),
        ],
      );

      expect(result['totalWasteCost'], 128);
      expect(result['wasteMovementCount'], 3);
      expect(result['wastedProductCount'], 3);
    });

    test('Sadece israf hareketleri hesaplanmalı', () {
      final result = service.calculateWasteReport(
        products: products,
        lots: lots,
        movements: [
          movement('m1', 'l1', 'waste', 2),
          movement('m2', 'l1', 'consumption', 3),
          movement('m3', 'l1', 'entry', 5),
        ],
      );

      expect(result['totalWasteCost'], 70);
      expect(result['wasteMovementCount'], 1);
    });

    test('Farklı ölçü birimleri ayrı hesaplanmalı', () {
      final result = service.calculateWasteReport(
        products: products,
        lots: lots,
        movements: [
          movement('m1', 'l1', 'waste', 2),
          movement('m2', 'l2', 'waste', 3),
          movement('m3', 'l3', 'waste', 1),
        ],
      );

      expect(result['quantitiesByUnit'], {
        'litre': 2.0,
        'adet': 3.0,
        'kg': 1.0,
      });
    });

    test('Tarih aralığı doğru filtrelenmeli', () {
      final result = service.calculateWasteReport(
        products: products,
        lots: lots,
        movements: [
          movement('m1', 'l1', 'waste', 2, date: DateTime(2026, 12, 10)),
          movement('m2', 'l1', 'waste', 1, date: DateTime(2026, 12, 20)),
        ],
        startDate: DateTime(2026, 12, 15),
        endDate: DateTime(2026, 12, 21),
      );

      expect(result['totalWasteCost'], 35);
      expect(result['wasteMovementCount'], 1);
    });

    test('En maliyetli ürün doğru belirlenmeli', () {
      final result = service.calculateWasteReport(
        products: products,
        lots: lots,
        movements: [
          movement('m1', 'l1', 'waste', 2),
          movement('m2', 'l2', 'waste', 3),
          movement('m3', 'l3', 'waste', 1),
        ],
      );

      expect(result['mostCostlyProduct']['productName'], 'Süt');
    });

    test('Eksik stok partisi raporlanmalı', () {
      final result = service.calculateWasteReport(
        products: products,
        lots: lots,
        movements: [movement('m1', 'l99', 'waste', 2)],
      );

      expect(result['unmatchedMovementCount'], 1);
      expect(result['totalWasteCost'], 0);
    });

    test('Geçersiz maliyet raporlanmalı', () {
      final result = service.calculateWasteReport(
        products: [product('p1', 'Süt', 'litre', -35)],
        lots: lots,
        movements: [movement('m1', 'l1', 'waste', 2)],
      );

      expect(result['unpricedMovementCount'], 1);
      expect(result['totalWasteCost'], 0);
      expect(result['quantitiesByUnit']['litre'], 2);
    });

    test('İsraf yoksa boş rapor dönmeli', () {
      final result = service.calculateWasteReport(
        products: products,
        lots: lots,
        movements: [],
      );

      expect(result['totalWasteCost'], 0);
      expect(result['wasteMovementCount'], 0);
      expect(result['productReports'], isEmpty);
      expect(result['mostCostlyProduct'], isNull);
    });

    test('Geçersiz miktarlar hesaplanmamalı', () {
      final result = service.calculateWasteReport(
        products: products,
        lots: lots,
        movements: [
          movement('m1', 'l1', 'waste', -2),
          movement('m2', 'l1', 'waste', 0),
          movement('m3', 'l1', 'waste', double.nan),
        ],
      );

      expect(result['totalWasteCost'], 0);
      expect(result['wasteMovementCount'], 0);
    });

    test('Geçersiz tarih aralığı reddedilmeli', () {
      expect(
        () => service.calculateWasteReport(
          products: products,
          lots: lots,
          movements: [],
          startDate: DateTime(2026, 12, 21),
          endDate: DateTime(2026, 12, 1),
        ),
        throwsException,
      );
    });
  });
}
