import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/notifications/notification_service.dart';
import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/app_images.dart';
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.memory(appImage('logo'), width: 34),
            const SizedBox(width: 10),
            const Text(
              'İsrafı Önle',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1F3D2B),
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
                Stack(
                  children: [
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Image.memory(appImage('leaf'), width: 110),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Merhaba, ${session.firstName}',
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Daha bilinçli bir tüketim için\nstoklarını takip et.',
                          style: TextStyle(fontSize: 14, height: 1.4),
                        ),
                        InkWell(
                          onTap: () => showWorkspaceSheet(context),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    '${workspace.name} · ${session.roleLabel}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.primaryGreen,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.expand_more, size: 18),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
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
                  if (session.canManageProducts) ...[
                    ElevatedButton.icon(
                      onPressed: () => widget.onNavigateTab?.call(1),
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text('Ürün ekle'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Card(
                    color: AppColors.lightGreen,
                    child: ListTile(
                      onTap: () => widget.onNavigateTab?.call(2),
                      leading: const Icon(
                        Icons.eco,
                        color: AppColors.primaryGreen,
                      ),
                      title: const Text(
                        'Gıda israfını azaltmak için küçük adımlar büyük fark yaratır.',
                        style: TextStyle(fontSize: 13),
                      ),
                      trailing: const Icon(Icons.chevron_right),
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
    Widget card(IconData icon, String label, int value, int tab, bool urgent) {
      return Expanded(
        child: SummaryCard(
          icon: icon,
          label: label,
          value: '$value',
          urgent: urgent,
          onTap: () => widget.onNavigateTab?.call(tab),
        ),
      );
    }

    return Row(
      children: [
        card(Icons.inventory_2_outlined, 'Toplam ürün', data.totalProducts, 1, false),
        const SizedBox(width: 10),
        card(
          Icons.warning_amber_rounded,
          'Tüketilmeli',
          data.toConsumeCount,
          1,
          data.toConsumeCount > 0,
        ),
        const SizedBox(width: 10),
        card(Icons.format_list_bulleted, 'Alışveriş listesi', data.shoppingCount, 2, false),
      ],
    );
  }

  Widget _buildPrioritySection(HomeSummaryData data) {
    if (data.priorityItems.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Öncelikli tüketilecek ürün bulunmuyor.'),
        ),
      );
    }

    final items = data.priorityItems.take(2).toList();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _buildPriorityCard(items[0])),
        const SizedBox(width: 12),
        Expanded(
          child: items.length > 1
              ? _buildPriorityCard(items[1])
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildPriorityCard(HomePriorityItem item) {
    final now = DateTime.now();
    final date = DateTime(now.year, now.month, now.day + item.daysRemaining);
    final color = _statusColorFor(item);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => widget.onNavigateTab?.call(1),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductVisual(
                name: item.productName,
                imageUrl: item.photoUrl,
                width: double.infinity,
                height: 136,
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
              const SizedBox(height: 4),
              const Text(
                'Son Tarih',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              Text(
                '${date.day.toString().padLeft(2, '0')}.'
                '${date.month.toString().padLeft(2, '0')}.${date.year}',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _formatQuantity(item.totalQuantity, item.unit),
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
