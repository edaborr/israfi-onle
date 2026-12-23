import '../../models/lot_model.dart';
import '../../models/movement_model.dart';
import '../../models/product_model.dart';
import '../../models/shopping_item_model.dart';
import '../../services/critical_stock_service.dart';
import '../../services/lot_service.dart';
import '../../services/movement_service.dart';
import '../../services/priority_service.dart';
import '../../services/product_service.dart';
import '../../services/shopping_list_service.dart';

class HomePriorityItem {
  const HomePriorityItem({
    required this.productId,
    required this.productName,
    required this.unit,
    required this.totalQuantity,
    required this.daysRemaining,
    required this.priorityScore,
    required this.priorityLevel,
    required this.hasExpiredTett,
    this.photoUrl = '',
  });

  final String productId;
  final String productName;
  final String unit;
  final double totalQuantity;
  final int daysRemaining;
  final double priorityScore;
  final String priorityLevel;
  final bool hasExpiredTett;
  final String photoUrl;
}

class HomeSummaryData {
  const HomeSummaryData({
    required this.totalProducts,
    required this.toConsumeCount,
    required this.shoppingCount,
    required this.criticalCount,
    required this.priorityItems,
    required this.shoppingPreview,
  });

  final int totalProducts;
  final int toConsumeCount;
  final int shoppingCount;
  final int criticalCount;
  final List<HomePriorityItem> priorityItems;
  final List<ShoppingItemModel> shoppingPreview;
}

class HomeSummaryLoader {
  HomeSummaryLoader({
    ProductService? productService,
    LotService? lotService,
    MovementService? movementService,
    ShoppingListService? shoppingListService,
    PriorityService? priorityService,
    CriticalStockService? criticalStockService,
  })  : _productService = productService ?? ProductService(),
        _lotService = lotService ?? LotService(),
        _movementService = movementService ?? MovementService(),
        _shoppingListService = shoppingListService ?? ShoppingListService(),
        _priorityService = priorityService ?? PriorityService(),
        _criticalStockService = criticalStockService ?? CriticalStockService();

  final ProductService _productService;
  final LotService _lotService;
  final MovementService _movementService;
  final ShoppingListService _shoppingListService;
  final PriorityService _priorityService;
  final CriticalStockService _criticalStockService;

  Future<HomeSummaryData> load(String workspaceId) async {
    final results = await Future.wait<dynamic>([
      _productService.getProducts(workspaceId),
      _lotService.getLots(workspaceId),
      _movementService.getMovements(workspaceId),
      _shoppingListService.getItems(workspaceId),
    ]);

    final products = (results[0] as List<ProductModel>)
        .where((product) => !product.archived)
        .toList();
    final lots = results[1] as List<LotModel>;
    final movements = results[2] as List<MovementModel>;
    final shoppingItems = results[3] as List<ShoppingItemModel>;

    final productMap = {for (final p in products) p.id: p};

    final rawPriorities = _priorityService.calculatePriorities(
      products: products,
      lots: lots,
      movements: movements,
    );

    final priorityItems = rawPriorities.map((row) {
      final productId = row['productId'] as String;
      final product = productMap[productId];
      final days = (row['daysRemaining'] as num?)?.toInt() ?? 999;
      final score = (row['priorityScore'] as num?)?.toDouble() ?? 0;
      final level = (row['priorityLevel'] as String?) ?? 'low';
      final expiredTett = (row['hasExpiredTett'] as bool?) ?? false;

      return HomePriorityItem(
        productId: productId,
        productName: (row['productName'] as String?) ?? product?.name ?? '',
        unit: (row['unit'] as String?) ?? product?.unit ?? '',
        totalQuantity: (row['totalQuantity'] as num?)?.toDouble() ?? 0,
        daysRemaining: days,
        priorityScore: score,
        priorityLevel: level,
        hasExpiredTett: expiredTett,
        photoUrl: product?.photoUrl ?? '',
      );
    }).toList();

    final toConsumeCount = priorityItems.where((item) {
      return item.priorityLevel == 'high' ||
          item.hasExpiredTett ||
          item.daysRemaining <= 2;
    }).length;

    final criticalProducts = _criticalStockService.getCriticalProducts(
      products: products,
      lots: lots,
    );

    final pendingShopping = shoppingItems
        .where((item) => !item.isPurchased)
        .toList();

    return HomeSummaryData(
      totalProducts: products.length,
      toConsumeCount: toConsumeCount,
      shoppingCount: pendingShopping.length,
      criticalCount: criticalProducts.length,
      priorityItems: priorityItems,
      shoppingPreview: pendingShopping.take(4).toList(),
    );
  }
}