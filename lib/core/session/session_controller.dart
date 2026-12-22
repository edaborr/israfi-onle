import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../models/user_model.dart';
import '../../models/workspace_model.dart';
import '../../services/member_service.dart';
import '../../services/user_service.dart';
import '../../services/workspace_service.dart';
import '../utils/auth_error_messages.dart';

enum SessionStatus { loading, ready, error }

/// Giriş yapan kullanıcının oturum bilgisi: kullanıcı, çalışma alanları,
/// aktif çalışma alanı ve o alandaki rol. Ekranlar bunu okur.
/// Sabit UID veya workspaceId kullanılmaz.
class SessionController extends ChangeNotifier {
  SessionController({required this.uid});

  final String uid;

  final UserService _userService = UserService();
  final WorkspaceService _workspaceService = WorkspaceService();
  final MemberService _memberService = MemberService();

  SessionStatus _status = SessionStatus.loading;
  String? _errorMessage;
  UserModel? _user;
  List<WorkspaceModel> _workspaces = const [];
  WorkspaceModel? _active;
  String? _role;
  bool _disposed = false;

  SessionStatus get status => _status;
  String? get errorMessage => _errorMessage;
  UserModel? get user => _user;
  List<WorkspaceModel> get workspaces => _workspaces;
  WorkspaceModel? get activeWorkspace => _active;

  /// 'owner', 'manager', 'employee' veya henüz yüklenmediyse null.
  String? get role => _role;

  bool get isBusiness => _active?.type == 'business';
  bool get isOwner => _role == 'owner';
  bool get isManager => _role == 'manager';

  /// Ürün ekleme, düzenleme ve silme: sahip ve yönetici.
  bool get canManageProducts => isOwner || isManager;

  /// Personel ekleme, çıkarma ve rol değiştirme: yalnızca sahip.
  bool get canManageMembers => isOwner;

  String get roleLabel => roleLabelOf(_role);
  String get workspaceTypeLabel => typeLabel(_active?.type ?? 'home');

  String get firstName {
    final full = _user?.name.trim();
    if (full != null && full.isNotEmpty) return full.split(' ').first;
    final email = FirebaseAuth.instance.currentUser?.email;
    return email?.split('@').first ?? '';
  }

  static String typeLabel(String type) => type == 'business' ? 'İşletme' : 'Ev';

  static String roleLabelOf(String? role) {
    switch (role) {
      case 'owner':
        return 'Sahip';
      case 'manager':
        return 'Yönetici';
      case 'employee':
        return 'Çalışan';
      default:
        return '—';
    }
  }

  /// Kullanıcıyı, çalışma alanlarını ve aktif alandaki rolü yükler.
  Future<void> load({String? preferWorkspaceId}) async {
    try {
      final loadedUser = await _userService.getUser(uid);
      final list = await _workspaceService.getUserWorkspaces(uid);

      WorkspaceModel? selected;
      if (list.isNotEmpty) {
        final wantedId = preferWorkspaceId ?? _active?.id;
        selected = list.firstWhere(
          (w) => w.id == wantedId,
          orElse: () => list.first,
        );
      }

      String? loadedRole;
      if (selected != null) {
        loadedRole = await _memberService.getMemberRole(selected.id, uid);
      }

      _user = loadedUser;
      _workspaces = list;
      _active = selected;
      _role = loadedRole;
      _errorMessage = null;
      _status = SessionStatus.ready;
    } catch (e, st) {
      debugPrint('Oturum yüklenemedi: $e\n$st');
      _errorMessage = authErrorMessage(e);
      _status = SessionStatus.error;
    }
    _safeNotify();
  }

  /// Hata ekranındaki "Tekrar dene" düğmesi için.
  Future<void> retry() async {
    _status = SessionStatus.loading;
    _safeNotify();
    await load();
  }

  /// Aktif çalışma alanını değiştirir ve o alandaki rolü okur.
  Future<void> selectWorkspace(WorkspaceModel workspace) async {
    if (workspace.id == _active?.id) return;

    _active = workspace;
    _role = null;
    _safeNotify();

    try {
      _role = await _memberService.getMemberRole(workspace.id, uid);
    } catch (e, st) {
      debugPrint('Rol okunamadı: $e\n$st');
    }
    _safeNotify();
  }

  /// Yeni çalışma alanı oluşturur ve onu aktif yapar. Hata olursa fırlatır.
  Future<void> createWorkspace({
    required String name,
    required String type,
  }) async {
    final id = await _workspaceService.createWorkspace(
      WorkspaceModel(id: '', name: name, type: type, ownerId: uid),
    );
    await load(preferWorkspaceId: id);
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}