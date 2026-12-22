import 'package:flutter/foundation.dart';

/// Kayıt sırasında Firestore kayıtları yazılırken true olur.
/// Böylece hesap açılır açılmaz ana menü açılmaz, kayıtlar tamamlanınca açılır.
final ValueNotifier<bool> registrationInProgress = ValueNotifier<bool>(false);