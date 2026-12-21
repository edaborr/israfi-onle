import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/workspace_model.dart';

class WorkspaceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Yeni çalışma alanı oluşturur.
  Future<String> createWorkspace(WorkspaceModel workspace) async {
    final docRef = await _db.collection('workspaces').add(workspace.toMap());

    // Çalışma alanı sahibini üye olarak ekler.
    await docRef.collection('members').doc(workspace.ownerId).set({
      'role': 'owner',
      'userId': workspace.ownerId,
    });

    return docRef.id;
  }

  // Kullanıcının üye olduğu çalışma alanlarını getirir.
  Future<List<WorkspaceModel>> getUserWorkspaces(String userId) async {
    final memberSnapshot = await _db
        .collectionGroup('members')
        .where('userId', isEqualTo: userId)
        .get();

    final List<WorkspaceModel> workspaces = [];

    for (final member in memberSnapshot.docs) {
      final workspaceRef = member.reference.parent.parent;

      if (workspaceRef == null) continue;

      final workspaceSnapshot = await workspaceRef.get();

      if (workspaceSnapshot.exists) {
        workspaces.add(
          WorkspaceModel.fromMap(
            workspaceSnapshot.id,
            workspaceSnapshot.data()!,
          ),
        );
      }
    }

    return workspaces;
  }

  // Tek bir çalışma alanının bilgilerini getirir.
  Future<WorkspaceModel?> getWorkspace(String workspaceId) async {
    final snapshot = await _db.collection('workspaces').doc(workspaceId).get();

    if (!snapshot.exists) {
      return null;
    }

    return WorkspaceModel.fromMap(snapshot.id, snapshot.data()!);
  }
}
