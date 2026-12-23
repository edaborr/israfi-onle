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
        title: const Text('İsrafı Önle'),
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
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Merhaba, ${session.firstName}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Daha bilinçli bir tüketim için stoklarını takip et.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => showWorkspaceSheet(context),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(
                            workspace.type == 'business'
                                ? Icons.storefront_outlined
                                : Icons.home_outlined,
                            color: AppColors.primaryGreen,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  workspace.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${session.workspaceTypeLabel} · ${session.roleLabel}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.expand_more),
                        ],
                      ),
                    ),
                  ),
                ),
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
    return Row(
      children: [
        Expanded(
          child: SummaryCard(
            icon: Icons.inventory_2_outlined,
            label: 'Toplam ürün',
            value: data.totalProducts.toString(),
            onTap: () => widget.onNavigateTab?.call(1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SummaryCard(
            icon: Icons.warning_amber_rounded,
            label: 'Tüketilmeli',
            value: data.toConsumeCount.toString(),
            urgent: data.toConsumeCount > 0,
            onTap: () => widget.onNavigateTab?.call(1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SummaryCard(
            icon: Icons.format_list_bulleted,
            label: 'Alışveriş listesi',
            value: data.shoppingCount.toString(),
            onTap: () => widget.onNavigateTab?.call(2),
          ),
        ),
      ],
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
    return Column(
      children: [
        for (final item in preview) ...[
          ProductTile(
            name: item.productName,
            quantityText: _formatQuantity(item.totalQuantity, item.unit),
            dateText: item.daysRemaining < 0
                ? '${item.daysRemaining.abs()} gün geçti'
                : '${item.daysRemaining} gün kaldı',
            statusColor: _statusColorFor(item),
            imageUrl: item.photoUrl,
            onTap: () => widget.onNavigateTab?.call(1),
          ),
          const SizedBox(height: 10),
        ],
      ],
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
              trailing: const StatusBadge(label: 'Bekliyor'),
            ),
        ],
      ),
    );
  }
}