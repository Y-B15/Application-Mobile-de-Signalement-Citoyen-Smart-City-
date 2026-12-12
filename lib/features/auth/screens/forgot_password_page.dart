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

/// Écran « Mot de passe oublié » : e-mail, envoi du lien de réinitialisation.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final TextEditingController _email = TextEditingController();
  bool _loading = false;
  String? _emailError;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final e = Validators.email(_email.text);
    setState(() => _emailError = e);
    if (!await HumanCheck.verify(context)) return;
    if (!mounted) return;
    if (e != null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Services.auth.sendPasswordReset(_email.text.trim());
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/auth/reset-sent');
    } on AuthException catch (ex) {
      if (!mounted) return;
      setState(() => _error = ex.message);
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
    return Scaffold(
      backgroundColor: c.background,
      body: FxBackdrop(
        preset: FxPreset.forgot,
        child: SafeArea(
          child: Column(
            children: [
              const CityAppBar(title: 'Mot de passe oublié'),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saisissez l’adresse e-mail de votre compte : nous vous enverrons un lien pour choisir un nouveau mot de passe.',
                        style: AppText.body(c.caption),
                      ),
                      const SizedBox(height: 20),
                      AuthCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AuthErrorBanner(message: _error),
                            AuthTextField(
                              width: double.infinity,
                              label: 'Adresse e-mail',
                              hintText: 'nom@exemple.com',
                              icon: Symbols.mail_rounded,
                              controller: _email,
                              enabled: !_loading,
                              errorText: _emailError,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _submit(),
                              onChanged: (_) => setState(() => _emailError = null),
                            ),
                            const SizedBox(height: 24),
                            CityButton(
                              label: 'Envoyer le lien',
                              isLoading: _loading,
                              onPressed: _loading ? null : _submit,
                            ),
                          ],
                        ),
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
