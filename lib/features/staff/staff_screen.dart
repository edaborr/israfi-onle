import 'package:flutter/material.dart';

import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../models/member_model.dart';
import '../../services/member_service.dart';
import '../../services/user_service.dart';

class _StaffData {
  _StaffData(this.members, this.names);

  final List<MemberModel> members;
  final Map<String, String> names;
}

class StaffScreen extends StatefulWidget {
  const StaffScreen({
    super.key,
    required this.workspaceId,
    required this.canManage,
    required this.currentUid,
  });

  final String workspaceId;

  /// Yalnızca işletme sahibi: personel ekle, çıkar, rol değiştir.
  final bool canManage;
  final String currentUid;

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  static const _order = {'owner': 0, 'manager': 1, 'employee': 2};

  final MemberService _memberService = MemberService();
  final UserService _userService = UserService();

  late Future<_StaffData> _future = _load();
  bool _busy = false;

  Future<_StaffData> _load() async {
    final members = await _memberService.getMembers(widget.workspaceId);
    members.sort(
      (a, b) => (_order[a.role] ?? 9).compareTo(_order[b.role] ?? 9),
    );

    final names = <String, String>{};
    await Future.wait(
      members.map((m) async {
        try {
          final user = await _userService.getUser(m.userId);
          final name = user?.name.trim() ?? '';
          if (name.isNotEmpty) names[m.userId] = name;
        } catch (_) {
          // Ad okunamazsa kısa kimlik gösterilir.
        }
      }),
    );

    return _StaffData(members, names);
  }

  void _reload() => setState(() => _future = _load());

  String _message(Object e) {
    final text = e.toString();
    return text.startsWith('Exception: ')
        ? text.substring('Exception: '.length)
        : authErrorMessage(e);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      _snack(done);
      _reload();
    } catch (e) {
      if (mounted) _snack(_message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    final result = await showDialog<({String uid, String role})>(
      context: context,
      builder: (_) => const _AddStaffDialog(),
    );
    if (result == null) return;

    await _run(
      () => _memberService.addMember(
        workspaceId: widget.workspaceId,
        userId: result.uid,
        role: result.role,
      ),
      'Personel eklendi.',
    );
  }

  Future<void> _changeRole(MemberModel member, String role) {
    return _run(
      () => _memberService.updateMemberRole(
        workspaceId: widget.workspaceId,
        userId: member.userId,
        role: role,
      ),
      'Rol güncellendi.',
    );
  }

  Future<void> _remove(MemberModel member, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Personel çıkarılsın mı?'),
        content: Text('$name işletmeden çıkarılacak.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Çıkar'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    await _run(
      () => _memberService.removeMember(
        workspaceId: widget.workspaceId,
        userId: member.userId,
      ),
      'Personel çıkarıldı.',
    );
  }

  String _displayName(MemberModel m, Map<String, String> names) {
    final name = names[m.userId];
    if (name != null) return name;
    final id = m.userId;
    return 'Kullanıcı ${id.length > 6 ? id.substring(0, 6) : id}…';
  }

  Widget _row(MemberModel m, Map<String, String> names) {
    final name = _displayName(m, names);
    final isMe = m.userId == widget.currentUid;
    final showMenu = widget.canManage && !m.isOwner;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.lightGreen,
        child: Text(
          name.characters.first.toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.primaryGreen,
          ),
        ),
      ),
      title: Text(
        isMe ? '$name (Sen)' : name,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: StatusBadge(label: SessionController.roleLabelOf(m.role)),
        ),
      ),
      trailing: showMenu
          ? PopupMenuButton<String>(
              enabled: !_busy,
              onSelected: (value) {
                if (value == 'remove') {
                  _remove(m, name);
                } else {
                  _changeRole(m, value);
                }
              },
              itemBuilder: (_) => [
                if (!m.isManager)
                  const PopupMenuItem(
                    value: 'manager',
                    child: Text('Yönetici yap'),
                  ),
                if (!m.isEmployee)
                  const PopupMenuItem(
                    value: 'employee',
                    child: Text('Çalışan yap'),
                  ),
                const PopupMenuItem(
                  value: 'remove',
                  child: Text('İşletmeden çıkar'),
                ),
              ],
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Personel yönetimi')),
      floatingActionButton: widget.canManage
          ? FloatingActionButton.extended(
              onPressed: _busy ? null : _add,
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: AppColors.white,
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Personel ekle'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          _reload();
          try {
            await _future;
          } catch (_) {}
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
          children: [
            if (!widget.canManage)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Personel ekleme, çıkarma ve rol değiştirme yalnızca '
                  'işletme sahibine açıktır.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            FutureBuilder<_StaffData>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Column(
                    children: [
                      ErrorBanner(message: _message(snapshot.error!)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _reload,
                        child: const Text('Tekrar dene'),
                      ),
                    ],
                  );
                }
                final data = snapshot.data!;
                if (data.members.isEmpty) {
                  return const EmptyState(
                    icon: Icons.groups_outlined,
                    title: 'Personel yok',
                  );
                }
                return Card(
                  child: Column(
                    children: [
                      for (final m in data.members) _row(m, data.names),
                    ],
                  ),
                );
              },
            ),
            if (widget.canManage)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Personel eklemek için kişinin Profil ekranındaki '
                  '"Kullanıcı kimliği"ni kopyalayıp size göndermesini isteyin.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AddStaffDialog extends StatefulWidget {
  const _AddStaffDialog();

  @override
  State<_AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends State<_AddStaffDialog> {
  final _formKey = GlobalKey<FormState>();
  final _uid = TextEditingController();
  String _role = 'employee';

  @override
  void dispose() {
    _uid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cream,
      title: const Text('Personel ekle'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _uid,
              validator: (v) =>
                  Validators.required(v, 'Kullanıcı kimliğini girin.'),
              decoration: const InputDecoration(labelText: 'Kullanıcı kimliği'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Rol'),
              items: const [
                DropdownMenuItem(value: 'employee', child: Text('Çalışan')),
                DropdownMenuItem(value: 'manager', child: Text('Yönetici')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _role = v);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, (uid: _uid.text.trim(), role: _role));
            }
          },
          child: const Text('Ekle'),
        ),
      ],
    );
  }
}