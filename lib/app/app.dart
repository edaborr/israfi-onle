import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/auth_gate.dart';

class IsrafiOnleApp extends StatelessWidget {
  const IsrafiOnleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'İsrafı Önle',
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}