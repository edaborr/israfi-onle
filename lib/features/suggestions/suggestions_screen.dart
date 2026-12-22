import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/widgets.dart';
import '../../models/lot_model.dart';
import '../../models/movement_model.dart';
import '../../models/product_model.dart';
import '../../models/shopping_item_model.dart';
import '../../services/lot_service.dart';
import '../../services/movement_service.dart';
import '../../services/priority_service.dart';
import '../../services/product_service.dart';
import '../../services/shopping_list_service.dart';

class SuggestionsScreen extends StatefulWidget {
  const SuggestionsScreen({super.key, this.refreshTick = 0});

  final int refreshTick;

  @override
  State<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends State<SuggestionsScreen> {
  final ProductService _productService = ProductService();
  final LotService _lotService = LotService();
  final MovementService _movementService = MovementService();
  final PriorityService _priorityService = PriorityService();
  final ShoppingListService _shoppingListService = ShoppingListService();
  final TextEditingController _itemController = TextEditingController();

  String? _loadedWorkspaceId;
  int _loadedTick = -1;
  Future<Map<String, dynamic>>? _dataFuture;

  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _itemController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadData(String workspaceId) async {
    final results = await Future.wait<dynamic>([
      _productService.getProducts(workspaceId),
      _lotService.getLots(workspaceId),
      _movementService.getMovements(workspaceId),
      _shoppingListService.getItems(workspaceId),
    ]);

    final products = results[0] as List<ProductModel>;
    final lots = results[1] as List<LotModel>;
    final movements = results[2] as List<MovementModel>;
    final shoppingItems = results[3] as List<ShoppingItemModel>;

    final priorityRows = _priorityService.calculatePriorities(
      products: products,
      lots: lots,
      movements: movements,
    );

    shoppingItems.sort((a, b) {
      if (a.isPurchased != b.isPurchased) {
        return a.isPurchased ? 1 : -1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });

    return <String, dynamic>{
      'priorityRows': priorityRows,
      'shoppingItems': shoppingItems,
    };
  }

  void _ensureFuture(String workspaceId) {
    if (_loadedWorkspaceId != workspaceId ||
        _loadedTick != widget.refreshTick ||
        _dataFuture == null) {
      _loadedWorkspaceId = workspaceId;
      _loadedTick = widget.refreshTick;
      _dataFuture = _loadData(workspaceId);
    }
  }

  Future<void> _refresh(String workspaceId) async {
    final future = _loadData(workspaceId);
    setState(() {
      _loadedWorkspaceId = workspaceId;
      _loadedTick = widget.refreshTick;
      _dataFuture = future;
      _error = null;
    });
    await future;
  }

  Future<void> _addShoppingItem(String workspaceId) async {
    final name = _itemController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Ürün adı boş olamaz.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final item = ShoppingItemModel(
        id: '',
        name: name,
        isPurchased: false,
        createdAt: DateTime.now(),
      );
      await _shoppingListService.addItem(workspaceId, item);
      _itemController.clear();
      await _refresh(workspaceId);
    } catch (e) {
      if (mounted) {
        setState(() => _error = authErrorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _togglePurchased(
    String workspaceId,
    ShoppingItemModel item,
  ) async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _shoppingListService.updatePurchaseStatus(
        workspaceId,
        item.id,
        !item.isPurchased,
      );
      await _refresh(workspaceId);
    } catch (e) {
      if (mounted) {
        setState(() => _error = authErrorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _deleteItem(String workspaceId, String itemId) async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _shoppingListService.deleteItem(workspaceId, itemId);
      await _refresh(workspaceId);
    } catch (e) {
      if (mounted) {
        setState(() => _error = authErrorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String _formatQty(double value, String unit) {
    final isWhole = value == value.roundToDouble();
    final text = isWhole ? value.toInt().toString() : value.toStringAsFixed(1);
    return '$text $unit';
  }

  String _daysText(int days) {
    if (days < 0) return '${-days} gün geçti';
    if (days == 0) return 'Son gün bugün';
    return '$days gün kaldı';
  }

  String _levelText(String level) {
    if (level == 'high') return 'Yüksek';
    if (level == 'medium') return 'Orta';
    return 'Düşük';
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final workspace = session.activeWorkspace;

    if (workspace == null) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.folder_open_outlined,
          title: 'Çalışma alanı seçilmedi',
        ),
      );
    }

    _ensureFuture(workspace.id);

    return Scaffold(
      appBar: AppBar(title: const Text('İsrafı önleme önerileri')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _dataFuture,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final priorityRows =
              (data?['priorityRows'] as List<dynamic>?)
                  ?.cast<Map<String, dynamic>>() ??
              const <Map<String, dynamic>>[];
          final shoppingItems =
              (data?['shoppingItems'] as List<dynamic>?)
                  ?.cast<ShoppingItemModel>() ??
              const <ShoppingItemModel>[];

          return RefreshIndicator(
            onRefresh: () => _refresh(workspace.id),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_error != null) ...[
                  ErrorBanner(message: _error!),
                  const SizedBox(height: 12),
                ],
                const SectionHeader(title: 'Önce tüketilecek ürünler'),
                const SizedBox(height: 8),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    data == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snapshot.hasError && data == null)
                  Column(
                    children: [
                      ErrorBanner(message: authErrorMessage(snapshot.error!)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => _refresh(workspace.id),
                        child: const Text('Tekrar dene'),
                      ),
                    ],
                  )
                else if (priorityRows.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Öncelikli tüketilecek ürün bulunmuyor.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                else
                  Card(
                    child: Column(
                      children: [
                        for (final row in priorityRows.take(5))
                          ListTile(
                            dense: true,
                            title: Text(row['productName'] as String? ?? ''),
                            subtitle: Text(
                              '${_formatQty((row['totalQuantity'] as num).toDouble(), row['unit'] as String)}'
                              ' · ${_daysText(row['daysRemaining'] as int)}'
                              ' · Puan: ${(row['priorityScore'] as double).round()}'
                              '${row['hasExpiredTett'] == true ? '\nTETT tarihi geçmiş, tüketmeden önce kontrol et.' : ''}',
                            ),
                            trailing: StatusBadge(
                              label: _levelText(row['priorityLevel'] as String),
                              urgent: row['priorityLevel'] == 'high',
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 22),
                const SectionHeader(title: 'Alışveriş listesi'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _itemController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addShoppingItem(workspace.id),
                        decoration: const InputDecoration(
                          hintText: 'Listeye ürün ekle',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      // Tema butonu tam genişlik istiyor; Row içinde sınırlamak gerekir.
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(72, 52),
                      ),
                      onPressed: _submitting
                          ? null
                          : () => _addShoppingItem(workspace.id),
                      child: _submitting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Ekle'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (data != null) ...[
                  if (shoppingItems.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Alışveriş listesi boş.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: [
                          for (final item in shoppingItems)
                            ListTile(
                              leading: IconButton(
                                icon: Icon(
                                  item.isPurchased
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  color: AppColors.primaryGreen,
                                ),
                                onPressed: _submitting
                                    ? null
                                    : () => _togglePurchased(workspace.id, item),
                              ),
                              title: Text(
                                item.name,
                                style: TextStyle(
                                  decoration: item.isPurchased
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                  color: item.isPurchased
                                      ? AppColors.textSecondary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  StatusBadge(
                                    label: item.isPurchased
                                        ? 'Alındı'
                                        : 'Bekliyor',
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: AppColors.alertRed,
                                    ),
                                    onPressed: _submitting
                                        ? null
                                        : () =>
                                            _deleteItem(workspace.id, item.id),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}