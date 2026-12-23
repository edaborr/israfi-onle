import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/notifications/notification_service.dart';
import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/widgets.dart';
import '../session/workspace_sheet.dart';
import 'home_summary_loader.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onNavigateTab, this.refreshTick = 0});

  final ValueChanged<int>? onNavigateTab;
  final int refreshTick;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final HomeSummaryLoader _loader = HomeSummaryLoader();

  String? _loadedWorkspaceId;
  int _loadedTick = -1;
  Future<HomeSummaryData>? _summaryFuture;

  void _ensureFuture(String workspaceId) {
    if (_loadedWorkspaceId != workspaceId ||
        _loadedTick != widget.refreshTick ||
        _summaryFuture == null) {
      _loadedWorkspaceId = workspaceId;
      _loadedTick = widget.refreshTick;
      _summaryFuture = _loader.load(workspaceId);
    }
  }

  Future<void> _refresh(String workspaceId) async {
    final future = _loader.load(workspaceId);
    setState(() {
      _loadedWorkspaceId = workspaceId;
      _loadedTick = widget.refreshTick;
      _summaryFuture = future;
    });
    await future;
  }

  String _formatQuantity(double value, String unit) {
    final isWhole = value == value.roundToDouble();
    final formatted =
        isWhole ? value.toInt().toString() : value.toStringAsFixed(1);
    return '$formatted $unit';
  }

  Color _statusColorFor(HomePriorityItem item) {
    if (item.hasExpiredTett ||
        item.daysRemaining <= 1 ||
        item.priorityLevel == 'high') {
      return AppColors.alertRed;
    }
    if (item.priorityLevel == 'medium' || item.daysRemaining <= 3) {
      return AppColors.statusOrange;
    }
    return AppColors.statusGreen;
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
        titleSpacing: 16,
        title: InkWell(
          onTap: () => showWorkspaceSheet(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(workspace.name, overflow: TextOverflow.ellipsis),
                  ),
                  const Icon(Icons.expand_more, size: 20),
                ],
              ),
              Text(
                '${session.workspaceTypeLabel} · ${session.roleLabel}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Tarih hatırlatmaları',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                final text = await NotificationService.instance.remind(
                  workspace.id,
                );
                messenger.showSnackBar(SnackBar(content: Text(text)));
              } catch (e) {
                debugPrint('Bildirim hatası: $e');
                messenger.showSnackBar(
                  const SnackBar(content: Text('Hatırlatmalar kurulamadı.')),
                );
              }
            },
            icon: const Icon(Icons.notifications_none_outlined),
          ),
        ],
      ),
      body: FutureBuilder<HomeSummaryData>(
        future: _summaryFuture,
        builder: (context, snapshot) {
          return RefreshIndicator(
            onRefresh: () => _refresh(workspace.id),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                else ...[
                  _buildSummaryRow(snapshot.data!),
                  const SizedBox(height: 20),
                  SectionHeader(
                    title: 'Öncelikli tüket',
                    actionLabel: 'Tümünü gör',
                    onAction: () => widget.onNavigateTab?.call(1),
                  ),
                  const SizedBox(height: 10),
                  _buildPrioritySection(snapshot.data!),
                  const SizedBox(height: 16),
                  if (session.canManageProducts)
                    ElevatedButton.icon(
                    onPressed: () => widget.onNavigateTab?.call(1),
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Ürün ekle'),
                  ),
                  const SizedBox(height: 20),
                  SectionHeader(
                    title: 'Alışveriş listesi',
                    actionLabel: 'Tümünü gör',
                    onAction: () => widget.onNavigateTab?.call(2),
                  ),
                  const SizedBox(height: 8),
                  _buildShoppingPreview(snapshot.data!),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryRow(HomeSummaryData data) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            _buildStat('Toplam ürün', data.totalProducts, 1),
            const VerticalDivider(width: 1, color: AppColors.border),
            _buildStat(
              'Tüketilmeli',
              data.toConsumeCount,
              1,
              urgent: data.toConsumeCount > 0,
            ),
            const VerticalDivider(width: 1, color: AppColors.border),
            _buildStat('Alınacak', data.shoppingCount, 2),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String label, int value, int tab, {bool urgent = false}) {
    return Expanded(
      child: InkWell(
        onTap: () => widget.onNavigateTab?.call(tab),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: urgent ? AppColors.alertRed : AppColors.textPrimary,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrioritySection(HomeSummaryData data) {
    if (data.priorityItems.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Öncelikli tüketilecek ürün bulunmuyor.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final preview = data.priorityItems.take(3).toList();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, item) in preview.indexed) ...[
            if (index > 0) const Divider(height: 1, color: AppColors.border),
            ListTile(
              onTap: () => widget.onNavigateTab?.call(1),
              leading: ProductVisual(
                name: item.productName,
                imageUrl: item.photoUrl,
              ),
              title: Text(item.productName),
              subtitle: Text(_formatQuantity(item.totalQuantity, item.unit)),
              trailing: Text(
                item.daysRemaining < 0
                    ? '${item.daysRemaining.abs()} gün geçti'
                    : '${item.daysRemaining} gün kaldı',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _statusColorFor(item),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShoppingPreview(HomeSummaryData data) {
    if (data.shoppingPreview.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Bekleyen alışveriş öğesi yok.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return Card(
      child: Column(
        children: [
          for (final item in data.shoppingPreview)
            ListTile(
              dense: true,
              leading: const Icon(
                Icons.radio_button_unchecked,
                size: 18,
                color: AppColors.primaryGreen,
              ),
              title: Text(item.name),
            ),
        ],
      ),
    );
  }
}