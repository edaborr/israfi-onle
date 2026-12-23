import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/auth_gate.dart';

class IsrafiOnleApp extends StatelessWidget {
  const IsrafiOnleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Debug modunda sağ üstte görünen "DEBUG" yazısını kaldırıyoruz.
      debugShowCheckedModeBanner: false,

      // Uygulamanın genel adı.
      title: 'İsrafı Önle',

      // Projenin ortak tema ayarlarını kullanıyoruz.
      // Renk, yazı tipi ve benzeri genel tasarım ayarları
      // AppTheme.light içerisinde merkezi olarak tanımlanmış.
      theme: AppTheme.light,

      // Uygulama açıldığında gösterilecek başlangıç widget'ı.
      // AuthGate kullanıcının giriş durumunu kontrol ederek
      // kullanıcıyı uygun ekrana yönlendiriyor.
      home: const AuthGate(),
    );
  }
}