import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/widgets.dart';
import '../../models/lot_model.dart';
import '../../models/movement_model.dart';
import '../../models/product_model.dart';
import '../../services/lot_service.dart';
import '../../services/movement_service.dart';

Future<void> showStockMovementSheet({
  required BuildContext context,
  required String workspaceId,
  required ProductModel product,
  required LotService lotService,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _MovementSheet(workspaceId, product, lotService),
  );
}

class _MovementSheet extends StatefulWidget {
  const _MovementSheet(this.workspaceId, this.product, this.lotService);

  final String workspaceId;
  final ProductModel product;
  final LotService lotService;

  @override
  State<_MovementSheet> createState() => _MovementSheetState();
}

class _MovementSheetState extends State<_MovementSheet> {
  final MovementService _service = MovementService();
  final TextEditingController _quantity = TextEditingController();

  List<LotModel> _lots = [];
  List<MovementModel> _history = [];
  String _action = 'fefo';
  String? _lotId;
  String? _error;
  String? _success;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  // Servisin Türkçe Exception mesajlarını olduğu gibi gösterir.
  String _message(Object e) {
    final text = e.toString();
    return text.startsWith('Exception: ')
        ? text.substring('Exception: '.length)
        : authErrorMessage(e);
  }

  String _number(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  Future<void> _load() async {
    try {
      final all = await widget.lotService.getLots(widget.workspaceId);
      final movements = await _service.getMovements(widget.workspaceId);
      final lots = all.where((l) => l.productId == widget.product.id).toList()
        ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
      final ids = lots.map((l) => l.id).toSet();
      if (!mounted) return;
      setState(() {
        _lots = lots;
        _history = movements.where((m) => ids.contains(m.lotId)).toList();
        if (!ids.contains(_lotId)) _lotId = null;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _message(e);
        _busy = false;
      });
    }
  }

  Future<bool> _confirmExpiredTett() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expired = _lots.any((l) =>
        (_action == 'fefo' || l.id == _lotId) &&
        l.quantity > 0 &&
        l.dateType == 'TETT' &&
        l.expiryDate.toLocal().isBefore(today));
    if (!expired) return true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
                title: const Text('TETT tarihi geçmiş'),
        content: const Text(
          'TETT bir kalite tarihidir ve bu partinin tarihi geçmiş. Uygulama '
          'hiçbir ürünün güvenli olduğunu garanti etmez. Tüketmeden önce '
          'ürünü kendiniz kontrol edin. Devam edilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Kontrol ettim'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _save() async {
    final value = double.tryParse(_quantity.text.trim().replaceAll(',', '.'));
    String? problem;
    if (value == null || !value.isFinite || value <= 0) {
      problem = 'Sıfırdan büyük geçerli bir miktar girin.';
    } else if (_action != 'fefo' && _lotId == null) {
      problem = 'Bir parti seçin.';
    }
    setState(() {
      _error = problem;
      _success = null;
    });
    if (problem != null) return;
    if (_action == 'fefo' && !await _confirmExpiredTett()) return;
    if (!mounted) return;

    setState(() => _busy = true);
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      if (_action == 'fefo') {
        await _service.consumeByFefo(
          workspaceId: widget.workspaceId,
          productId: widget.product.id,
          quantity: value!,
          userId: userId,
        );
      } else {
        await _service.addMovement(
          widget.workspaceId,
          MovementModel(
            id: '',
            lotId: _lotId!,
            type: _action,
            quantity: value!,
            userId: userId,
            createdAt: DateTime.now(),
          ),
        );
      }
      _quantity.clear();
      _success = 'Hareket kaydedildi.';
    } catch (e) {
      _error = _message(e);
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    const typeNames = {
      'entry': 'Stok girişi',
      'consumption': 'Tüketim',
      'waste': 'İsraf',
    };
    final total = _lots.fold<double>(0, (sum, l) => sum + l.quantity);
    final myId = FirebaseAuth.instance.currentUser?.uid;
    final unit = widget.product.unit;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: ListView(
        shrinkWrap: true,
        children: [
          Text(
            '${widget.product.name} · Güncel stok: ${_number(total)} $unit',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          if (_error != null) ErrorBanner(message: _error!),
          if (_success != null)
            Text(_success!,
                style: const TextStyle(color: AppColors.primaryGreen)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _action,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'İşlem'),
            items: const [
              DropdownMenuItem(
                  value: 'fefo', child: Text('Tüket (FEFO, otomatik)')),
              DropdownMenuItem(value: 'waste', child: Text('İsraf kaydet')),
              DropdownMenuItem(value: 'entry', child: Text('Stok girişi')),
            ],
            onChanged: (v) => setState(() => _action = v!),
          ),
          if (_action != 'fefo') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('$_action-$_lotId-${_lots.length}'),
              initialValue: _lotId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Parti'),
              items: [
                for (final l in _lots)
                  DropdownMenuItem(
                    value: l.id,
                    child: Text(
                      '${l.dateType} ${_date(l.expiryDate)} · ${_number(l.quantity)} ${l.unit}',
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _lotId = v),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _quantity,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Miktar ($unit)'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Bekleyin…' : 'Kaydet'),
          ),
          const SizedBox(height: 20),
          const Text('Hareket geçmişi',
              style: TextStyle(fontWeight: FontWeight.w700)),
          if (_history.isEmpty && !_busy)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Henüz hareket yok.'),
            ),
          for (final m in _history)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                  '${typeNames[m.type] ?? m.type} · ${_number(m.quantity)} $unit'),
              subtitle: Text(
                '${_date(m.createdAt)} · ${m.userId == myId ? 'Sen' : 'Kullanıcı ${m.userId}'}',
              ),
            ),
        ],
      ),
    );
  }
}