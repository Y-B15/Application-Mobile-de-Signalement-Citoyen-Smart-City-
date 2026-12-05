import 'package:flutter/material.dart';

/// Clé du navigateur principal : permet d'ouvrir un écran depuis un widget
/// placé au-dessus du `Navigator` (ex. la bannière « Hors ligne »).
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
