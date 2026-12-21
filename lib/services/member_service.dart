import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/member_model.dart';

class MemberService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _members(String workspaceId) {
    return _db.collection('workspaces').doc(workspaceId).collection('members');
  }

  // Geçerli personel rollerini kontrol eder.
  void _validateRole(String role) {
    if (role != 'manager' && role != 'employee') {
      throw Exception('Geçersiz personel rolü.');
    }
  }

  // İşletmedeki personelleri listeler.
  Future<List<MemberModel>> getMembers(String workspaceId) async {
    final snapshot = await _members(workspaceId).get();

    return snapshot.docs.map((doc) {
      return MemberModel.fromMap(doc.data());
    }).toList();
  }

  // Kullanıcının çalışma alanındaki rolünü getirir.
  Future<String?> getMemberRole(String workspaceId, String userId) async {
    final snapshot = await _members(workspaceId).doc(userId).get();

    if (!snapshot.exists) return null;

    return snapshot.data()!['role'] as String;
  }

  // İşletmeye yeni personel ekler.
  Future<void> addMember({
    required String workspaceId,
    required String userId,
    required String role,
  }) async {
    _validateRole(role);

    final uid = userId.trim();

    if (uid.isEmpty || uid.contains('/')) {
      throw Exception('Geçersiz kullanıcı kimliği.');
    }

    final ref = _members(workspaceId).doc(uid);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (snapshot.exists) {
        throw Exception('Kullanıcı zaten işletmenin üyesi.');
      }

      final member = MemberModel(userId: uid, role: role);

      transaction.set(ref, member.toMap());
    });
  }

  // Personelin rolünü değiştirir.
  Future<void> updateMemberRole({
    required String workspaceId,
    required String userId,
    required String role,
  }) async {
    _validateRole(role);

    final ref = _members(workspaceId).doc(userId);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        throw Exception('Personel bulunamadı.');
      }

      if (snapshot.data()!['role'] == 'owner') {
        throw Exception('İşletme sahibinin rolü değiştirilemez.');
      }

      transaction.update(ref, {'role': role});
    });
  }

  // Personeli işletmeden çıkarır.
  Future<void> removeMember({
    required String workspaceId,
    required String userId,
  }) async {
    final ref = _members(workspaceId).doc(userId);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        throw Exception('Personel bulunamadı.');
      }

      if (snapshot.data()!['role'] == 'owner') {
        throw Exception('İşletme sahibi çıkarılamaz.');
      }

      transaction.delete(ref);
    });
  }
}
