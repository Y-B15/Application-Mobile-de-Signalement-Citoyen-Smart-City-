import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/data/auth_repository.dart';
import '../../../core/services/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/fx/fx_backdrop.dart';
import '../../../shared/widgets/city_button.dart';
import '../widgets/auth_brand.dart';
import '../widgets/auth_divider.dart';
import '../widgets/auth_google_button.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_widgets.dart';
import '../../../shared/widgets/human_check.dart';

/// Écran « Connexion » (Figma : « 1 · Connexion », clair et sombre).
///
/// Validation locale, état de chargement et erreurs d'authentification
/// (`AuthException`) ; l'authentification passe par `Services.auth`.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  int _failures = 0;
  bool _obscure = true;
  bool _loading = false;
  bool _googleLoading = false;
  String? _emailError;
  String? _passwordError;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _validate() {
    final e = Validators.email(_email.text);
    final p = _password.text.isEmpty ? 'Saisissez votre mot de passe.' : null;
    setState(() {
      _emailError = e;
      _passwordError = p;
    });
    return e == null && p == null;
  }

  Future<void> _run(Future<AuthUser> Function() action, {required bool google}) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      google ? _googleLoading = true : _loading = true;
    });
    try {
      final user = await action();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        user.emailVerified ? '/home' : '/verify-email',
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        if (e.code == AuthErrorCode.invalidCredentials) _failures++;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = const AuthException(AuthErrorCode.unknown).message);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _googleLoading = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    if (_failures >= 3) {
      if (!await HumanCheck.verify(context)) return;
      if (!mounted) return;
    }
    _run(() => Services.auth.signInWithEmail(_email.text, _password.text), google: false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final busy = _loading || _googleLoading;

    return Scaffold(
      backgroundColor: c.background,
      body: FxBackdrop(
        preset: FxPreset.login,
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AuthBrand(),
                const SizedBox(height: 96),
                AuthCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Connexion', style: AppText.title(c.text)),
                      const SizedBox(height: 16),
                      AuthErrorBanner(message: _error),
                      AuthTextField(
                        label: 'Adresse e-mail',
                        hintText: 'nom@exemple.com',
                        icon: Symbols.mail_rounded,
                        controller: _email,
                        enabled: !busy,
                        errorText: _emailError,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        onChanged: (_) {
                          if (_emailError != null) setState(() => _emailError = null);
                        },
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        label: 'Mot de passe',
                        hintText: '••••••••',
                        icon: _obscure ? Symbols.visibility_rounded : Symbols.visibility_off_rounded,
                        onIconTap: () => setState(() => _obscure = !_obscure),
                        obscureText: _obscure,
                        controller: _password,
                        enabled: !busy,
                        errorText: _passwordError,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onSubmitted: (_) => _submit(),
                        onChanged: (_) {
                          if (_passwordError != null) setState(() => _passwordError = null);
                        },
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: busy ? null : () => Navigator.pushNamed(context, '/forgot-password'),
                          child: Text('Mot de passe oublié ?', style: AppText.bodyStrong(c.primary)),
                        ),
                      ),
                      const SizedBox(height: 24),
                      CityButton(
                        label: 'Se connecter',
                        isLoading: _loading,
                        onPressed: busy ? null : _submit,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const AuthDivider(),
                const SizedBox(height: 24),
                AuthGoogleButton(
                  onPressed: busy
                      ? () {}
                      : () => _run(() => Services.auth.signInWithGoogle(), google: true),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Pas encore de compte ? ', style: AppText.body(c.caption)),
                    GestureDetector(
                      onTap: busy ? null : () => Navigator.pushNamed(context, '/register'),
                      child: Text('Créer un compte', style: AppText.bodyStrong(c.primary)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
