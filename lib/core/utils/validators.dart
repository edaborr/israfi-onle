/// Form alanları için ortak doğrulama kuralları.
class Validators {
  Validators._();

  static String? required(String? value, String message) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'E-posta adresini girin.';
    if (!text.contains('@') || !text.contains('.')) {
      return 'Geçerli bir e-posta adresi girin.';
    }
    return null;
  }

  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Şifre girin.';
    if (value.length < 6) return 'Şifre en az 6 karakter olmalı.';
    return null;
  }
}