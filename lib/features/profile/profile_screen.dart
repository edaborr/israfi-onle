import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';
import '../../services/auth_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: Column(
        children: [
          const Expanded(
            child: EmptyState(
              icon: Icons.person_outline,
              title: 'Profil',
              message: 'Hesap bilgileri ve ayarlar burada olacak.',
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: ElevatedButton.icon(
              onPressed: () => AuthService().logout(),
              icon: const Icon(Icons.logout),
              label: const Text('Çıkış yap'),
            ),
          ),
        ],
      ),
    );
  }
}