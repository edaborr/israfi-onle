import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const IsrafiOnleApp());
}

class IsrafiOnleApp extends StatelessWidget {
  const IsrafiOnleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'İsrafı Önle',
      home: Scaffold(
        backgroundColor: const Color(0xFFFBF7F0),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Firebase bağlantısı hazır:\n${Firebase.app().options.projectId}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF31533A),
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}