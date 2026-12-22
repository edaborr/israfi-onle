import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../services/auth_service.dart';
import 'auth_header.dart';
import 'registration_state.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.onShowLogin});

  final VoidCallback onShowLogin;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordAgain = TextEditingController();
  final _workspaceName = TextEditingController();
  final _auth = AuthService();

  /// Güvenlik kurallarının beklediği değerler: 'home' veya 'business'.
  String? _type;
  bool _typeMissing = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _passwordAgain.dispose();
    _workspaceName.dispose();
    super.dispose();
  }

  /// Hesap açıldı ama Firestore kayıtları yazılamadıysa yarım hesabı siler.
  Future<void> _removeIncompleteAccount() async {
    final current = FirebaseAuth.instance.currentUser;
    if (current == null) return;
    try {
      await current.delete();
    } catch (_) {
      await FirebaseAuth.instance.signOut();
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final formOk = _formKey.currentState!.validate();
    if (_type == null) setState(() => _typeMissing = true);
    if (!formOk || _type == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    registrationInProgress.value = true;

    try {
      await _auth.register(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        workspaceName: _workspaceName.text.trim(),
        workspaceType: _type!,
      );
    } catch (e) {
      await _removeIncompleteAccount();
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      // Kayıt bitti: AuthGate artık ana menüyü açabilir.
      registrationInProgress.value = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AuthHeader(
                      title: 'Kayıt ol',
                      subtitle: 'Hesabınızı ve çalışma alanınızı oluşturun.',
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          Validators.required(v, 'Ad soyadınızı girin.'),
                      decoration: const InputDecoration(
                        labelText: 'Ad soyad',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: Validators.email,
                      decoration: const InputDecoration(
                        labelText: 'E-posta',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 14),
                    PasswordField(
                      controller: _password,
                      textInputAction: TextInputAction.next,
                      validator: Validators.newPassword,
                    ),
                    const SizedBox(height: 14),
                    PasswordField(
                      controller: _passwordAgain,
                      label: 'Şifre tekrarı',
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          v != _password.text ? 'Şifreler eşleşmiyor.' : null,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Uygulamayı nasıl kullanacaksınız?',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _TypeCard(
                            icon: Icons.home_outlined,
                            title: 'Evim için',
                            selected: _type == 'home',
                            onTap: () => setState(() {
                              _type = 'home';
                              _typeMissing = false;
                            }),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TypeCard(
                            icon: Icons.storefront_outlined,
                            title: 'İşletmem için',
                            selected: _type == 'business',
                            onTap: () => setState(() {
                              _type = 'business';
                              _typeMissing = false;
                            }),
                          ),
                        ),
                      ],
                    ),
                    if (_typeMissing)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Bir seçim yapın.',
                          style: TextStyle(
                            color: AppColors.alertRed,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _workspaceName,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: (v) => Validators.required(
                        v,
                        'Çalışma alanı adını girin.',
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Çalışma alanı adı',
                        hintText: 'Örn. Evim veya kafenizin adı',
                        prefixIcon: Icon(Icons.folder_outlined),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      ErrorBanner(message: _error!),
                    ],
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        disabledBackgroundColor: AppColors.primaryGreen,
                        disabledForegroundColor: AppColors.white,
                      ),
                      child: _loading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.white,
                              ),
                            )
                          : const Text('Kayıt ol'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _loading ? null : widget.onShowLogin,
                      child: const Text('Zaten hesabın var mı? Giriş yap'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.lightGreen : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primaryGreen),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}