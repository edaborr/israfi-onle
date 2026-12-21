import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Kullanıcı kaydı ve çalışma alanı oluşturma
  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,
    required String workspaceName,
    required String workspaceType,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user!;

    // Kullanıcı bilgilerini kaydet
    await _db.collection('users').doc(user.uid).set({
      'name': name,
      'email': email,
    });

    // Çalışma alanı oluştur
    final workspace = await _db.collection('workspaces').add({
      'name': workspaceName,
      'type': workspaceType,
      'ownerId': user.uid,
    });

    // Kullanıcıyı çalışma alanına sahip olarak ekle
    await workspace.collection('members').doc(user.uid).set({
      'role': 'owner',
      'userId': user.uid,
    });

    return credential;
  }

  // Kullanıcı girişi
  Future<UserCredential> login(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Kullanıcı çıkışı
  Future<void> logout() async {
    await _auth.signOut();
  }
}
