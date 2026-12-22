import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

class SuggestionsScreen extends StatelessWidget {
  const SuggestionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İsrafı önleme önerileri')),
      body: const EmptyState(
        icon: Icons.lightbulb_outline,
        title: 'Öneriler',
        message: 'Önce tüketilecek ürünler, tarifler ve alışveriş listesi burada olacak.',
      ),
    );
  }
}