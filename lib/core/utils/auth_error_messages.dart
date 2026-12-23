import 'package:firebase_auth/firebase_auth.dart';

/// Firebase hatalarını kullanıcıya anlaşılır Türkçe mesaja çevirir.
String authErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'E-posta adresi geçerli görünmüyor.';
      case 'user-disabled':
        return 'Bu hesap devre dışı bırakılmış.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-posta veya şifre hatalı.';
      case 'email-already-in-use':
        return 'Bu e-posta ile zaten bir hesap var. Giriş yapmayı deneyin.';
      case 'weak-password':
        return 'Şifre çok zayıf. En az 6 karakter kullanın.';
      case 'network-request-failed':
        return 'İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edin.';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı. Biraz bekleyip tekrar deneyin.';
      case 'operation-not-allowed':
        return 'E-posta ile giriş Firebase projesinde açık değil.';
      default:
        return 'İşlem tamamlanamadı (${error.code}).';
    }
  }

  if (error is FirebaseException) {
        if (error.code == 'permission-denied') {
      return 'Bu işlem için yetkiniz yok ya da güvenlik kuralları buna izin '
          'vermiyor.';
    }
    if (error.code == 'unavailable') {
      return 'Sunucuya ulaşılamıyor. İnternet bağlantınızı kontrol edin.';
    }
    return 'Bir hata oluştu (${error.code}).';
  }

  return 'Beklenmeyen bir hata oluştu.';
}