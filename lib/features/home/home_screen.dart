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
        centerTitle: false,
        titleSpacing: 20,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.eco, color: AppColors.primaryGreen, size: 28),
            SizedBox(width: 8),
            Text(
              'İsrafı Önle',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryGreen,
              ),
            ),
          ],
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
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Merhaba, ${session.firstName}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Daha bilinçli bir tüketim için stoklarını takip et.',
                        style: TextStyle(color: AppColors.lightGreen),
                      ),
                      const SizedBox(height: 16),
                      Material(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => showWorkspaceSheet(context),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Icon(
                                  workspace.type == 'business'
                                      ? Icons.storefront_outlined
                                      : Icons.home_outlined,
                                  color: AppColors.primaryGreen,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${workspace.name} · ${session.workspaceTypeLabel} · ${session.roleLabel}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.expand_more),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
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
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.eco_outlined, color: AppColors.primaryGreen),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Gıda israfını azaltmak için küçük adımlar büyük fark yaratır.',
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in preview)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _buildPriorityCard(item),
            ),
        ],
      ),
    );
  }

  Widget _buildPriorityCard(HomePriorityItem item) {
    final color = _statusColorFor(item);
    return SizedBox(
      width: 156,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => widget.onNavigateTab?.call(1),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProductVisual(
                  name: item.productName,
                  imageUrl: item.photoUrl,
                  width: double.infinity,
                  height: 92,
                ),
                const SizedBox(height: 10),
                Text(
                  item.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _formatQuantity(item.totalQuantity, item.unit),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.daysRemaining < 0
                      ? '${item.daysRemaining.abs()} gün geçti'
                      : '${item.daysRemaining} gün kaldı',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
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
              trailing: const StatusBadge(label: 'Bekliyor'),
            ),
        ],
      ),
    );
  }
}