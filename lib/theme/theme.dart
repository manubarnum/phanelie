import 'package:flutter/material.dart';

import 'couleurs.dart';
import 'styles.dart';

const double rayonCarte = 12;
const double epaisseurTrait = 1;

/// Côté minimal d'une zone tactile, en dp.
const double zoneTactileMin = 48;

/// « Carnet de terrain ».
final ThemeData themeJour = _construire(
  CouleursPhanelie.jour,
  Brightness.light,
);

/// « Chambre noire ».
final ThemeData themeNuit = _construire(CouleursPhanelie.nuit, Brightness.dark);

ThemeData _construire(CouleursPhanelie c, Brightness luminosite) {
  final s = StylesPhanelie.pour(c);
  const tailleBouton = Size(zoneTactileMin, zoneTactileMin);

  return ThemeData(
    brightness: luminosite,
    // Toutes les couleurs sont fixées : Material n'en déduit aucune qui
    // sortirait de la palette.
    colorScheme: ColorScheme(
      brightness: luminosite,
      primary: c.boutonFond,
      onPrimary: c.boutonTexte,
      secondary: c.accentTexte,
      onSecondary: c.fond,
      error: c.etatLimite,
      onError: c.fond,
      surface: c.fond,
      onSurface: c.textePrincipal,
      onSurfaceVariant: c.texteSecondaire,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surface,
      surfaceContainerHighest: c.surface,
      outline: c.trait,
      outlineVariant: c.trait,
      surfaceTint: Colors.transparent,
    ),
    scaffoldBackgroundColor: c.fond,
    fontFamily: policeTextes,
    textTheme: TextTheme(
      headlineSmall: s.titreEcran,
      titleLarge: s.titreEcran,
      titleMedium: s.sousTitre,
      bodyLarge: s.corps,
      bodyMedium: s.corps,
      bodySmall: s.legende,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.fond,
      foregroundColor: c.textePrincipal,
      titleTextStyle: s.titreEcran,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(rayonCarte),
        side: BorderSide(color: c.trait, width: epaisseurTrait),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.trait, thickness: epaisseurTrait),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: tailleBouton),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.accentTexte,
        minimumSize: tailleBouton,
        side: BorderSide(color: c.trait, width: epaisseurTrait),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.accentTexte,
        minimumSize: tailleBouton,
      ),
    ),
    extensions: [c, s],
  );
}
