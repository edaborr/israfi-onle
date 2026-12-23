import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../reports/waste_report_screen.dart';
import '../staff/staff_screen.dart';
import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/utils/validators.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../session/workspace_sheet.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _linen = Color(0xFFEFE4D2);
  static const _shadows = [
    BoxShadow(
      color: Color(0x174D361F),
      blurRadius: 18,
      offset: Offset(0, 7),
    ),
    BoxShadow(
      color: Color(0x0D4D361F),
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
  ];

  Widget _profileCard({required Widget child}) {
    const radius = BorderRadius.all(Radius.circular(20));
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: _shadows,
      ),
      child: Material(
        color: const Color(0xFFFFFDFC),
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }

  void _message(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _editName(
    BuildContext context,
    SessionController session,
  ) async {
    final user = session.user;
    if (user == null) return;

    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: user.name),
    );
    if (newName == null || newName == user.name) return;

    try {
      await UserService().updateUser(
        UserModel(uid: user.uid, name: newName, email: user.email),
      );
      await session.load();
      if (context.mounted) _message(context, 'Adınız güncellendi.');
    } catch (e) {
      if (context.mounted) _message(context, authErrorMessage(e));
    }
  }

  Future<void> _copyUid(BuildContext context, String uid) async {
    await Clipboard.setData(ClipboardData(text: uid));
    if (context.mounted) _message(context, 'Kullanıcı kimliği kopyalandı.');
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Çıkış yapılsın mı?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Çıkış yap'),
          ),
        ],
      ),
    );
    if (ok == true) await AuthService().logout();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final user = session.user;
    final workspace = session.activeWorkspace;
    final name = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim()
        : session.firstName;
    final initial = name.isNotEmpty ? name.characters.first.toUpperCase() : '?';

    return Scaffold(
      backgroundColor: _linen,
      appBar: AppBar(
        backgroundColor: _linen,
        foregroundColor: const Color(0xFF183E2D),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: const Text('Profil'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _profileCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.lightGreen,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Adı düzenle',
                    onPressed: () => _editName(context, session),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (workspace != null)
            _profileCard(
              child: InkWell(
                onTap: () => showWorkspaceSheet(context),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        workspace.type == 'business'
                            ? Icons.storefront_outlined
                            : Icons.home_outlined,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Aktif çalışma alanı',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              workspace.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${session.workspaceTypeLabel} · ${session.roleLabel}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.swap_horiz),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          _profileCard(
            child: ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: const Text('Kullanıcı kimliği'),
              subtitle: Text(
                session.uid,
                style: const TextStyle(fontSize: 12),
              ),
              trailing: IconButton(
                tooltip: 'Kopyala',
                onPressed: () => _copyUid(context, session.uid),
                icon: const Icon(Icons.copy_outlined),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: Text(
              'Bir işletmenin sahibi sizi personel olarak eklemek isterse bu '
              'kimliği ona gönderin.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          if (workspace != null && session.canManageProducts) ...[
            const SizedBox(height: 14),
            _profileCard(
              child: ListTile(
                leading: const Icon(Icons.bar_chart_outlined),
                title: const Text('İsraf raporu'),
                subtitle: const Text('İsraf edilen ürünler ve tahmini kayıp'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        WasteReportScreen(workspaceId: workspace.id),
                  ),
                ),
              ),
            ),
          ],
          if (workspace != null &&
              session.isBusiness &&
              session.canManageProducts) ...[
            const SizedBox(height: 14),
            _profileCard(
              child: ListTile(
                leading: const Icon(Icons.groups_outlined),
                title: const Text('Personel yönetimi'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StaffScreen(
                      workspaceId: workspace.id,
                      canManage: session.canManageMembers,
                      currentUid: session.uid,
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          DecoratedBox(
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(16)),
              boxShadow: _shadows,
            ),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 52),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout),
              label: const Text('Çıkış yap'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cream,
      title: const Text('Adı düzenle'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          textCapitalization: TextCapitalization.words,
          validator: (v) => Validators.required(v, 'Ad soyadınızı girin.'),
          decoration: const InputDecoration(labelText: 'Ad soyad'),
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
              Navigator.pop(context, _controller.text.trim());
            }
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
