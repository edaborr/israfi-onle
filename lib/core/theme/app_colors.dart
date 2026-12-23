import 'package:flutter/material.dart';

/// Uygulamada kullanılan renkleri merkezi olarak tutar.
/// Böylece aynı renk farklı ekranlarda tekrar kullanılacağı zaman
/// renk kodunu yeniden yazmak yerine buradaki sabit üzerinden alınır.
class AppColors {
  // Bu sınıftan nesne oluşturulmasını engelliyoruz.
  // Renklerin tamamına static olarak erişildiği için
  // AppColors() şeklinde bir nesne oluşturmaya ihtiyaç yok.
  AppColors._();

  // Proje belgesindeki ana renkler
  static const Color cream = Color(0xFFFBF7F0);
  static const Color primaryGreen = Color(0xFF31533A);
  static const Color lightGreen = Color(0xFFE4E8DA);
  static const Color peach = Color(0xFFFBE4D7);
  static const Color alertRed = Color(0xFFBD3F28);

  // Görselden bakarak eklenen yardımcı renkler
  static const Color white = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1F2A22);
  static const Color textSecondary = Color(0xFF6B746C);
  static const Color border = Color(0xFFEAE5DA);
  static const Color statusOrange = Color(0xFFE0782F);
  static const Color statusGreen = Color(0xFF4E8A5B);
}