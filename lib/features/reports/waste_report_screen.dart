import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/widgets.dart';
import '../../services/waste_report_service.dart';

const _linen = Color(0xFFEFE4D2);

class WasteReportScreen extends StatefulWidget {
  const WasteReportScreen({super.key, required this.workspaceId});

  final String workspaceId;

  @override
  State<WasteReportScreen> createState() => _WasteReportScreenState();
}

class _WasteReportScreenState extends State<WasteReportScreen> {
  static const _presets = ['Bugün', 'Son 7 gün', 'Son 30 gün', 'Tümü'];

  final WasteReportService _service = WasteReportService();

  int _preset = 3;
  DateTime? _start;
  DateTime? _end;
  DateTimeRange? _custom;
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() {
    return _service.getWasteReport(
      workspaceId: widget.workspaceId,
      startDate: _start,
      endDate: _end,
    );
  }

  // Servis bitiş tarihini kapsayıcı değil, anlık karşılaştırır.
  // Bu yüzden bitiş gününü gün sonuna çekiyoruz.
  DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  void _selectPreset(int index) {
    final now = DateTime.now();
    final today = _startOfDay(now);

    setState(() {
      _preset = index;
      _custom = null;
      switch (index) {
        case 0:
          _start = today;
          _end = _endOfDay(today);
        case 1:
          _start = today.subtract(const Duration(days: 6));
          _end = _endOfDay(today);
        case 2:
          _start = today.subtract(const Duration(days: 29));
          _end = _endOfDay(today);
        default:
          _start = null;
          _end = null;
      }
      _future = _load();
    });
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _custom,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _preset = -1;
      _custom = picked;
      _start = _startOfDay(picked.start);
      _end = _endOfDay(picked.end);
      _future = _load();
    });
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
    try {
      await _future;
    } catch (_) {
      // Hata FutureBuilder içinde gösterilir.
    }
  }

  String _message(Object e) {
    final text = e.toString();
    return text.startsWith('Exception: ')
        ? text.substring('Exception: '.length)
        : authErrorMessage(e);
  }

  String _date(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day.$month.${d.year}';
  }

  String _num(double v) {
    final text = v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toStringAsFixed(2);
    return text.replaceAll('.', ',');
  }

  String _money(double v) => '${v.toStringAsFixed(2).replaceAll('.', ',')} ₺';

  Widget _softEdge(Widget child, {required double radius}) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x174D361F),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
          BoxShadow(
            color: Color(0x0D4D361F),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _productRow(Map<String, dynamic> row) {
    final cost = (row['wasteCost'] as num).toDouble();
    final qty = (row['wasteQuantity'] as num).toDouble();

    return ListTile(
      dense: true,
      title: Text(
        row['productName'] as String,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text('${row['category']} · ${row['movementCount']} kayıt'),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${_num(qty)} ${row['unit']}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (cost > 0)
            Text(
              _money(cost),
              style: const TextStyle(fontSize: 12, color: AppColors.alertRed),
            ),
        ],
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic> data) {
    final totalCost = (data['totalWasteCost'] as num).toDouble();
    final units = (data['quantitiesByUnit'] as Map).map(
      (key, value) => MapEntry(key as String, (value as num).toDouble()),
    );
    final recordCount = data['wasteMovementCount'] as int;
    final productCount = data['wastedProductCount'] as int;
    final unmatched = data['unmatchedMovementCount'] as int;
    final rows =
        (data['productReports'] as List).cast<Map<String, dynamic>>();
    final top = data['mostCostlyProduct'] as Map<String, dynamic>?;

    if (recordCount == 0) {
      return const EmptyState(
        icon: Icons.eco_outlined,
        title: 'İsraf kaydı yok',
        message:
            'Seçilen tarih aralığında israf olarak kaydedilmiş bir ürün bulunmuyor.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _softEdge(
          Card(
            elevation: 0,
            color: totalCost > 0 ? AppColors.peach : AppColors.white,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tahmini maddi kayıp',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _money(totalCost),
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: totalCost > 0
                          ? AppColors.alertRed
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          radius: 16,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _softEdge(
                SummaryCard(
                  icon: Icons.receipt_long_outlined,
                  label: 'İsraf kaydı',
                  value: '$recordCount',
                ),
                radius: 16,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _softEdge(
                SummaryCard(
                  icon: Icons.inventory_2_outlined,
                  label: 'Ürün çeşidi',
                  value: '$productCount',
                ),
                radius: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Ölçü birimine göre israf'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in units.entries)
              StatusBadge(
                label: '${_num(entry.value)} ${entry.key}',
                urgent: true,
              ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Farklı ölçü birimleri (litre, kilogram, adet) toplanmaz.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        if (top != null && (top['wasteCost'] as num) > 0) ...[
          const SizedBox(height: 20),
          const SectionHeader(title: 'En çok kayba neden olan ürün'),
          const SizedBox(height: 8),
          _softEdge(
            Card(
              elevation: 0,
              child: ListTile(
                leading: const Icon(
                  Icons.trending_up,
                  color: AppColors.alertRed,
                ),
                title: Text(
                  top['productName'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${_num((top['wasteQuantity'] as num).toDouble())} ${top['unit']}',
                ),
                trailing: Text(
                  _money((top['wasteCost'] as num).toDouble()),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.alertRed,
                  ),
                ),
              ),
            ),
            radius: 16,
          ),
        ],
        const SizedBox(height: 20),
        const SectionHeader(title: 'Ürün bazında israf'),
        const SizedBox(height: 8),
        _softEdge(
          Card(
            elevation: 0,
            child: Column(children: [for (final row in rows) _productRow(row)]),
          ),
          radius: 16,
        ),
        if (totalCost == 0) ...[
          const SizedBox(height: 12),
          const Text(
            'Tahmini kayıp 0 görünüyorsa ürünlerin birim maliyeti girilmemiş '
            'olabilir.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
        if (unmatched > 0) ...[
          const SizedBox(height: 8),
          Text(
            '$unmatched israf kaydı, silinmiş veya birimi değişmiş bir partiye '
            'ait olduğu için ürün bazında gösterilemedi.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _linen,
      appBar: AppBar(
        backgroundColor: _linen,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('İsraf raporu'),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            FilterChipBar(
              labels: _presets,
              selectedIndex: _preset,
              onSelected: _selectPreset,
            ),
            const SizedBox(height: 10),
            _softEdge(
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFAFFFDFB),
                ),
                onPressed: _pickRange,
                icon: const Icon(Icons.date_range_outlined),
                label: Text(
                  _custom == null
                      ? 'Tarih aralığı seç'
                      : '${_date(_custom!.start)} – ${_date(_custom!.end)}',
                ),
              ),
              radius: 24,
            ),
            const SizedBox(height: 16),
            FutureBuilder<Map<String, dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Column(
                    children: [
                      ErrorBanner(message: _message(snapshot.error!)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _reload,
                        child: const Text('Tekrar dene'),
                      ),
                    ],
                  );
                }
                return _buildContent(snapshot.data!);
              },
            ),
          ],
        ),
      ),
    );
  }
}
