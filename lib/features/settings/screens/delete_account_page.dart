import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/data/auth_repository.dart';
import '../../../core/services/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_decor.dart';
import '../../../core/theme/app_text.dart';
import '../../../shared/fx/fx_backdrop.dart';
import '../../../shared/widgets/sub_page.dart';
import '../../auth/widgets/auth_text_field.dart';
import '../../auth/widgets/auth_widgets.dart';
import '../../urgent/urgent_widgets.dart';

/// Écran « Supprimer mon compte » : explique ce qui sera effacé, demande le mot
/// de passe et une confirmation explicite.
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final TextEditingController _password = TextEditingController();
  bool _understood = false;
  bool _loading = false;
  String? _passwordError;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_password.text.isEmpty) {
      setState(() => _passwordError = 'Saisissez votre mot de passe pour confirmer.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Services.auth.deleteAccount(password: _password.text);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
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

    return SubPage(
      title: 'Supprimer mon compte',
      preset: FxPreset.urgentConfirm,
      bottom: UrgentButton(
        label: 'Supprimer définitivement',
        icon: Symbols.delete_forever_rounded,
        isLoading: _loading,
        onPressed: _understood ? _delete : null,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.tint(c.urgent),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: c.urgent),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Symbols.warning_rounded, color: c.urgent),
                  const SizedBox(width: 10),
                  Text('Cette action est irréversible', style: AppText.bodyStrong(c.urgent)),
                ],
              ),
              const SizedBox(height: 10),
              for (final line in const [
                'Votre profil, vos badges et vos points seront effacés.',
                'Vos signalements restent visibles de façon anonyme.',
                'Vos commentaires seront supprimés.',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('•  ', style: AppText.body(c.text)),
                      Expanded(child: Text(line, style: AppText.body(c.text))),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AuthCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthErrorBanner(message: _error),
              AuthTextField(
                width: double.infinity,
                label: 'Mot de passe',
                hintText: '••••••••',
                icon: Symbols.lock_rounded,
                obscureText: true,
                controller: _password,
                enabled: !_loading,
                errorText: _passwordError,
                onChanged: (_) => setState(() => _passwordError = null),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _understood,
                      activeColor: c.urgent,
                      checkColor: c.onPrimary,
                      onChanged: _loading ? null : (v) => setState(() => _understood = v ?? false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Je comprends que mon compte sera supprimé définitivement.',
                        style: AppText.body(c.text)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
