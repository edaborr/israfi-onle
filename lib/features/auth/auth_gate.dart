import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../session/session_gate.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'registration_state.dart';

/// Oturum varsa oturum yükleyicisi (ana menü), yoksa giriş/kayıt ekranını gösterir.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Akış bir kez oluşturulur. Her çizimde yenisi alınırsa ekran
  // "bekleniyor" durumuna döner ve kayıt formu sıfırlanır.
  final Stream<User?> _authStream = FirebaseAuth.instance.authStateChanges();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: registrationInProgress,
      builder: (context, registering, _) {
        return StreamBuilder<User?>(
          stream: _authStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasData && !registering) {
              return SessionGate(uid: snapshot.data!.uid);
            }
            return const _AuthFlow();
          },
        );
      },
    );
  }
}

class _AuthFlow extends StatefulWidget {
  const _AuthFlow();

  @override
  State<_AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<_AuthFlow> {
  bool _showRegister = false;

  @override
  Widget build(BuildContext context) {
    if (_showRegister) {
      return RegisterScreen(
        onShowLogin: () => setState(() => _showRegister = false),
      );
    }
    return LoginScreen(
      onShowRegister: () => setState(() => _showRegister = true),
    );
  }
}