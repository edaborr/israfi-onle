import 'dart:ui' as ui show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/widgets.dart';
import '../../models/lot_model.dart';
import '../../models/product_model.dart';
import '../../services/lot_service.dart';
import '../../services/product_service.dart';
import 'product_detail_sheet.dart';

const _linen = Color(0xFFEFE4D2);
const _forest = Color(0xFF183E2D);
const _softShadow = Color(0x624D361F);

class _StockEntry {
  const _StockEntry({
    required this.product,
    required this.lots,
    required this.totalQuantity,
    required this.lotCount,
    this.earliestExpiry,
  });

  final ProductModel product;
  final List<LotModel> lots;
  final double totalQuantity;
  final int lotCount;
  final DateTime? earliestExpiry;
}

class StockScreen extends StatefulWidget {
  const StockScreen({super.key, this.refreshTick = 0});

  final int refreshTick;

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final ProductService _productService = ProductService();
  final LotService _lotService = LotService();
  final TextEditingController _searchController = TextEditingController();

  String? _loadedWorkspaceId;
  int _loadedTick = -1;
  Future<List<_StockEntry>>? _stockFuture;

  String _searchQuery = '';
  String _selectedCategory = 'Tümü';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<_StockEntry>> _loadEntries(String workspaceId) async {
    final results = await Future.wait<dynamic>([
      _productService.getProducts(workspaceId),
      _lotService.getLots(workspaceId),
    ]);

    final products = (results[0] as List<ProductModel>)
        .where((product) => !product.archived)
        .toList();
    final lots = results[1] as List<LotModel>;

    final lotsByProduct = <String, List<LotModel>>{};
    for (final lot in lots) {
      lotsByProduct.putIfAbsent(lot.productId, () => []).add(lot);
    }

    final entries = products.map((product) {
      final productLots = lotsByProduct[product.id] ?? const <LotModel>[];
      double totalQty = 0;
      DateTime? earliest;

      for (final lot in productLots) {
        totalQty += lot.quantity;
        // Tükenmiş partinin tarihi dikkate alınmaz.
        if (lot.quantity <= 0) continue;
        final exp = lot.expiryDate;
        if (earliest == null || exp.isBefore(earliest)) {
          earliest = exp;
        }
      }

      return _StockEntry(
        product: product,
        lots: productLots,
        totalQuantity: totalQty,
        lotCount: productLots.length,
        earliestExpiry: earliest,
      );
    }).toList();

    entries.sort(
      (a, b) => a.product.name.toLowerCase().compareTo(b.product.name.toLowerCase()),
    );
    return entries;
  }

  void _ensureFuture(String workspaceId) {
    if (_loadedWorkspaceId != workspaceId ||
        _loadedTick != widget.refreshTick ||
        _stockFuture == null) {
      _loadedWorkspaceId = workspaceId;
      _loadedTick = widget.refreshTick;
      _stockFuture = _loadEntries(workspaceId);
    }
  }

  Future<void> _refresh(String workspaceId) async {
    final future = _loadEntries(workspaceId);
    setState(() {
      _loadedWorkspaceId = workspaceId;
      _loadedTick = widget.refreshTick;
      _stockFuture = future;
    });
    await future;
  }

  String _formatQuantity(double value, String unit) {
    final isWhole = value == value.roundToDouble();
    final formatted =
        isWhole ? value.toInt().toString() : value.toStringAsFixed(1);
    return '$formatted $unit';
  }

  String _formatExpiry(DateTime? expiry) {
    if (expiry == null) return 'Parti yok';
    return '${expiry.day.toString().padLeft(2, '0')}.'
        '${expiry.month.toString().padLeft(2, '0')}.${expiry.year}';
  }

  /// Bugünden itibaren kalan gün; tarih yoksa null.
  int? _daysLeft(_StockEntry entry) {
    final exp = entry.earliestExpiry;
    if (exp == null) return null;
    final now = DateTime.now();
    return DateTime.utc(exp.year, exp.month, exp.day)
        .difference(DateTime.utc(now.year, now.month, now.day))
        .inDays;
  }

  Color _statusColor(_StockEntry entry) {
    if (entry.product.minimumStock > 0 &&
        entry.totalQuantity <= entry.product.minimumStock) {
      return AppColors.alertRed;
    }
    final exp = entry.earliestExpiry;
    if (exp != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final diff = DateTime(exp.year, exp.month, exp.day).difference(today).inDays;
      if (diff <= 1) return AppColors.alertRed;
      if (diff <= 3) return AppColors.statusOrange;
    }
    return AppColors.statusGreen;
  }

