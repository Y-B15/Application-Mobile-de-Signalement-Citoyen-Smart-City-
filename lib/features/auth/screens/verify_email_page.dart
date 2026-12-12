import 'package:cityalert/core/i18n/text.dart';
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/data/auth_repository.dart';
import '../../../core/services/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../shared/fx/fx_backdrop.dart';
import '../../../shared/fx/reveal.dart';
import '../../../shared/widgets/city_button.dart';
import '../../../shared/widgets/city_toast.dart';
import '../widgets/auth_widgets.dart';

/// Écran « Vérifiez votre e-mail » : après l'inscription, on attend que
/// l'utilisateur clique sur le lien reçu. L'écran se vérifie tout seul toutes
/// les 4 s (`reloadUser`) et passe à l'étape suivante.
class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  static const int _cooldown = 30;

  Timer? _poll;
  Timer? _tick;
  int _remaining = _cooldown;
  bool _checking = false;
  bool _resending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTick();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _check(silent: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  void _startTick() {
    _remaining = _cooldown;
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_remaining <= 1) {
        t.cancel();
        setState(() => _remaining = 0);
      } else {
        setState(() => _remaining--);
      }
    });
  }

  Future<void> _check({bool silent = false}) async {
    if (_checking) return;
    if (!silent) setState(() => _checking = true);
    try {
      final user = await Services.auth.reloadUser();
      if (!mounted) return;
      if (user.emailVerified) {
        _poll?.cancel();
        Navigator.pushNamedAndRemoveUntil(context, '/permissions', (route) => false);
      } else if (!silent) {
        setState(() => _error = 'Votre e-mail n’est pas encore vérifié. Ouvrez le lien reçu puis réessayez.');
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      if (!silent) setState(() => _error = e.message);
    } finally {
      if (mounted && !silent) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _error = null;
    });
    try {
      await Services.auth.sendEmailVerification();
      if (!mounted) return;
      _startTick();
      CityToast.show(context, 'Lien renvoyé ✓', icon: Symbols.check_circle_rounded);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Future<void> _signOut() async {
    await Services.auth.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final email = Services.auth.currentUser?.email ?? 'votre adresse';

    return Scaffold(
      backgroundColor: c.background,
      body: FxBackdrop(
        preset: FxPreset.resetSent,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: PopIn(
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(color: c.tint(c.primary), shape: BoxShape.circle),
                      child: Icon(Symbols.mark_email_unread_rounded, size: 52, color: c.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Vérifiez votre e-mail',
                    textAlign: TextAlign.center, style: AppText.title(c.text)),
                const SizedBox(height: 8),
                Text(
                  'Nous avons envoyé un lien de confirmation à\n$email.\nOuvrez-le pour activer votre compte.',
                  textAlign: TextAlign.center,
                  style: AppText.body(c.caption),
                ),
                const SizedBox(height: 24),
                AuthErrorBanner(message: _error),
                CityButton(
                  label: 'J’ai vérifié mon e-mail',
                  isLoading: _checking,
                  onPressed: _checking ? null : () => _check(),
                ),
                const SizedBox(height: 12),
                CityButton(
                  label: _remaining > 0 ? 'Renvoyer le lien ($_remaining s)' : 'Renvoyer le lien',
                  style: CityButtonStyle.secondary,
                  isLoading: _resending,
                  onPressed: (_remaining > 0 || _resending) ? null : _resend,
                ),
                const SizedBox(height: 20),
                Center(
                  child: GestureDetector(
                    onTap: _signOut,
                    child: Text('Utiliser une autre adresse', style: AppText.bodyStrong(c.primary)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
