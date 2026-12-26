import 'package:flutter/material.dart';

import 'couleurs.dart';
import 'styles.dart';

const double rayonCarte = 12;
const double epaisseurTrait = 1;

/// Côté minimal d'une zone tactile, en dp.
const double zoneTactileMin = 48;

/// Échelle des espacements, en dp.
const double espace4 = 4;
const double espace8 = 8;
const double espace12 = 12;
const double espace16 = 16;
const double espace24 = 24;
const double espace32 = 32;

/// Déplacement de l'aiguille de la jauge d'IL.
const Duration dureeAnimationJauge = Duration(milliseconds: 200);

/// Accès court aux extensions du thème Phanélie.
extension ThemePhanelie on BuildContext {
  CouleursPhanelie get couleurs =>
      Theme.of(this).extension<CouleursPhanelie>()!;

  StylesPhanelie get styles => Theme.of(this).extension<StylesPhanelie>()!;

  /// [duree], ou zéro si « réduire les animations » est actif sur le
  /// téléphone.
  Duration dureeAnimation(Duration duree) =>
      MediaQuery.maybeDisableAnimationsOf(this) ?? false
      ? Duration.zero
      : duree;
}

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
  // Une ligne : les bouts ronds de Material. Plusieurs lignes : des coins
  // ronds, dont le texte ne sort pas.
  const formeBouton = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(24)),
  );

  return ThemeData(
    brightness: luminosite,
    // Comme sous Android : dans un navigateur d'ordinateur, Flutter resserre
    // les composants, et les puces se touchent.
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    // Toutes les couleurs sont fixées : Material n'en déduit aucune qui
    // sortirait de la palette.
    colorScheme: ColorScheme(
      brightness: luminosite,
      // Material emploie `primary` bien au-delà des boutons (icônes, champs,
      // interrupteurs, sabliers…) : l'accent mauve, lisible dans les deux
      // thèmes. L'olive reste aux boutons pleins (filledButtonTheme).
      primary: c.accentTexte,
      onPrimary: c.fond,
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
    fontFamilyFallback: policesDeSecours,
    textTheme: TextTheme(
      headlineSmall: s.titreEcran,
      titleLarge: s.titreEcran,
      titleMedium: s.sousTitre,
      bodyLarge: s.corps,
      bodyMedium: s.corps,
      bodySmall: s.legende,
      // Boutons, puces : graisse fixée sur l'axe de la police variable,
      // sinon elle s'afficherait dans sa graisse par défaut.
      labelLarge: const TextStyle(
        fontFamily: policeTextes,
        fontFamilyFallback: policesDeSecours,
        fontWeight: FontWeight.w600,
        fontVariations: [FontVariation.weight(600)],
      ),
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
      style: FilledButton.styleFrom(
        backgroundColor: c.boutonFond,
        foregroundColor: c.boutonTexte,
        minimumSize: tailleBouton,
        shape: formeBouton,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.accentTexte,
      linearTrackColor: c.trait.withValues(alpha: 0.3),
    ),
    sliderTheme: SliderThemeData(
      // Réglage en glissant (ou par − et +) : un doigt posé pour faire
      // défiler la page ne doit pas changer la valeur.
      allowedInteraction: SliderInteraction.slideOnly,
      inactiveTrackColor: c.trait,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.accentTexte,
        minimumSize: tailleBouton,
        shape: formeBouton,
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
