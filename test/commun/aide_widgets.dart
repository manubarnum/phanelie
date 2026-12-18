import 'package:flutter/material.dart';
import 'package:phanelie/theme/theme.dart';

/// Les deux thèmes, pour rendre chaque composant de jour et de nuit.
final themes = {'jour': themeJour, 'nuit': themeNuit};

/// Place [enfant] dans une appli au thème donné, avec une taille de texte
/// [echelle] et, si [reduireAnimations], les animations réduites.
Widget enveloppe(
  Widget enfant, {
  ThemeData? theme,
  double echelle = 1,
  bool reduireAnimations = false,
  Size taille = const Size(400, 800),
}) {
  return MaterialApp(
    theme: theme ?? themeJour,
    home: MediaQuery(
      data: MediaQueryData(
        size: taille,
        textScaler: TextScaler.linear(echelle),
        disableAnimations: reduireAnimations,
      ),
      child: Scaffold(body: SingleChildScrollView(child: enfant)),
    ),
  );
}