  Future<void> _openAddProductSheet(String workspaceId) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AddProductSheet(
        workspaceId: workspaceId,
        productService: _productService,
      ),
    );

    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ürün eklendi.')),
      );
      await _refresh(workspaceId);
    }
  }

  void _showArchivedMessage(String workspaceId, ProductModel product) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text('${product.name} listeden kaldırıldı.'),
        showCloseIcon: true,
        action: SnackBarAction(
          label: 'Geri al',
          onPressed: () async {
            try {
              await _productService.setArchived(workspaceId, product.id, false);
              if (mounted) await _refresh(workspaceId);
            } catch (e) {
              messenger.showSnackBar(
                SnackBar(content: Text(authErrorMessage(e))),
              );
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final workspace = session.activeWorkspace;

    if (workspace == null) {
      return const Scaffold(
        backgroundColor: _linen,
        body: EmptyState(
          icon: Icons.folder_open_outlined,
          title: 'Çalışma alanı seçilmedi',
        ),
      );
    }

    _ensureFuture(workspace.id);

    return Scaffold(
      backgroundColor: _linen,
      appBar: AppBar(
        backgroundColor: _linen,
        foregroundColor: _forest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        toolbarHeight: 64,
        title: const Text(
          'Stoklarım',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
        ),
        flexibleSpace: SafeArea(
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 18),
              child: Image.asset(
                'assets/images/olive_branch.png',
                width: 62,
                height: 62,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                opacity: const AlwaysStoppedAnimation<double>(0.86),
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: !session.canManageProducts
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openAddProductSheet(workspace.id),
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              icon: const Icon(Icons.add),
              label: const Text(
                'Ürün ekle',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
      body: FutureBuilder<List<_StockEntry>>(
        future: _stockFuture,
        builder: (context, snapshot) {
          final allEntries = snapshot.data ?? const <_StockEntry>[];
          final categories = <String>{
            'Tümü',
            'Yaklaşan',
            'Tarihi geçti',
            for (final e in allEntries)
              if (e.product.category.trim().isNotEmpty &&
                  e.product.category.trim() != 'Genel')
                e.product.category.trim(),
          }.toList();

          final filtered = allEntries.where((entry) {
            final days = _daysLeft(entry);
            final matchesCategory = switch (_selectedCategory) {
              'Tümü' => true,
              'Yaklaşan' => days != null && days >= 0 && days <= 3,
              'Tarihi geçti' => days != null && days < 0,
              _ => entry.product.category.trim() == _selectedCategory,
            };
            final q = _searchQuery.trim().toLowerCase();
            final matchesQuery = q.isEmpty ||
                entry.product.name.toLowerCase().contains(q) ||
                entry.product.category.toLowerCase().contains(q) ||
                entry.product.barcode.toLowerCase().contains(q);
            return matchesCategory && matchesQuery;
          }).toList();

          return RefreshIndicator(
            onRefresh: () => _refresh(workspace.id),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x184C3219),
                        offset: Offset(0, 3),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(color: Color(0xFFE6DAC9)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(color: _forest, width: 1.5),
                      ),
                      hintText: 'Ürün ara...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            ),
                    ),
                  ),
                ),
                if (categories.length > 1) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        final selected = _selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(
                            cat,
                            style: TextStyle(
                              color: selected ? Colors.white : AppColors.textPrimary,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                          selected: selected,
                          selectedColor: AppColors.primaryGreen,
                          showCheckmark: false,
                          backgroundColor: Colors.white,
                          surfaceTintColor: Colors.transparent,
                          shape: const StadiumBorder(),
                          side: BorderSide.none,
                          elevation: 2,
                          shadowColor: _softShadow,
                          selectedShadowColor: _softShadow,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snapshot.hasError)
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
                else if (filtered.isEmpty)
                  EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: allEntries.isEmpty
                        ? 'Henüz ürün yok'
                        : 'Eşleşen ürün bulunamadı',
                    message: allEntries.isEmpty
                        ? (session.canManageProducts
                              ? 'Sağ alttaki Ürün ekle butonu ile ilk ürününü ekleyebilirsin.'
                              : 'Ürünleri sahip veya yönetici ekleyebilir.')
                        : 'Arama veya kategori filtresini değiştirmeyi dene.',
                  )
                else ...[
                  for (final entry in filtered) ...[
                    _StockTile(
                      name: entry.product.name,
                      quantityText: _formatQuantity(
                        entry.totalQuantity,
                        entry.product.unit,
                      ),
                      dateText: entry.totalQuantity <= 0
                          ? 'Stok yok'
                          : _formatExpiry(entry.earliestExpiry),
                      statusColor: entry.totalQuantity <= 0
                          ? AppColors.textSecondary
                          : _statusColor(entry),
                      imageUrl: entry.product.photoUrl,
                      onTap: () async {
                        var archived = false;
                        final changed = await showProductDetailSheet(
                          context: context,
                          workspaceId: workspace.id,
                          product: entry.product,
                          lots: entry.lots,
                          canManage:
                              context.read<SessionController>().canManageProducts,
                          lotService: _lotService,
                          onArchived: () => archived = true,
                        );
                        if (changed == true && mounted) {
                          await _refresh(workspace.id);
                        }
                        if (archived && mounted) {
                          _showArchivedMessage(workspace.id, entry.product);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AddProductSheet extends StatefulWidget {
  const _AddProductSheet({
    required this.workspaceId,
    required this.productService,
  });

  final String workspaceId;
  final ProductService productService;

  @override
  State<_AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends State<_AddProductSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _categoryController =
      TextEditingController(text: 'Genel');
  final TextEditingController _unitController =
      TextEditingController(text: 'adet');
  final TextEditingController _minStockController =
      TextEditingController(text: '1');
  final TextEditingController _unitCostController =
      TextEditingController(text: '0');

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _unitController.dispose();
    _minStockController.dispose();
    _unitCostController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final minStock = double.tryParse(
          _minStockController.text.trim().replaceAll(',', '.'),
        ) ??
        0;
    final unitCost = double.tryParse(
          _unitCostController.text.trim().replaceAll(',', '.'),
        ) ??
        0;

    final product = ProductModel(
      id: '',
      name: _nameController.text.trim(),
      barcode: '',
      unit: _unitController.text.trim().isEmpty
          ? 'adet'
          : _unitController.text.trim(),
      minimumStock: minStock < 0 ? 0 : minStock,
      unitCost: unitCost < 0 ? 0 : unitCost,
      category: _categoryController.text.trim().isEmpty
          ? 'Genel'
          : _categoryController.text.trim(),
      photoUrl: '',
    );

    try {
      await widget.productService.addProduct(widget.workspaceId, product);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = authErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Yeni ürün ekle',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Ürün adı'),
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Ürün adı zorunlu'
                        : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _categoryController,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _unitController,
                      decoration: const InputDecoration(labelText: 'Birim'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _minStockController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Minimum stok'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _unitCostController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Birim maliyet'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Kaydet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Görünüm yalnızca Stoklarım listesine uygulanır.
class _StockTile extends StatelessWidget {
  const _StockTile({
    required this.name,
    required this.quantityText,
    required this.dateText,
    required this.statusColor,
    required this.imageUrl,
    required this.onTap,
  });

  final String name;
  final String quantityText;
  final String? dateText;
  final Color? statusColor;
  final String? imageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1D3026),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          quantityText,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ],
    );
    final status = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dateText != null) ...[
          Icon(Icons.circle, size: 8, color: statusColor ?? AppColors.textSecondary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(dateText!, style: const TextStyle(fontSize: 13)),
          ),
        ],
      ],
    );

    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shadowColor: _softShadow,
      elevation: 5,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              _SoftPhoto(child: ProductVisual(name: name, imageUrl: imageUrl)),
              const SizedBox(width: 11),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
                    if (bounds.maxWidth < 188 * scale) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          details,
                          const SizedBox(height: 4),
                          status,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: details),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 102 * scale),
                          child: status,
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 3),
              const Icon(Icons.chevron_right, size: 20, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

// Yalnızca fotoğrafın kenarları yumuşar, ortası net kalır.
class _SoftPhoto extends StatelessWidget {
  const _SoftPhoto({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Stack(
        children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: ClipPath(
                clipper: const _PhotoRim(),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 1.7, sigmaY: 1.7),
                  child: const ColoredBox(color: Color(0x16FFFFFF)),
                ),
              ),
            ),
          ),
          for (final axis in [Alignment.centerLeft, Alignment.topCenter])
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: axis,
                      end: -axis,
                      colors: const [
                        Color(0xC0FFFFFF),
                        Color(0x00FFFFFF),
                        Color(0x00FFFFFF),
                        Color(0xC0FFFFFF),
                      ],
                      stops: const [0, 0.10, 0.90, 1],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PhotoRim extends CustomClipper<Path> {
  const _PhotoRim();

  @override
  Path getClip(Size size) {
    final bounds = Offset.zero & size;
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds)
      ..addRRect(
        RRect.fromRectAndRadius(bounds.deflate(4), const Radius.circular(7)),
      );
  }

  @override
  bool shouldReclip(_PhotoRim oldClipper) => false;
}
