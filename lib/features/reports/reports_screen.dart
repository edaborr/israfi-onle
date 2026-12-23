import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/widgets.dart';
import '../../models/lot_model.dart';
import '../../models/movement_model.dart';
import '../../models/product_model.dart';
import '../../services/lot_service.dart';
import '../../services/movement_service.dart';
import '../../services/product_service.dart';
import '../../services/waste_report_service.dart';
import 'waste_report_screen.dart';

typedef _Data = ({
  List<ProductModel> products,
  List<LotModel> lots,
  List<MovementModel> movements,
});

/// Stok ve israf özetleri. Yalnızca sahip ve yönetici görür.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, this.refreshTick = 0});

  final int refreshTick;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static const _periods = [7, 30, 90];

  int _period = 1;
  String? _workspaceId;
  int _tick = -1;
  Future<_Data>? _future;

  Future<_Data> _load(String id) async {
    final (products, lots, movements) = await (
      ProductService().getProducts(id),
      LotService().getLots(id),
      MovementService().getMovements(id),
    ).wait;
    return (products: products, lots: lots, movements: movements);
  }

  String _money(double v) => '${v.toStringAsFixed(2).replaceAll('.', ',')} ₺';

  String _num(double v) => v == v.roundToDouble()
      ? v.toInt().toString()
      : v.toStringAsFixed(1).replaceAll('.', ',');

  Map<String, dynamic> _waste(_Data data, DateTime start, DateTime end) {
    return WasteReportService().calculateWasteReport(
      products: data.products,
      lots: data.lots,
      movements: data.movements,
      startDate: start,
      endDate: end.subtract(const Duration(microseconds: 1)),
    );
  }

  /// 3 gün içinde tarihi dolacak, hâlâ eldeki stoğun maliyeti.
  double _atRisk(_Data data, DateTime today) {
    final products = {for (final p in data.products) p.id: p};
    var total = 0.0;
    for (final lot in data.lots) {
      final product = products[lot.productId];
      if (product == null || product.unit != lot.unit || lot.quantity <= 0) {
        continue;
      }
      final d = lot.expiryDate.toLocal();
      final days = DateTime.utc(d.year, d.month, d.day)
          .difference(DateTime.utc(today.year, today.month, today.day))
          .inDays;
      if (days >= 0 && days <= 3) total += lot.quantity * product.unitCost;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final workspace = context.watch<SessionController>().activeWorkspace;
    if (workspace == null) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.folder_open_outlined,
          title: 'Çalışma alanı seçilmedi',
        ),
      );
    }

    if (_workspaceId != workspace.id || _tick != widget.refreshTick) {
      _workspaceId = workspace.id;
      _tick = widget.refreshTick;
      _future = _load(workspace.id);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Raporlar')),
      body: FutureBuilder<_Data>(
        future: _future,
        builder: (context, snapshot) {
          return RefreshIndicator(
            onRefresh: () async {
              final future = _load(workspace.id);
              setState(() => _future = future);
              await future;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                FilterChipBar(
                  labels: [for (final d in _periods) 'Son $d gün'],
                  selectedIndex: _period,
                  onSelected: (i) => setState(() => _period = i),
                ),
                const SizedBox(height: 16),
                if (snapshot.hasError)
                  ErrorBanner(message: authErrorMessage(snapshot.error!))
                else if (snapshot.connectionState == ConnectionState.waiting ||
                    !snapshot.hasData)
                  const Center(child: CircularProgressIndicator())
                else
                  ..._content(snapshot.data!, workspace.id),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _content(_Data data, String workspaceId) {
    final days = _periods[_period];
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day + 1);
    final start = DateTime(end.year, end.month, end.day - days);
    final previousStart = DateTime(start.year, start.month, start.day - days);

    final current = _waste(data, start, end);
    final total = current['totalWasteCost'] as double;
    final previous =
        _waste(data, previousStart, start)['totalWasteCost'] as double;

    final String change;
    if (previous == 0) {
      change = 'Önceki dönemde kayıp kaydı yok';
    } else {
      final percent = ((total - previous) / previous * 100).round();
      change = percent == 0
          ? 'Önceki dönemle yaklaşık aynı'
          : 'Önceki döneme göre %${percent.abs()} '
                '${percent > 0 ? 'artış' : 'azalış'}';
    }

    // Grafik: 7 günde günlük, diğerlerinde 6 eşit dilim.
    final count = days == 7 ? 7 : 6;
    final step = days ~/ count;
    final buckets = [
      for (var i = 0; i < count; i++)
        DateTime(start.year, start.month, start.day + i * step),
    ];
    final values = [
      for (final from in buckets)
        _waste(
              data,
              from,
              DateTime(from.year, from.month, from.day + step),
            )['totalWasteCost']
            as double,
    ];
    final maxValue = values.fold<double>(0, (a, b) => a > b ? a : b);

    final top = (current['productReports'] as List)
        .cast<Map<String, dynamic>>()
        .where((r) => (r['wasteCost'] as double) > 0)
        .take(5)
        .toList();

    return [
      Row(
        children: [
          Expanded(
            child: _metric(
              'İsraf tutarı',
              _money(total),
              change,
              AppColors.alertRed,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _metric(
              'Risk altındaki stok',
              _money(_atRisk(data, now)),
              '3 gün içinde tarihi dolacak',
              AppColors.statusOrange,
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      const SectionHeader(title: 'İsraf tutarının seyri'),
      const SizedBox(height: 8),
      _panel(
        maxValue == 0
            ? const Text('Bu dönemde maliyetli israf kaydı yok.')
            : _barChart(buckets, values, maxValue),
      ),
      if (top.isNotEmpty) ...[
        const SizedBox(height: 20),
        const SectionHeader(title: 'En çok kayıp veren ürünler'),
        const SizedBox(height: 8),
        _panel(
          Column(
            children: [
              for (final row in top)
                _productBar(
                  row['productName'] as String,
                  _money(row['wasteCost'] as double),
                  (row['wasteCost'] as double) /
                      (top.first['wasteCost'] as double),
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 20),
      const SectionHeader(title: 'Tüketim ve israf oranı'),
      const SizedBox(height: 8),
      _panel(_ratios(data, start, end)),
      const SizedBox(height: 20),
      const SectionHeader(title: 'Ürün tablosu'),
      const SizedBox(height: 8),
      _table(data, start, end, current),
      const SizedBox(height: 16),
      OutlinedButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => WasteReportScreen(workspaceId: workspaceId),
          ),
        ),
        child: const Text('Ayrıntılı israf raporu'),
      ),
    ];
  }

  Widget _table(
    _Data data,
    DateTime start,
    DateTime end,
    Map<String, dynamic> report,
  ) {
    final lots = {for (final l in data.lots) l.id: l};
    final costs = {
      for (final r in report['productReports'] as List)
        (r as Map)['productId'] as String: r['wasteCost'] as double,
    };
    final rows = <DataRow>[];

    for (final product in data.products) {
      var used = 0.0;
      var wasted = 0.0;
      for (final m in data.movements) {
        final lot = lots[m.lotId];
        if (lot == null ||
            lot.productId != product.id ||
            lot.unit != product.unit ||
            m.createdAt.isBefore(start) ||
            !m.createdAt.isBefore(end)) {
          continue;
        }
        if (m.type == 'consumption') used += m.quantity;
        if (m.type == 'waste') wasted += m.quantity;
      }
      final stock = data.lots
          .where((l) => l.productId == product.id && l.unit == product.unit)
          .fold<double>(0, (total, l) => total + l.quantity);
      rows.add(
        DataRow(
          cells: [
            DataCell(Text('${product.name} (${product.unit})')),
            DataCell(Text(_num(stock))),
            DataCell(Text(_num(used))),
            DataCell(Text(_num(wasted))),
            DataCell(Text(_money(costs[product.id] ?? 0))),
          ],
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 20,
          columns: const [
            DataColumn(label: Text('Ürün')),
            DataColumn(label: Text('Stok'), numeric: true),
            DataColumn(label: Text('Tüketim'), numeric: true),
            DataColumn(label: Text('İsraf'), numeric: true),
            DataColumn(label: Text('Kayıp'), numeric: true),
          ],
          rows: rows,
        ),
      ),
    );
  }

  Widget _panel(Widget child) => Card(
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );

  Widget _metric(String label, String value, String note, Color color) {
    return _panel(
      SizedBox(
        height: 92,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            FittedBox(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                note,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barChart(List<DateTime> dates, List<double> values, double max) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    child: Text(
                      values[i] == 0 ? '' : '${values[i].round()} ₺',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: values[i] == 0 ? 2 : 4 + 110 * values[i] / max,
                    decoration: BoxDecoration(
                      color: values[i] == 0
                          ? AppColors.border
                          : AppColors.primaryGreen,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    child: Text(
                      '${dates[i].day}.${dates[i].month}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _productBar(String name, String value, double ratio) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(name)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 8,
            color: AppColors.alertRed,
            backgroundColor: AppColors.border,
          ),
        ],
      ),
    );
  }

  Widget _ratios(_Data data, DateTime start, DateTime end) {
    final lots = {for (final l in data.lots) l.id: l};
    final rows = <Widget>[];

    for (final product in data.products) {
      var used = 0.0;
      var wasted = 0.0;
      for (final m in data.movements) {
        final lot = lots[m.lotId];
        if (lot == null ||
            lot.productId != product.id ||
            lot.unit != product.unit ||
            m.createdAt.isBefore(start) ||
            !m.createdAt.isBefore(end)) {
          continue;
        }
        if (m.type == 'consumption') used += m.quantity;
        if (m.type == 'waste') wasted += m.quantity;
      }
      if (used + wasted <= 0) continue;

      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product.name),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: used / (used + wasted),
                minHeight: 8,
                color: AppColors.statusGreen,
                backgroundColor: AppColors.alertRed,
              ),
              const SizedBox(height: 4),
              Text(
                'Tüketilen ${_num(used)} ${product.unit} · '
                'İsraf ${_num(wasted)} ${product.unit}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (rows.isEmpty) {
      return const Text('Bu dönemde tüketim veya israf kaydı yok.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}
