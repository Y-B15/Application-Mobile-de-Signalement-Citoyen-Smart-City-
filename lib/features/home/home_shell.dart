import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/state/notifications_watcher.dart';
import '../../shared/widgets/city_bottom_nav.dart';
import '../../shared/widgets/city_toast.dart';
import '../map/map_page.dart';
import '../my_area/my_area_page.dart';

/// Onglet affiché par la coque (0 = Carte, 1 = Mon espace).
///
/// Les autres écrans le modifient pour revenir à un onglet précis, par exemple
/// « Voir sur la carte » dans l'écran de confirmation.
final ValueNotifier<int> homeTabNotifier = ValueNotifier<int>(0);

/// Coque de l'application une fois connecté : la barre de navigation du bas
/// (Carte / Mon espace) et les pages principales.
///
/// `IndexedStack` garde les deux pages en vie : revenir sur la carte ne
/// recharge pas Google Maps et conserve la position et la fiche ouverte.
///
/// Fichier : lib/features/home/home_shell.dart
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const MethodChannel _appChannel = MethodChannel('cityalert/app');

  int _index = homeTabNotifier.value;
  StreamSubscription<String>? _notifSub;

  @override
  void initState() {
    super.initState();
    homeTabNotifier.addListener(_onTabChanged);
    _notifSub = NotificationsWatcher.incoming.listen((text) {
      if (!mounted) return;
      CityToast.show(
        context,
        text,
        icon: Symbols.notifications_active_rounded,
        duration: const Duration(seconds: 4),
      );
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    homeTabNotifier.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    if (mounted) setState(() => _index = homeTabNotifier.value);
  }

  /// Bouton retour d'Android : depuis « Mon espace » on revient à la carte ;
  /// depuis la carte, l'application passe en arrière-plan SANS être fermée,
  /// et on la retrouve exactement comme on l'a laissée.
  Future<void> _onBack() async {
    if (_index != 0) {
      homeTabNotifier.value = 0;
      return;
    }
    try {
      await _appChannel.invokeMethod<void>('moveToBack');
    } on MissingPluginException {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: const [
            MapPage(),
            MyAreaPage(),
          ],
        ),
        bottomNavigationBar: CityBottomNav(
          currentIndex: _index,
          onTap: (i) => homeTabNotifier.value = i,
        ),
      ),
    );
  }
}
