import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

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

/// Geçici ekran: temayı görsele göre denemek için.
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
      appBar: AppBar(title: const Text('Tema önizleme')),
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
          Row(
            children: const [
              Expanded(
                child: _SummaryCard(
                  icon: Icons.inventory_2_outlined,
                  label: 'Toplam ürün',
                  value: '24',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _SummaryCard(
                  icon: Icons.warning_amber_rounded,
                  label: 'Tüketilmeli',
                  value: '3',
                  urgent: true,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _SummaryCard(
                  icon: Icons.format_list_bulleted,
                  label: 'Alışveriş listesi',
                  value: '5',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const TextField(
            decoration: InputDecoration(
              hintText: 'Ürün ara...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < _filters.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_filters[i]),
                      selected: _chip == i,
                      onSelected: (_) => setState(() => _chip = i),
                      labelStyle: TextStyle(
                        fontSize: 13,
                        color: _chip == i
                            ? AppColors.white
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.local_drink_outlined,
                  color: AppColors.primaryGreen,
                ),
              ),
              title: const Text(
                'Süt',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('1 Litre'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.circle, size: 8, color: AppColors.alertRed),
                  SizedBox(width: 6),
                  Text('14.12.2026', style: TextStyle(fontSize: 13)),
                  Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: const [
              _Badge(label: '1 Litre', urgent: true),
              SizedBox(width: 8),
              _Badge(label: '250 g'),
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    this.urgent = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final color = urgent ? AppColors.alertRed : AppColors.textPrimary;

    return Card(
      color: urgent ? AppColors.peach : AppColors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, this.urgent = false});

  final String label;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: urgent ? AppColors.peach : AppColors.lightGreen,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: urgent ? AppColors.alertRed : AppColors.primaryGreen,
        ),
      ),
    );
  }
}
