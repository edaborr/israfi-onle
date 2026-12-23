import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/widgets.dart';
import '../../services/waste_report_service.dart';
import '../../models/lot_model.dart';
import '../../models/movement_model.dart';
import '../../models/product_model.dart';
import '../../models/shopping_item_model.dart';
import '../../services/critical_stock_service.dart';
import '../../services/hybrid_recipe_service.dart';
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
  final CriticalStockService _criticalStockService = CriticalStockService();
  final ShoppingListService _shoppingListService = ShoppingListService();
  final HybridRecipeService _hybridRecipeService = HybridRecipeService();

  final TextEditingController _itemController = TextEditingController();

  String? _loadedWorkspaceId;
  int _loadedTick = -1;
  Future<Map<String, dynamic>>? _dataFuture;

    bool _submitting = false;
  String? _error;

  bool _recipesLoading = false;
  Map<String, dynamic>? _recipes;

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

    final products = (results[0] as List<ProductModel>)
        .where((product) => !product.archived)
        .toList();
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
      'criticalRows': _criticalStockService.getCriticalProducts(
        products: products,
        lots: lots,
      ),
      'shoppingItems': shoppingItems,
      'products': products,
      'lots': lots,
      'movements': movements,
    };
  }

    void _ensureFuture(String workspaceId) {
    if (_loadedWorkspaceId != null && _loadedWorkspaceId != workspaceId) {
      _recipes = null;
    }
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

  Future<void> _addCriticalItem(String workspaceId, String name) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _submitting = true);

    try {
      await _shoppingListService.addItem(
        workspaceId,
        ShoppingItemModel(
          id: '',
          name: name,
          isPurchased: false,
          createdAt: DateTime.now(),
        ),
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('$name alışveriş listesine eklendi.')),
      );
      await _refresh(workspaceId);
    } catch (e) {
      final text = e.toString();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            text.startsWith('Exception: ')
                ? text.substring('Exception: '.length)
                : authErrorMessage(e),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _buildCriticalSection(
    String workspaceId,
    List<Map<String, dynamic>> rows,
    List<ShoppingItemModel> shoppingItems,
  ) {
    final pending = {
      for (final item in shoppingItems)
        if (!item.isPurchased) item.name.trim().toLowerCase(),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Kritik stok'),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              for (final row in rows)
                ListTile(
                  dense: true,
                  title: Text(row['productName'] as String),
                  subtitle: Text(
                    row['status'] == 'outOfStock'
                        ? 'Stok bitti'
                        : 'Kalan: ${_formatQty((row['totalQuantity'] as num).toDouble(), row['unit'] as String)}'
                              ' · En az: ${_formatQty((row['minimumStock'] as num).toDouble(), row['unit'] as String)}',
                  ),
                  trailing:
                      pending.contains(
                        (row['productName'] as String).trim().toLowerCase(),
                      )
                      ? const StatusBadge(label: 'Listede')
                      : TextButton(
                          onPressed: _submitting
                              ? null
                              : () => _addCriticalItem(
                                  workspaceId,
                                  row['productName'] as String,
                                ),
                          child: const Text('Listeye ekle'),
                        ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }

  String _formatQty(double value, String unit) {
    final isWhole = value == value.roundToDouble();

    final text = isWhole
        ? value.toInt().toString()
        : value.toStringAsFixed(1);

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

  void _showSavedRecipeDetails(Map<String, dynamic> recipe) {
    final name = recipe['recipeName'] as String? ?? 'Tarif';
    final description = recipe['description'] as String? ?? '';
    final instructions = recipe['instructions'];

    final matchedIngredients =
        (recipe['matchedIngredients'] as List<dynamic>?)
            ?.map((item) => item.toString())
            .toList() ??
        <String>[];

    final missingIngredients =
        (recipe['missingIngredients'] as List<dynamic>?)
            ?.map((item) => item.toString())
            .toList() ??
        <String>[];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _RecipeDetailSheet(
          title: name,
          description: description,
          matchedIngredients: matchedIngredients,
          missingIngredients: missingIngredients,
          instructions: instructions,
        );
      },
    );
  }

  void _showAiRecipeDetails(String recipe) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _AiRecipeDetailSheet(recipe: recipe);
      },
    );
  }

    Future<void> _loadRecipes(Map<String, dynamic> data) async {
    setState(() {
      _recipesLoading = true;
      _recipes = null;
    });

    try {
      final result = await _hybridRecipeService
          .getRecipeSuggestions(
            products: (data['products'] as List<dynamic>).cast<ProductModel>(),
            lots: (data['lots'] as List<dynamic>).cast<LotModel>(),
            movements:
                (data['movements'] as List<dynamic>).cast<MovementModel>(),
          )
          .timeout(const Duration(seconds: 45));

      if (!mounted) return;
      setState(() => _recipes = Map<String, dynamic>.from(result));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _recipes = <String, dynamic>{
          'savedRecipes': <Map<String, dynamic>>[],
          'aiRecipe': null,
          'aiError': 'Tarif önerisi alınamadı. Biraz sonra tekrar deneyin.',
        };
      });
    } finally {
      if (mounted) setState(() => _recipesLoading = false);
    }
  }

  Widget _buildRecipeArea(Map<String, dynamic>? data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_recipes == null) ...[
          const SectionHeader(title: 'Tarif önerileri'),
          const SizedBox(height: 10),
        ],
        if (_recipesLoading)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tarifler hazırlanıyor, birkaç saniye sürebilir.',
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          _buildRecipeSection(_recipes),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: data == null ? null : () => _loadRecipes(data),
            icon: const Icon(Icons.auto_awesome),
            label: Text(_recipes == null ? 'Tarif öner' : 'Yeni öneri iste'),
          ),
        ],
        const SizedBox(height: 8),
        const Text(
          'Tarifler stoğunuza göre oluşturulur. Yapay zekâ çıktıları hatalı '
          'olabilir. Uygulama hiçbir ürünün veya tarifin güvenli olduğunu '
          'garanti etmez, tüketmeden önce ürünleri kendiniz kontrol edin.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildRecipeSection(Map<String, dynamic>? recipeSuggestions) {
    if (recipeSuggestions == null) {
      return const SizedBox.shrink();
    }

    final savedRecipes =
        (recipeSuggestions['savedRecipes'] as List<dynamic>?)
            ?.cast<Map<String, dynamic>>() ??
        const <Map<String, dynamic>>[];

    final aiRecipe = recipeSuggestions['aiRecipe'] as String?;

    final savedRecipeError =
        recipeSuggestions['savedRecipeError'] as String?;

    final aiError = recipeSuggestions['aiError'] as String?;

    if (savedRecipes.isEmpty && aiRecipe == null) {
      final message =
          aiError ??
          savedRecipeError ??
          'Stoktaki ürünlerle eşleşen bir tarif bulunamadı.';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Tarif önerileri'),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                message,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Tarif önerileri'),
        const SizedBox(height: 10),

        // Firebase'deki kayıtlı tarifler.
        if (savedRecipes.isNotEmpty)
          for (final recipe in savedRecipes.take(3))
            _SavedRecipeCard(
              recipe: recipe,
              onTap: () => _showSavedRecipeDetails(recipe),
            ),

        // Gemini tarafından oluşturulan tarif.
        if (aiRecipe != null) ...[
          if (savedRecipes.isNotEmpty) const SizedBox(height: 10),
          _AiRecipeCard(
            recipeText: aiRecipe,
            onTap: () => _showAiRecipeDetails(aiRecipe),
          ),
        ],

        if (aiRecipe == null && aiError != null) ...[
          const SizedBox(height: 8),
          Text(
            aiError,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildHeroCard(List<Map<String, dynamic>> rows) {
    final row = rows.first;
    final name = row['productName'] as String? ?? '';
    final now = DateTime.now();
    final date = DateTime(
      now.year,
      now.month,
      now.day + (row['daysRemaining'] as int),
    );
    final dateText =
        '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.${date.year}';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.peach,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.alertRed,
                child: Icon(Icons.priority_high, color: AppColors.white),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Önce bu partiyi tüket',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              ProductVisual(name: name, width: 96, height: 96),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$name ürününün en yakın tarihli partisinin son günü '
                      '$dateText.',
                      style: const TextStyle(height: 1.4),
                    ),
                    if (row['hasExpiredTett'] == true)
                      const Text(
                        'TETT tarihi geçmiş, tüketmeden önce kontrol et.',
                      ),
                    TextButton(
                      onPressed: () => _showPriorityDetails(rows),
                      child: const Text('Detayları Gör  ›'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showPriorityDetails(List<Map<String, dynamic>> rows) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const SectionHeader(title: 'Önce tüketilecek ürünler'),
              for (final row in rows.take(5)) _buildPriorityRow(row),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriorityRow(Map<String, dynamic> row) {
    final name = row['productName'] as String? ?? '';
    final score = row['priorityScore'] as double;
    final level = row['priorityLevel'] as String;
    final color = level == 'high'
        ? AppColors.alertRed
        : level == 'medium'
        ? AppColors.statusOrange
        : AppColors.statusGreen;
    final quantity = _formatQty(
      (row['totalQuantity'] as num).toDouble(),
      row['unit'] as String,
    );

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ProductVisual(name: name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '$quantity · ${_daysText(row['daysRemaining'] as int)}'
                  ' · Puan: ${score.round()}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (row['hasExpiredTett'] == true)
                  const Text(
                    'TETT tarihi geçmiş, tüketmeden önce kontrol et.',
                    style: TextStyle(fontSize: 12),
                  ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: (score / 100).clamp(0.0, 1.0),
                  minHeight: 3,
                  color: color,
                  backgroundColor: AppColors.border,
                  borderRadius: BorderRadius.circular(6),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 64,
            child: Align(
              alignment: Alignment.centerRight,
              child: StatusBadge(
                label: _levelText(level),
                urgent: level == 'high',
              ),
            ),
          ),
        ],
      ),
    );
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
      appBar: AppBar(
        title: const Text('İsrafı önleme önerileri'),
      ),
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

           

          final criticalRows =
              (data?['criticalRows'] as List<dynamic>?)
                  ?.cast<Map<String, dynamic>>() ??
              const <Map<String, dynamic>>[];

          return RefreshIndicator(
            onRefresh: () => _refresh(workspace.id),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_error != null) ...[
                  ErrorBanner(message: _error!),
                  const SizedBox(height: 12),
                ],

                if (snapshot.connectionState == ConnectionState.waiting &&
                    data == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (snapshot.hasError && data == null)
                  Column(
                    children: [
                      ErrorBanner(
                        message: authErrorMessage(snapshot.error!),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => _refresh(workspace.id),
                        child: const Text('Tekrar dene'),
                      ),
                    ],
                  )
                else if (priorityRows.isNotEmpty)
                  _buildHeroCard(priorityRows)
                else
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Öncelikli tüketilecek ürün bulunmuyor.'),
                    ),
                  ),
                const SizedBox(height: 16),

               _buildRecipeArea(data),
                const SizedBox(height: 22),

                const SectionHeader(
                  title: 'Alışveriş listesi',
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _itemController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) =>
                            _addShoppingItem(workspace.id),
                        decoration: const InputDecoration(
                          hintText: 'Listeye ürün ekle',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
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
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Ekle'),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (data != null)
                  if (shoppingItems.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Alışveriş listesi boş.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                          ),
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
                                    : () => _togglePurchased(
                                          workspace.id,
                                          item,
                                        ),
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
                                        : () => _deleteItem(
                                              workspace.id,
                                              item.id,
                                            ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                const SizedBox(height: 22),
                if (criticalRows.isNotEmpty)
                  _buildCriticalSection(
                    workspace.id,
                    criticalRows,
                    shoppingItems,
                  ),
                if (session.canManageProducts)
                  _MonthBanner(
                    key: ValueKey('${workspace.id}-${widget.refreshTick}'),
                    workspaceId: workspace.id,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Tarif adına uyan yemek fotoğrafı; yoksa ana malzemenin fotoğrafı.
String _recipeImage(String title) {
  final t = title.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
  const dishes = {
    'meyve salata': 'd_fruit',
    'salata': 'd_salad',
    'mercimek çorba': 'd_lentil',
    'çorba': 'd_soup',
    'menemen': 'd_menemen',
    'omlet': 'd_omelet',
    'tost': 'd_toast',
    'sandviç': 'd_toast',
    'börek': 'd_borek',
    'böreğ': 'd_borek',
    'krep': 'd_crepe',
    'pankek': 'd_crepe',
    'sütlaç': 'd_sutlac',
    'muhallebi': 'd_sutlac',
    'makarna': 'd_pasta',
    'spagetti': 'd_pasta',
    'bulgur': 'd_bulgur',
    'pilav': 'd_rice',
    'köfte': 'd_kofte',
    'tavuk': 'd_chicken',
    'balık': 'd_fish',
    'yulaf': 'd_oat',
    'sebze': 'd_veg',
    'güveç': 'd_veg',
    'türlü': 'd_veg',
    'yemeğ': 'd_veg',
    'sote': 'd_veg',
  };
  for (final dish in dishes.entries) {
    if (t.contains(dish.key)) return dish.value;
  }
  final key = productImageKey(title);
  return key.isEmpty ? 'd_veg' : key;
}

/// Bu ayki israfı geçen ayın aynı günleriyle karşılaştırır.
class _MonthBanner extends StatefulWidget {
  const _MonthBanner({super.key, required this.workspaceId});

  final String workspaceId;

  @override
  State<_MonthBanner> createState() => _MonthBannerState();
}

class _MonthBannerState extends State<_MonthBanner> {
  late final Future<String> _text = _load();

  Future<String> _load() async {
    final now = DateTime.now();
    Future<double> cost(DateTime start, DateTime end) async {
      final report = await WasteReportService().getWasteReport(
        workspaceId: widget.workspaceId,
        startDate: start,
        endDate: end,
      );
      return report['totalWasteCost'] as double;
    }

    final current = await cost(DateTime(now.year, now.month), now);
    final lastDay = DateTime(now.year, now.month, 0).day;
    final previous = await cost(
      DateTime(now.year, now.month - 1),
      DateTime(
        now.year,
        now.month - 1,
        now.day > lastDay ? lastDay : now.day,
        23,
        59,
        59,
      ),
    );

    if (previous > 0 && current < previous) {
      final percent = ((previous - current) / previous * 100).round();
      return 'Bu ay %$percent daha az gıda israfı yaptınız!';
    }
    return 'Bu ayki israf tutarı: '
        '${current.toStringAsFixed(2).replaceAll('.', ',')} ₺';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _text,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Card(
            color: AppColors.lightGreen,
            child: ListTile(
              leading: const Icon(
                Icons.bar_chart,
                color: AppColors.primaryGreen,
              ),
              title: Text(snapshot.data!, style: const TextStyle(fontSize: 13)),
            ),
          ),
        );
      },
    );
  }
}

class _SavedRecipeCard extends StatelessWidget {
  const _SavedRecipeCard({
    required this.recipe,
    required this.onTap,
  });

  final Map<String, dynamic> recipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = recipe['recipeName'] as String? ?? 'Tarif';

    final description =
        recipe['description'] as String? ??
        'Stoktaki ürünlerinizle hazırlanabilecek bir tarif.';

    final matchPercentage =
        (recipe['matchPercentage'] as num?)?.round() ?? 0;

    final hasAllIngredients =
        recipe['hasAllIngredients'] == true;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ProductVisual(
                name: '',
                imageKey: _recipeImage(name),
                width: 86,
                height: 86,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hasAllIngredients
                          ? 'Tüm malzemeler stokta · %$matchPercentage eşleşme'
                          : 'Alınacaklar: '
                              '${(recipe['missingIngredients'] as List<dynamic>? ?? const []).join(', ')}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiRecipeCard extends StatelessWidget {
  const _AiRecipeCard({
    required this.recipeText,
    required this.onTap,
  });

  final String recipeText;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ProductVisual(
                name: '',
                imageKey: _recipeImage(recipeText.trim().split('\n').first),
                width: 86,
                height: 86,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipeText.trim().split('\n').first,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Yapay zekâ önerisi, stoklarınıza göre.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tarifi Gör  ›',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecipeDetailSheet extends StatelessWidget {
  const _RecipeDetailSheet({
    required this.title,
    required this.description,
    required this.matchedIngredients,
    required this.missingIngredients,
    required this.instructions,
  });

  final String title;
  final String description;
  final List<String> matchedIngredients;
  final List<String> missingIngredients;
  final dynamic instructions;

  @override
  Widget build(BuildContext context) {
    final instructionList = instructions is List
        ? instructions
              .map((item) => item.toString())
              .toList()
        : <String>[];

    return SafeArea(
      child: Container(
        constraints: const BoxConstraints(
          maxHeight: 650,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFFF8F6ED),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            20,
            14,
            20,
            28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ProductVisual(
                name: '',
                imageKey: _recipeImage(title),
                width: double.infinity,
                height: 300,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              const Text(
                'Stoktaki malzemeler',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (matchedIngredients.isEmpty)
                const Text(
                  'Eşleşen malzeme bulunamadı.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                )
              else
                ...matchedIngredients.map(
                  (ingredient) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(ingredient),
                        ),
                      ],
                    ),
                  ),
                ),
              if (missingIngredients.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'Eksik malzemeler',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ...missingIngredients.map(
                  (ingredient) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.remove_circle_outline,
                          size: 18,
                          color: AppColors.alertRed,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(ingredient),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (instructionList.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'Hazırlanışı',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ...instructionList.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.key + 1}.',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(entry.value),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AiRecipeDetailSheet extends StatelessWidget {
  const _AiRecipeDetailSheet({
    required this.recipe,
  });

  final String recipe;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: const BoxConstraints(
          maxHeight: 650,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFFF8F6ED),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            20,
            14,
            20,
            28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ProductVisual(
                name: '',
                imageKey: _recipeImage(recipe.trim().split('\n').first),
                width: double.infinity,
                height: 300,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Yapay zekâ tarif önerisi',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(
                    alpha: 0.08,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: AppColors.primaryGreen,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                                            child: Text(
                        'Bu tarif mevcut stoklarınıza göre yapay zekâ tarafından '
                        'oluşturuldu. Hatalı olabilir ve ürünün güvenli olduğunu '
                        'garanti etmez. Tüketmeden önce ürünleri kendiniz kontrol edin.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SelectableText(
                recipe,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}