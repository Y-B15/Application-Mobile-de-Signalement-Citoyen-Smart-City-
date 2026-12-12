import 'package:cityalert/core/i18n/text.dart';
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/services/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';

/// Écran de démarrage : logo animé, puis redirection selon la session
/// (`Services.auth.currentUser`) : onboarding, vérification e-mail ou accueil.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _timer = Timer(const Duration(milliseconds: 2200), _go);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _go() {
    if (!mounted) return;
    final user = Services.auth.currentUser;
    final route = user == null
        ? '/onboarding'
        : (user.emailVerified ? '/home' : '/verify-email');
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final scale = CurvedAnimation(parent: _c, curve: Curves.elasticOut);
    final fade = CurvedAnimation(parent: _c, curve: const Interval(.4, 1, curve: Curves.easeOut));

    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.onboarding1,
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: Tween<double>(begin: .5, end: 1).animate(scale),
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [BoxShadow(color: c.primary.withAlpha(100), blurRadius: 28, offset: const Offset(0, 10))],
                    ),
                    child: Icon(Symbols.location_city_rounded, size: 52, color: c.onPrimary),
                  ),
                ),
                const SizedBox(height: 20),
                FadeTransition(
                  opacity: fade,
                  child: Column(
                    children: [
                      Text('CityAlert', style: AppText.display(c.text)),
                      const SizedBox(height: 6),
                      Text('Signalez. Suivez. Améliorez.', style: AppText.body(c.caption)),
                    ],
                  ),
                ),
                const SizedBox(height: 36),
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: c.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
