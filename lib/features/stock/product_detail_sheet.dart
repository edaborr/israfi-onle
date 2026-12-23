import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/widgets.dart';
import '../../models/lot_model.dart';
import '../../models/product_model.dart';
import '../../services/lot_service.dart';
import '../../services/product_service.dart';
import 'stock_movement_sheet.dart';

Future<bool?> showProductDetailSheet({
  required BuildContext context,
  required String workspaceId,
  required ProductModel product,
  required List<LotModel> lots,
  required LotService lotService,
  required bool canManage,
  VoidCallback? onArchived,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _ProductDetailSheet(
      workspaceId: workspaceId,
      product: product,
      initialLots: lots,
      lotService: lotService,
      canManage: canManage,
      onArchived: onArchived,
    ),
  );
}

class _ProductDetailSheet extends StatefulWidget {
  const _ProductDetailSheet({
    required this.workspaceId,
    required this.product,
    required this.initialLots,
    required this.lotService,
    required this.canManage,
    this.onArchived,
  });

  final String workspaceId;
  final ProductModel product;
  final List<LotModel> initialLots;
  final LotService lotService;

  /// Sahip veya yönetici ise true. Parti ekleme ve silme yalnızca bu rollerde.
  final bool canManage;

  /// Ürün listeden kaldırılınca çağrılır.
  final VoidCallback? onArchived;

  @override
  State<_ProductDetailSheet> createState() => _ProductDetailSheetState();
}

