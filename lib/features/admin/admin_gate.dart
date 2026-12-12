import 'package:cityalert/core/i18n/text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/widgets/city_app_bar.dart';
import '../../shared/widgets/city_button.dart';

/// Contrôle d'accès à l'espace agent.
/// Fichier : lib/features/admin/admin_gate.dart
///
/// 1. Le rôle est lu dans Firestore (`users/{uid}.role` = `agent` ou `admin`).
///    Il ne peut être modifié que depuis la console Firebase : l'utilisateur ne
///    peut pas se l'attribuer (règles de sécurité).
/// 2. Un agent doit retaper son mot de passe (ré-authentification), valable
///    15 minutes.
/// Les règles Firestore protègent aussi les écritures côté serveur.
class AdminAccess {
  AdminAccess._();

  static const _ttl = Duration(minutes: 15);
  static final Map<String, bool> _roleCache = {};
  static String? _unlockedUid;
  static DateTime? _unlockedAt;

  static Future<bool> isAgent() async {
    final u = fb.FirebaseAuth.instance.currentUser;
    if (u == null) return false;
    if (_roleCache[u.uid] == true) return true;
    try {
      final d = await FirebaseFirestore.instance.collection('users').doc(u.uid).get();
      final role = d.data()?['role'];
      final ok = role == 'agent' || role == 'admin';
      if (ok) _roleCache[u.uid] = true;
      return ok;
    } catch (_) {
      return false;
    }
  }

  static bool get unlocked {
    final u = fb.FirebaseAuth.instance.currentUser;
    final at = _unlockedAt;
    return u != null &&
        _unlockedUid == u.uid &&
        at != null &&
        DateTime.now().difference(at) < _ttl;
  }

  /// Les comptes sans mot de passe (ex. Google) n'ont pas d'étape mot de passe.
  static bool needsPassword(fb.User u) => u.providerData.any((p) => p.providerId == 'password');

  /// Retourne null si OK, sinon le message d'erreur à afficher.
  static Future<String?> unlock(String password) async {
    final u = fb.FirebaseAuth.instance.currentUser;
    if (u == null || u.email == null) return 'Session expirée, reconnectez-vous.';
    try {
      await u.reauthenticateWithCredential(
        fb.EmailAuthProvider.credential(email: u.email!, password: password),
      );
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'network-request-failed') return 'Pas de connexion internet.';
      if (e.code == 'too-many-requests') return 'Trop de tentatives, réessayez plus tard.';
      return 'Mot de passe incorrect.';
    } catch (_) {
      return 'Vérification impossible, réessayez.';
    }
    _unlockedUid = u.uid;
    _unlockedAt = DateTime.now();
    return null;
  }
}

enum _GateState { loading, denied, locked, open }

class AdminGate extends StatefulWidget {
  const AdminGate({super.key, required this.child});

  final Widget child;

  @override
  State<AdminGate> createState() => _AdminGateState();
}

class _AdminGateState extends State<AdminGate> {
  _GateState _state = _GateState.loading;
  final TextEditingController _pw = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _hide = true;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    _pw.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final agent = await AdminAccess.isAgent();
    if (!mounted) return;
    final u = fb.FirebaseAuth.instance.currentUser;
    if (!agent || u == null) {
      setState(() => _state = _GateState.denied);
      return;
    }
    setState(() => _state =
        (AdminAccess.unlocked || !AdminAccess.needsPassword(u)) ? _GateState.open : _GateState.locked);
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AdminAccess.unlock(_pw.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
      if (err == null) _state = _GateState.open;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    switch (_state) {
      case _GateState.loading:
        return Scaffold(body: Center(child: CircularProgressIndicator(color: c.primary)));
      case _GateState.open:
        return widget.child;
      case _GateState.denied:
        return _panel(
          c,
          title: 'Accès réservé',
          icon: Symbols.lock_rounded,
          heading: 'Espace réservé aux agents',
          text: 'Votre compte n’a pas les droits nécessaires pour ouvrir le tableau de bord.',
          children: [
            const SizedBox(height: 20),
            CityButton(label: 'Retour', onPressed: () => Navigator.of(context).maybePop()),
          ],
        );
      case _GateState.locked:
        OutlineInputBorder border(Color color) => OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              borderSide: BorderSide(color: color),
            );
        return _panel(
          c,
          title: 'Espace agent',
          icon: Symbols.admin_panel_settings_rounded,
          heading: 'Confirmez votre identité',
          text: 'Saisissez votre mot de passe pour ouvrir l’espace agent.',
          children: [
            const SizedBox(height: 16),
            TextField(
              controller: _pw,
              obscureText: _hide,
              autofocus: true,
              style: AppText.body(c.text),
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Mot de passe',
                hintStyle: AppText.body(c.caption),
                filled: true,
                fillColor: c.surface,
                border: border(c.line),
                enabledBorder: border(c.line),
                focusedBorder: border(c.primary),
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Symbols.visibility_rounded : Symbols.visibility_off_rounded,
                      color: c.caption),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: AppText.caption(c.urgent)),
            ],
            const SizedBox(height: 16),
            CityButton(label: 'Déverrouiller', isLoading: _busy, onPressed: _busy ? null : _submit),
          ],
        );
    }
  }

  Widget _panel(
    CityAlertColors c, {
    required String title,
    required IconData icon,
    required String heading,
    required String text,
    required List<Widget> children,
  }) {
    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.notifications,
        child: SafeArea(
          child: Column(
            children: [
              CityAppBar(title: title),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(icon, size: 48, color: c.primary),
                        const SizedBox(height: 12),
                        Text(heading, textAlign: TextAlign.center, style: AppText.title(c.text)),
                        const SizedBox(height: 6),
                        Text(text, textAlign: TextAlign.center, style: AppText.body(c.caption)),
                        ...children,
                      ],
                    ),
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

/// N'affiche son contenu que pour un agent (sinon : rien).
class AgentOnly extends StatefulWidget {
  const AgentOnly({super.key, required this.child});

  final Widget child;

  @override
  State<AgentOnly> createState() => _AgentOnlyState();
}

class _AgentOnlyState extends State<AgentOnly> {
  late final Future<bool> _future = AdminAccess.isAgent();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _future,
      builder: (_, snap) => snap.data == true ? widget.child : const SizedBox.shrink(),
    );
  }
}
