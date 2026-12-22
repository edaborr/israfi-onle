import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session/session_controller.dart';
import '../../core/widgets/widgets.dart';
import '../shell/main_shell.dart';
import 'workspace_sheet.dart';

/// Oturum bilgisini yükler. Hazırsa ana menüyü, hata varsa tekrar dene ekranını gösterir.
class SessionGate extends StatelessWidget {
  const SessionGate({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SessionController>(
      // Kullanıcı değişince denetleyici sıfırdan oluşur.
      key: ValueKey(uid),
      create: (_) => SessionController(uid: uid)..load(),
      child: const _SessionBody(),
    );
  }
}

class _SessionBody extends StatelessWidget {
  const _SessionBody();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();

    switch (session.status) {
      case SessionStatus.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));

      case SessionStatus.error:
        return Scaffold(
          body: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: 'Veriler yüklenemedi',
                  message: session.errorMessage,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: ElevatedButton(
                    onPressed: session.retry,
                    child: const Text('Tekrar dene'),
                  ),
                ),
                TextButton(
                  onPressed: () => FirebaseAuth.instance.signOut(),
                  child: const Text('Çıkış yap'),
                ),
              ],
            ),
          ),
        );

      case SessionStatus.ready:
        if (session.activeWorkspace == null) {
          return Scaffold(
            body: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const EmptyState(
                    icon: Icons.folder_open_outlined,
                    title: 'Çalışma alanı bulunamadı',
                    message: 'Başlamak için bir çalışma alanı oluşturun.',
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: ElevatedButton(
                      onPressed: () => showCreateWorkspaceDialog(context, session),
                      child: const Text('Çalışma alanı oluştur'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    child: const Text('Çıkış yap'),
                  ),
                ],
              ),
            ),
          );
        }
        return const MainShell();
    }
  }
}