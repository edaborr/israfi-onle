import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../session/workspace_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final workspace = session.activeWorkspace;

    return Scaffold(
      appBar: AppBar(
        title: const Text('İsrafı Önle'),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Merhaba, ${session.firstName}',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          if (workspace != null)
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
          const SizedBox(height: 24),
          const EmptyState(
            icon: Icons.dashboard_outlined,
            title: 'Özet burada olacak',
            message:
                'Toplam ürün, yaklaşan tarihler ve öncelikli ürünler sonraki adımlarda eklenecek.',
          ),
        ],
      ),
    );
  }
}