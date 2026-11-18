import 'package:flutter/material.dart';

/// Transition entre écrans : fondu + léger glissement vers le haut,
/// 300 ms, « ease out » (équivalent de Smart Animate dans Figma).
class CityPageTransitionsBuilder extends PageTransitionsBuilder {
  const CityPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return child;
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, .03), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}

const PageTransitionsTheme cityPageTransitions = PageTransitionsTheme(
  builders: <TargetPlatform, PageTransitionsBuilder>{
    TargetPlatform.android: CityPageTransitionsBuilder(),
    TargetPlatform.iOS: CityPageTransitionsBuilder(),
    TargetPlatform.macOS: CityPageTransitionsBuilder(),
    TargetPlatform.windows: CityPageTransitionsBuilder(),
    TargetPlatform.linux: CityPageTransitionsBuilder(),
  },
);
