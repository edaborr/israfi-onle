import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Uygulamanın genel görünümü: yuvarlak köşeli kartlar, ince çerçeve, sade çizgi ikonlar.
class AppTheme {
  // Bu sınıftan nesne oluşturulmasını engelliyoruz.
  // AppTheme doğrudan kullanılacak tema ayarlarını sağlayan yardımcı bir sınıf.
  AppTheme._();

  // Uygulamanın açık tema yapılandırmasını oluşturur.
  // App.dart içerisindeki MaterialApp bu temayı kullanıyor.
  static ThemeData get light {
    // Uygulamanın temel renk şemasını oluşturuyoruz.
    // primary, secondary, error gibi Material renklerinin hangi
    // proje renklerini kullanacağını burada belirliyoruz.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primaryGreen,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primaryGreen,
      onPrimary: AppColors.white,
      secondary: AppColors.lightGreen,
      onSecondary: AppColors.primaryGreen,
      error: AppColors.alertRed,
      surface: AppColors.white,
      onSurface: AppColors.textPrimary,
    );

    // Material 3 tasarım sistemini kullanarak temel ThemeData'yı oluşturuyoruz.
    final base = ThemeData(useMaterial3: true, colorScheme: colorScheme);

    // Uygulamadaki genel metinlerin varsayılan rengini proje temasındaki
    // ana metin rengine bağlıyoruz.
    final textTheme = base.textTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    // Temel temayı proje tasarımına göre özelleştirip geri döndürüyoruz.
    // MaterialApp içerisindeki theme: AppTheme.light bu ThemeData'yı kullanıyor.
    return base.copyWith(
      // Scaffold kullanan ekranların varsayılan arka plan rengi.
      scaffoldBackgroundColor: AppColors.cream,

      // Uygulamanın genel metin temasını kullanıyoruz.
      textTheme: textTheme,

      // AppBar kullanılan ekranların ortak görünümünü belirler.
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),

      // Uygulamadaki Card widget'larının ortak görünümünü belirler.
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 1.5,
        shadowColor: const Color(0x33000000),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      // FloatingActionButton kullanılan yerlerin ortak görünümünü belirler.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: AppColors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      // SnackBar'ların uygulama genelindeki ortak görünümünü belirler.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      // Dialog widget'larının ortak görünümünü belirler.
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),

      // BottomSheet kullanılan yerlerin ortak görünümünü belirler.
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),

      // CircularProgressIndicator gibi progress göstergelerinin
      // varsayılan rengini belirler.
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primaryGreen,
      ),

      // ElevatedButton kullanılan yerlerin ortak görünümünü belirler.
      // Böylece her butonda aynı renk, boyut ve köşe yapısını tekrar
      // tekrar yazmak zorunda kalınmaz.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: AppColors.white,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      // TextField / TextFormField gibi giriş alanlarının ortak görünümünü belirler.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        prefixIconColor: AppColors.textSecondary,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

        // TextField normal durumdayken kullanılacak kenarlık.
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),

        // Kullanıcı alana henüz dokunmamışken kullanılacak kenarlık.
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),

        // Kullanıcı TextField'a tıkladığında/focus olduğunda kullanılacak kenarlık.
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.primaryGreen, width: 1.5),
        ),
      ),

      // Chip widget'larının ortak görünümünü belirler.
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.white,
        selectedColor: AppColors.primaryGreen,
        side: BorderSide(color: AppColors.border),
        shape: StadiumBorder(),
        showCheckmark: false,
      ),

      // Alt navigasyon çubuğunun genel görünümünü belirler.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        elevation: 8,
        shadowColor: const Color(0x1A000000),
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.lightGreen,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,

        // NavigationBar içerisindeki ikonların seçili/seçili olmayan
        // durumlara göre nasıl görüneceğini belirliyoruz.
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);

          return IconThemeData(
            size: 26,
            color: selected ? AppColors.primaryGreen : AppColors.textSecondary,
          );
        }),

        // NavigationBar içerisindeki yazıların seçili/seçili olmayan
        // durumlara göre boyut, kalınlık ve rengini belirliyoruz.
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);

          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primaryGreen : AppColors.textSecondary,
          );
        }),
      ),
    );
  }
}