class _ProductDetailSheetState extends State<_ProductDetailSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _quantityController =
      TextEditingController(text: '1');
  final TextEditingController _batchController = TextEditingController();

  late List<LotModel> _lots;
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 3));
  String _dateType = 'STT';
  bool _saving = false;
  bool _changed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _lots = List<LotModel>.from(widget.initialLots)
      ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _batchController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  String _formatQty(double value, String unit) {
    final isWhole = value == value.roundToDouble();
    final text = isWhole ? value.toInt().toString() : value.toStringAsFixed(1);
    return '$text $unit';
  }

  bool _isExpired(LotModel lot) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return lot.expiryDate.toLocal().isBefore(today);
  }

  /// Partinin durumunu gösteren rozet. Normal partide null döner.
  ({String label, bool urgent})? _lotStatus(LotModel lot) {
    if (lot.quantity <= 0) return (label: 'Bitti', urgent: false);
    if (!_isExpired(lot)) return null;

    return lot.dateType == 'TETT'
        ? (label: 'TETT geçti', urgent: true)
        : (label: 'Süresi geçti', urgent: true);
  }

  /// Güvenlik kuralları: yalnızca sahip veya yönetici, miktarı 0 olan ve
  /// hiç stok hareketi görmemiş partiyi silebilir.
  bool _canDelete(LotModel lot) {
    return widget.canManage && lot.quantity == 0 && !lot.hasMovement;
  }

  /// STT'si geçmiş ve stoğu olan parti var mı? Bu partiler tüketilemez.
  bool get _hasExpiredSttStock {
    return _lots.any(
      (lot) => lot.quantity > 0 && lot.dateType == 'STT' && _isExpired(lot),
    );
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null && mounted) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _reloadLots() async {
    final all = await widget.lotService.getLots(widget.workspaceId);
    final filtered = all
        .where((lot) => lot.productId == widget.product.id)
        .toList()
      ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    if (mounted) {
      setState(() => _lots = filtered);
    }
  }

  Future<void> _addLot() async {
    if (!_formKey.currentState!.validate()) return;

    final qty = double.tryParse(
          _quantityController.text.trim().replaceAll(',', '.'),
        ) ??
        0;
    if (qty <= 0) {
      setState(() => _error = 'Miktar 0\'dan büyük olmalı.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final lot = LotModel(
      id: '',
      productId: widget.product.id,
      quantity: qty,
      unit: widget.product.unit,
      expiryDate: _expiryDate,
      dateType: _dateType,
      batchNumber: _batchController.text.trim(),
    );

    try {
      await widget.lotService.addLot(widget.workspaceId, lot);
      _changed = true;
      _quantityController.text = '1';
      _batchController.clear();
      await _reloadLots();
      if (mounted) {
        setState(() => _saving = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = authErrorMessage(e);
        });
      }
    }
  }

  Future<void> _deleteLot(LotModel lot) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.lotService.deleteLot(widget.workspaceId, lot.id);
      _changed = true;
      await _reloadLots();
      if (mounted) {
        setState(() => _saving = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = authErrorMessage(e);
        });
      }
    }
  }

  Future<void> _confirmDeleteLot(LotModel lot) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Parti silinsin mi?'),
        content: const Text(
          'Bu işlem partiyi kalıcı olarak siler. Yanlış girilmiş bir partiyi '
          'düzeltmek için kullanın. Tüketilen veya israf edilen ürünler için '
          '"Tüketim / israf / geçmiş" bölümünü kullanın.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (ok == true) await _deleteLot(lot);
  }

  Future<void> _confirmArchive() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Listeden kaldırılsın mı?'),
        content: Text(
          '${widget.product.name} stok listesinden kaldırılır. '
          'Geçmiş kayıtlar ve israf raporu korunur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Kaldır'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ProductService().setArchived(
        widget.workspaceId,
        widget.product.id,
        true,
      );
      widget.onArchived?.call();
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

  Widget _lotTile(LotModel lot) {
    final status = _lotStatus(lot);
    final canDelete = _canDelete(lot);

    return ListTile(
      dense: true,
      title: Text(_formatQty(lot.quantity, lot.unit)),
      subtitle: Text(
        '${lot.dateType}: ${_formatDate(lot.expiryDate)}'
        '${lot.batchNumber.isEmpty ? '' : ' · ${lot.batchNumber}'}',
      ),
      trailing: (status == null && !canDelete)
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status != null)
                  StatusBadge(label: status.label, urgent: status.urgent),
                if (canDelete)
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.alertRed,
                    ),
                    onPressed: _saving ? null : () => _confirmDeleteLot(lot),
                  ),
              ],
            ),
    );
  }

  Widget _addLotForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _quantityController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Miktar (${widget.product.unit})',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Zorunlu';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _dateType,
                  decoration: const InputDecoration(labelText: 'Tarih tipi'),
                  items: const [
                    DropdownMenuItem(value: 'STT', child: Text('STT')),
                    DropdownMenuItem(value: 'TETT', child: Text('TETT')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _dateType = value);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickExpiryDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(_formatDate(_expiryDate)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _batchController,
                  decoration: const InputDecoration(
                    labelText: 'Parti no (opsiyonel)',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _addLot,
              icon: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add),
              label: const Text('Parti ekle'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_changed);
        }
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.product.name,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.product.category} · ${widget.product.unit}',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(_changed),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: 12),
              ],
              OutlinedButton.icon(
                onPressed: _saving
                    ? null
                    : () async {
                        await showStockMovementSheet(
                          context: context,
                          workspaceId: widget.workspaceId,
                          product: widget.product,
                          lotService: widget.lotService,
                        );
                        _changed = true;
                        await _reloadLots();
                      },
                icon: const Icon(Icons.swap_vert),
                label: const Text('Tüketim / israf / geçmiş'),
              ),
              const SizedBox(height: 16),
              const Text(
                'Mevcut partiler',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (_lots.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'Bu ürün için henüz parti eklenmemiş.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (final lot in _lots) _lotTile(lot),
                    ],
                  ),
                ),
              if (_hasExpiredSttStock) ...[
                const SizedBox(height: 8),
                const Text(
                  'STT tarihi geçen partiler tüketilemez. Bu partileri '
                  '"Tüketim / israf / geçmiş" bölümünden israf olarak kaydedin.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 16),
              if (widget.canManage) ...[
                const Text(
                  'Yeni parti ekle',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                _addLotForm(),
              ] else
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'Parti ekleme ve silme yetkisi sahip ve yönetici '
                      'rollerindedir. Stok hareketlerini yukarıdan '
                      'kaydedebilirsiniz.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ),
              if (widget.canManage &&
                  _lots.every((lot) => lot.quantity <= 0)) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _saving ? null : _confirmArchive,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.alertRed,
                  ),
                  icon: const Icon(Icons.remove_circle_outline),
                  label: const Text('Listeden kaldır'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}