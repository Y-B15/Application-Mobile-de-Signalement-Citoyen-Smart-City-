import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/data/auth_repository.dart';
import '../../../core/services/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/fx/fx_backdrop.dart';
import '../../../shared/widgets/city_app_bar.dart';
import '../../../shared/widgets/city_button.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_widgets.dart';
import '../../../shared/widgets/human_check.dart';

/// Écran « Créer un compte » : nom, e-mail, mot de passe (jauge de force),
/// confirmation et acceptation des conditions.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _obscure = true;
  bool _accepted = false;
  bool _loading = false;
  String? _nameError, _emailError, _passwordError, _confirmError, _termsError, _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool _validate() {
    final n = Validators.name(_name.text);
    final e = Validators.email(_email.text);
    final p = Validators.password(_password.text);
    final cf = _confirm.text != _password.text ? 'Les mots de passe ne correspondent pas.' : null;
    final t = _accepted ? null : 'Vous devez accepter les conditions pour continuer.';
    setState(() {
      _nameError = n;
      _emailError = e;
      _passwordError = p;
      _confirmError = cf;
      _termsError = t;
    });
    return n == null && e == null && p == null && cf == null && t == null;
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    if (!await HumanCheck.verify(context)) return;
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Services.auth.signUpWithEmail(
        name: _name.text,
        email: _email.text,
        password: _password.text,
      );
      await Services.auth.sendEmailVerification();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/verify-email', (route) => false);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = const AuthException(AuthErrorCode.unknown).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const w = double.infinity;

    return Scaffold(
      backgroundColor: c.background,
      body: FxBackdrop(
        preset: FxPreset.register,
        child: SafeArea(
          child: Column(
            children: [
              const CityAppBar(title: 'Créer un compte'),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AuthCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AuthErrorBanner(message: _error),
                            AuthTextField(
                              width: w,
                              label: 'Nom complet',
                              hintText: 'Yassine Benali',
                              icon: Symbols.person_rounded,
                              controller: _name,
                              enabled: !_loading,
                              errorText: _nameError,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              onChanged: (_) => setState(() => _nameError = null),
                            ),
                            const SizedBox(height: 16),
                            AuthTextField(
                              width: w,
                              label: 'Adresse e-mail',
                              hintText: 'nom@exemple.com',
                              icon: Symbols.mail_rounded,
                              controller: _email,
                              enabled: !_loading,
                              errorText: _emailError,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              onChanged: (_) => setState(() => _emailError = null),
                            ),
                            const SizedBox(height: 16),
                            AuthTextField(
                              width: w,
                              label: 'Mot de passe',
                              hintText: '8 caractères minimum',
                              icon: _obscure ? Symbols.visibility_rounded : Symbols.visibility_off_rounded,
                              onIconTap: () => setState(() => _obscure = !_obscure),
                              obscureText: _obscure,
                              controller: _password,
                              enabled: !_loading,
                              errorText: _passwordError,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) => setState(() => _passwordError = null),
                            ),
                            PasswordStrength(password: _password.text),
                            const SizedBox(height: 16),
                            AuthTextField(
                              width: w,
                              label: 'Confirmer le mot de passe',
                              hintText: '••••••••',
                              icon: Symbols.lock_rounded,
                              obscureText: _obscure,
                              controller: _confirm,
                              enabled: !_loading,
                              errorText: _confirmError,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _submit(),
                              onChanged: (_) => setState(() => _confirmError = null),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Checkbox(
                                    value: _accepted,
                                    activeColor: c.primary,
                                    checkColor: c.onPrimary,
                                    onChanged: _loading
                                        ? null
                                        : (v) => setState(() {
                                              _accepted = v ?? false;
                                              _termsError = null;
                                            }),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Wrap(
                                    children: [
                                      Text('J’accepte les ', style: AppText.body(c.text)),
                                      GestureDetector(
                                        onTap: () => Navigator.pushNamed(context, '/terms'),
                                        child: Text('conditions d’utilisation',
                                            style: AppText.bodyStrong(c.primary)),
                                      ),
                                      Text(' et la ', style: AppText.body(c.text)),
                                      GestureDetector(
                                        onTap: () => Navigator.pushNamed(context, '/privacy'),
                                        child: Text('politique de confidentialité',
                                            style: AppText.bodyStrong(c.primary)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (_termsError != null) ...[
                              const SizedBox(height: 6),
                              Text(_termsError!, style: AppText.captionStrong(c.urgent)),
                            ],
                            const SizedBox(height: 24),
                            CityButton(
                              label: 'S’inscrire',
                              isLoading: _loading,
                              onPressed: _loading ? null : _submit,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Déjà un compte ? ', style: AppText.body(c.caption)),
                          GestureDetector(
                            onTap: _loading ? null : () => Navigator.pop(context),
                            child: Text('Se connecter', style: AppText.bodyStrong(c.primary)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
