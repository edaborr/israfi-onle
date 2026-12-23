import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Flutter'ın widget sistemi ve platform servisleri kullanılmadan önce
  // Flutter motorunun hazır hale gelmesini sağlıyoruz.
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase'i uygulama başlamadan önce başlatıyoruz.
  // Platforma göre gerekli Firebase ayarları firebase_options.dart
  // dosyasındaki DefaultFirebaseOptions üzerinden alınır.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Firebase App Check'i etkinleştiriyoruz.
  // Debug ortamında AndroidDebugProvider, gerçek uygulamada ise
  // Play Integrity kullanılacak şekilde ortamı kontrol ediyoruz.
  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider(),
  );

  // Flutter uygulamasını başlatıyoruz.
  // Buradaki IsrafiOnleApp, app/app.dart dosyasında tanımlanan
  // projenin ana uygulama widget'ıdır.
  runApp(const IsrafiOnleApp());
}