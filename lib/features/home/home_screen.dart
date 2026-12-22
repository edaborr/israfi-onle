import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
      body: const EmptyState(
        icon: Icons.home_outlined,
        title: 'Ana Sayfa',
        message: 'Özet kartları ve öncelikli ürünler burada görünecek.',
      ),
    );
  }
}