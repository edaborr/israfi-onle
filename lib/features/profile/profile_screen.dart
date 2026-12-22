import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: const EmptyState(
        icon: Icons.person_outline,
        title: 'Profil',
        message: 'Hesap bilgileri, hatırlatma ayarı ve çıkış burada olacak.',
      ),
    );
  }
}