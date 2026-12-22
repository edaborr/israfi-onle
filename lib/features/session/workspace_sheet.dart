import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';

IconData _typeIcon(String type) =>
    type == 'business' ? Icons.storefront_outlined : Icons.home_outlined;

/// Çalışma alanlarını listeleyen ve geçiş yaptıran alt sayfa.
Future<void> showWorkspaceSheet(BuildContext context) {
  final session = context.read<SessionController>();

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.cream,
    builder: (sheetContext) => _WorkspaceSheet(
      session: session,
      rootContext: context,
    ),
  );
}

/// Yeni çalışma alanı oluşturma penceresi.
Future<void> showCreateWorkspaceDialog(
  BuildContext context,
  SessionController session,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _CreateWorkspaceDialog(session: session),
  );
}

class _WorkspaceSheet extends StatelessWidget {
  const _WorkspaceSheet({required this.session, required this.rootContext});

  final SessionController session;
  final BuildContext rootContext;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: ListenableBuilder(
          listenable: session,
          builder: (context, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Çalışma alanları',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                for (final w in session.workspaces)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: Icon(
                          _typeIcon(w.type),
                          color: AppColors.primaryGreen,
                        ),
                        title: Text(
                          w.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(SessionController.typeLabel(w.type)),
                        trailing: w.id == session.activeWorkspace?.id
                            ? const Icon(
                                Icons.check_circle,
                                color: AppColors.primaryGreen,
                              )
                            : null,
                        onTap: () {
                          session.selectWorkspace(w);
                          Navigator.of(context).pop();
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    showCreateWorkspaceDialog(rootContext, session);
                  },
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Yeni çalışma alanı'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CreateWorkspaceDialog extends StatefulWidget {
  const _CreateWorkspaceDialog({required this.session});

  final SessionController session;

  @override
  State<_CreateWorkspaceDialog> createState() => _CreateWorkspaceDialogState();
}

class _CreateWorkspaceDialogState extends State<_CreateWorkspaceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();

  /// Güvenlik kurallarının beklediği değerler: 'home' veya 'business'.
  String _type = 'home';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await widget.session.createWorkspace(
        name: _name.text.trim(),
        type: _type,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _typeChip(String type, String label) {
    final selected = _type == type;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: _loading ? null : (_) => setState(() => _type = type),
      labelStyle: TextStyle(
        fontSize: 13,
        color: selected ? AppColors.white : AppColors.textPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cream,
      title: const Text('Yeni çalışma alanı'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  Validators.required(v, 'Çalışma alanı adını girin.'),
              decoration: const InputDecoration(labelText: 'Ad'),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                _typeChip('home', 'Ev'),
                _typeChip('business', 'İşletme'),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              ErrorBanner(message: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: _loading ? null : _create,
          child: _loading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                )
              : const Text('Oluştur'),
        ),
      ],
    );
  }
}