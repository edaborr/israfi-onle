import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/widgets.dart';

class IsrafiOnleApp extends StatelessWidget {
  const IsrafiOnleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'İsrafı Önle',
      theme: AppTheme.light,
      home: const _ThemePreviewScreen(),
    );
  }
}

/// Geçici ekran: bileşenleri denemek için. Alt menü adımında silinecek.
class _ThemePreviewScreen extends StatefulWidget {
  const _ThemePreviewScreen();

  @override
  State<_ThemePreviewScreen> createState() => _ThemePreviewScreenState();
}

class _ThemePreviewScreenState extends State<_ThemePreviewScreen> {
  static const _filters = ['Tümü', 'Yaklaşan', 'Tarihi geçti', 'Meyve-Sebze'];

  int _tab = 1;
  int _chip = 0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Bileşen önizleme')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Merhaba, Eda',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(
                child: SummaryCard(
                  icon: Icons.inventory_2_outlined,
                  label: 'Toplam ürün',
                  value: '24',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: SummaryCard(
                  icon: Icons.warning_amber_rounded,
                  label: 'Tüketilmeli',
                  value: '3',
                  urgent: true,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: SummaryCard(
                  icon: Icons.format_list_bulleted,
                  label: 'Alışveriş listesi',
                  value: '5',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Öncelikli tüket',
            actionLabel: 'Tümünü gör',
            onAction: () {},
          ),
          const SizedBox(height: 12),
          FilterChipBar(
            labels: _filters,
            selectedIndex: _chip,
            onSelected: (i) => setState(() => _chip = i),
          ),
          const SizedBox(height: 12),
          const ProductTile(
            name: 'Süt',
            quantityText: '1 Litre',
            dateText: '14.12.2026',
            statusColor: AppColors.alertRed,
            icon: Icons.local_drink_outlined,
          ),
          const SizedBox(height: 10),
          const ProductTile(
            name: 'Ispanak',
            quantityText: '250 g',
            dateText: '15.12.2026',
            statusColor: AppColors.statusOrange,
            icon: Icons.eco_outlined,
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              StatusBadge(label: '1 Litre', urgent: true),
              SizedBox(width: 8),
              StatusBadge(label: '250 g'),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () {
              final isInitialized = Firebase.apps.isNotEmpty;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isInitialized
                        ? 'Firebase başarıyla başlatıldı!'
                        : 'Firebase henüz başlatılmadı.',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.cloud_done_outlined),
            label: const Text('Firebase bağlantısını kontrol et'),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Ana Sayfa',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Stoklarım',
          ),
          NavigationDestination(
            icon: Icon(Icons.lightbulb_outline),
            selectedIcon: Icon(Icons.lightbulb),
            label: 'Öneriler',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}