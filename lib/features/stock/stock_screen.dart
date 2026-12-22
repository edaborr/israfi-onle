import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

class StockScreen extends StatelessWidget {
  const StockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stoklarım')),
      body: const EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Stoklarım',
        message: 'Ürün listesi, arama ve filtreler burada olacak.',
      ),
    );
  }
}