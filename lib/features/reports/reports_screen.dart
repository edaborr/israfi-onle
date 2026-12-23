import 'dart:math' as math;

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

const _linen = Color(0xFFEFE4D2);
const _forest = Color(0xFF183E2D);
const _colors = [
  Color(0xFFD44C31), Color(0xFFE79B17), Color(0xFF37745B),
  Color(0xFF54739C), Color(0xFF926092), Color(0xFF85847A),
];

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
          'Raporlar',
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

    final losses = (current['productReports'] as List)
        .cast<Map<String, dynamic>>()
        .where((r) => (r['wasteCost'] as double) > 0)
        .toList();

    return [
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
      ),
      const SizedBox(height: 20),
      const SectionHeader(title: 'İsraf tutarının seyri'),
      const SizedBox(height: 8),
      _panel(
        maxValue == 0
            ? const Text('Bu dönemde maliyetli israf kaydı yok.')
            : _barChart(buckets, values, maxValue),
      ),
      if (losses.isNotEmpty) ...[
        const SizedBox(height: 20),
        const SectionHeader(title: 'Ürünlere göre kayıp'),
        const SizedBox(height: 8),
        _panel(_distribution(losses, total)),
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

    return _panel(
      SingleChildScrollView(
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
      inset: 0,
    );
  }

  Widget _panel(Widget child, {double inset = 15}) => Container(
    padding: EdgeInsets.all(inset),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: const Color(0xFAFFFDFB),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white),
      boxShadow: const [
        BoxShadow(color: Color(0x174D361F), blurRadius: 18, offset: Offset(0, 7)),
        BoxShadow(color: Color(0x0D4D361F), blurRadius: 4, offset: Offset(0, 2)),
      ],
    ),
    child: child,
  );

  Widget _metric(String label, String value, String note, Color color) {
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(
            fontWeight: FontWeight.w700, color: _forest, fontSize: 14,
          )),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: TextStyle(
              color: color, fontSize: 25, fontWeight: FontWeight.w800,
            )),
          ),
          const SizedBox(height: 5),
          Text(note, style: const TextStyle(
            color: AppColors.textSecondary, fontSize: 12, height: 1.35,
          )),
        ],
      ),
      inset: 12,
    );
  }

  Widget _barChart(List<DateTime> dates, List<double> values, double max) {
    return Column(
      children: [
        SizedBox(
          height: 150,
          child: Stack(
            children: [
              for (var i = 0; i <= 4; i++)
                Positioned(
                  left: 0, right: 0, bottom: 2 + i * 30.0,
                  child: Row(
                    children: [
                      for (var j = 0; j < 30; j++)
                        Expanded(child: Container(
                          height: 1,
                          margin: EdgeInsets.only(right: i == 0 ? 0 : 3),
                          color: const Color(0xFFDCE3D8),
                        )),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < values.length; i++)
                    Expanded(
                      child: Tooltip(
                        message: _money(values[i]),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (values[i] > 0) ...[
                              SizedBox(
                                height: 18,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(_money(values[i]), style: const TextStyle(
                                    color: _forest, fontSize: 11, fontWeight: FontWeight.w700,
                                  )),
                                ),
                              ),
                              const SizedBox(height: 3),
                              FractionallySizedBox(
                                widthFactor: 0.64,
                                child: Container(
                                  height: math.max(2.0, 120 * values[i] / max),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(6),
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Color(0xFF498361), _forest],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                            ] else
                              const CircleAvatar(radius: 2.5, backgroundColor: _forest),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(children: [
          for (final date in dates)
            Expanded(child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('${date.day}.${date.month}', style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12,
              )),
            )),
        ]),
      ],
    );
  }

  Widget _distribution(List<Map<String, dynamic>> losses, double total) {
    // İlk beş ürün dışındaki kayıplar da toplamın içinde kalır.
    final parts = [
      for (final row in losses.take(5))
        (name: row['productName'] as String, cost: row['wasteCost'] as double),
      if (losses.length > 5)
        (name: 'Diğer ürünler', cost: losses.skip(5).fold<double>(
          0, (sum, row) => sum + (row['wasteCost'] as double),
        )),
    ];
    final shares = [for (final part in parts) part.cost / total];
    final legend = Column(
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0) const Divider(height: 19, color: Color(0xFFEDE8DF)),
          Row(
            children: [
              CircleAvatar(radius: 5, backgroundColor: _colors[i]),
              const SizedBox(width: 7),
              Expanded(child: Text(parts[i].name, style: const TextStyle(
                fontWeight: FontWeight.w700, color: _forest,
              ))),
              const SizedBox(width: 4),
              Text('%${_num(100 * shares[i])}', style: const TextStyle(
                fontSize: 12, color: AppColors.textSecondary,
              )),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Text(_money(parts[i].cost), style: const TextStyle(
              color: _forest, fontWeight: FontWeight.w700,
            )),
          ),
        ],
      ],
    );
    return LayoutBuilder(builder: (context, constraints) {
      final stack = constraints.maxWidth < 280 ||
          MediaQuery.textScalerOf(context).scale(14) > 17;
      final size = stack ? 140.0 : math.min(156.0, constraints.maxWidth * 0.41);
      final ring = SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _LossRing(shares),
          child: Padding(
            padding: EdgeInsets.all(size * 0.21),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Toplam', style: TextStyle(color: _forest, fontSize: 12)),
                Text(_money(total), style: const TextStyle(
                  color: _forest, fontSize: 16, fontWeight: FontWeight.w800,
                )),
              ]),
            ),
          ),
        ),
      );
      if (stack) return Column(children: [ring, const SizedBox(height: 16), legend]);
      return Row(children: [ring, const SizedBox(width: 18), Expanded(child: legend)]);
    });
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
              Text(product.name, style: const TextStyle(
                color: _forest, fontWeight: FontWeight.w700,
              )),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: used / (used + wasted),
                borderRadius: BorderRadius.circular(8),
                minHeight: 8,
                color: AppColors.statusGreen,
                backgroundColor: _colors.first,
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

class _LossRing extends CustomPainter {
  const _LossRing(this.shares);

  final List<double> shares;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.15;
    final bounds = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    var start = -math.pi / 2;
    for (var i = 0; i < shares.length; i++) {
      final sweep = shares[i] * 2 * math.pi;
      paint.color = _colors[i];
      canvas.drawArc(bounds, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_LossRing oldDelegate) => oldDelegate.shares != shares;
}
