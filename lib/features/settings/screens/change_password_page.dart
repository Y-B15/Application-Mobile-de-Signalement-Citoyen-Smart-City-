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
import '../../../shared/widgets/city_toast.dart';
import '../../../shared/widgets/sub_page.dart';
import '../../auth/widgets/auth_text_field.dart';
import '../../auth/widgets/auth_widgets.dart';

/// Écran « Changer le mot de passe » : ancien, nouveau (jauge de force) et confirmation.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _currentError, _nextError, _confirmError, _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cur = _current.text.isEmpty ? 'Saisissez votre mot de passe actuel.' : null;
    var nx = Validators.password(_next.text);
    if (nx == null && _next.text == _current.text) nx = 'Choisissez un mot de passe différent.';
    final cf = _confirm.text != _next.text ? 'Les mots de passe ne correspondent pas.' : null;
    setState(() {
      _currentError = cur;
      _nextError = nx;
      _confirmError = cf;
    });
    if (cur != null || nx != null || cf != null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Services.auth.changePassword(current: _current.text, next: _next.text);
      if (!mounted) return;
      CityToast.show(context, 'Mot de passe modifié ✓', icon: Symbols.check_circle_rounded);
      Navigator.pop(context);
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
    final icon = _obscure ? Symbols.visibility_rounded : Symbols.visibility_off_rounded;

    return SubPage(
      title: 'Changer le mot de passe',
      preset: FxPreset.settings,
      bottom: CityButton(
        label: 'Mettre à jour',
        isLoading: _loading,
        onPressed: _loading ? null : _submit,
      ),
      children: [
        Text(
          'Pour votre sécurité, saisissez d’abord votre mot de passe actuel.',
          style: AppText.body(c.caption),
        ),
        const SizedBox(height: 16),
        AuthCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthErrorBanner(message: _error),
              AuthTextField(
                width: w,
                label: 'Mot de passe actuel',
                hintText: '••••••••',
                icon: icon,
                onIconTap: () => setState(() => _obscure = !_obscure),
                obscureText: _obscure,
                controller: _current,
                enabled: !_loading,
                errorText: _currentError,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() => _currentError = null),
              ),
              const SizedBox(height: 16),
              AuthTextField(
                width: w,
                label: 'Nouveau mot de passe',
                hintText: '8 caractères minimum',
                icon: Symbols.lock_rounded,
                obscureText: _obscure,
                controller: _next,
                enabled: !_loading,
                errorText: _nextError,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() => _nextError = null),
              ),
              PasswordStrength(password: _next.text),
              const SizedBox(height: 16),
              AuthTextField(
                width: w,
                label: 'Confirmer le nouveau mot de passe',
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
            ],
          ),
        ),
      ],
    );
  }
}
