import 'package:flutter/material.dart';

import 'couleurs.dart';

// Familles déclarées dans pubspec.yaml.
const policeTitres = 'Fraunces';
const policeTextes = 'Atkinson Hyperlegible Next';
const policeValeurs = 'Atkinson Hyperlegible Mono';
const policeAnnotations = 'Caveat';
const policeSymboles = 'Phanelie Symboles';

/// Police de secours de tous les textes : « → », « ↔ », « ″ », l'espace fine
/// et le signe qui empêche une coupure (U+2060) manquent dans les autres.
const policesDeSecours = [policeSymboles];

/// Styles de texte de la charte graphique. Les tailles sont en sp : elles
/// suivent la taille de texte choisie dans les réglages du téléphone.
@immutable
class StylesPhanelie extends ThemeExtension<StylesPhanelie> {
  const StylesPhanelie({
    required this.titreEcran,
    required this.sousTitre,
    required this.corps,
    required this.legende,
    required this.valeurReglage,
    required this.valeurReglageGrande,
    required this.annotation,
  });

  factory StylesPhanelie.pour(CouleursPhanelie couleurs) {
    return StylesPhanelie(
      titreEcran: _titre(24, couleurs.textePrincipal),
      sousTitre: _titre(18, couleurs.textePrincipal),
      corps: TextStyle(
        fontFamily: policeTextes,
        fontFamilyFallback: policesDeSecours,
        fontVariations: _graisseNormale,
        fontSize: 16,
        height: 1.4,
        color: couleurs.textePrincipal,
      ),
      legende: TextStyle(
        fontFamily: policeTextes,
        fontFamilyFallback: policesDeSecours,
        fontVariations: _graisseNormale,
        fontSize: 13,
        height: 1.4,
        color: couleurs.texteSecondaire,
      ),
      valeurReglage: TextStyle(
        fontFamily: policeValeurs,
        fontFamilyFallback: policesDeSecours,
        fontVariations: _graisseNormale,
        fontSize: 28,
        color: couleurs.textePrincipal,
      ),
      valeurReglageGrande: TextStyle(
        fontFamily: policeValeurs,
        fontFamilyFallback: policesDeSecours,
        fontVariations: _graisseNormale,
        fontSize: 32,
        color: couleurs.textePrincipal,
      ),
      annotation: TextStyle(
        fontFamily: policeAnnotations,
        fontFamilyFallback: policesDeSecours,
        fontVariations: _graisseNormale,
        fontSize: 24,
        color: couleurs.accent,
      ),
    );
  }

  // Polices variables : fixer les axes, car les valeurs par défaut des fichiers
  // ne conviennent pas (Mono en graisse 200, Fraunces en 900 avec ses lettres
  // fantaisie, axe WONK).
  static const _graisseNormale = [FontVariation.weight(400)];

  static TextStyle _titre(double taille, Color couleur) => TextStyle(
    fontFamily: policeTitres,
    fontFamilyFallback: policesDeSecours,
    fontSize: taille,
    height: 1.25,
    fontWeight: FontWeight.w600,
    fontVariations: [
      const FontVariation.weight(600),
      FontVariation.opticalSize(taille),
      const FontVariation('WONK', 0),
    ],
    color: couleur,
  );

  final TextStyle titreEcran;
  final TextStyle sousTitre;
  final TextStyle corps;
  final TextStyle legende;

  /// Chasse fixe : les chiffres ne « sautent » pas quand la valeur change.
  final TextStyle valeurReglage;

  /// Valeur mise en avant.
  final TextStyle valeurReglageGrande;

  /// Note manuscrite courte, toujours redondante avec une autre information.
  final TextStyle annotation;

  @override
  StylesPhanelie copyWith({
    TextStyle? titreEcran,
    TextStyle? sousTitre,
    TextStyle? corps,
    TextStyle? legende,
    TextStyle? valeurReglage,
    TextStyle? valeurReglageGrande,
    TextStyle? annotation,
  }) {
    return StylesPhanelie(
      titreEcran: titreEcran ?? this.titreEcran,
      sousTitre: sousTitre ?? this.sousTitre,
      corps: corps ?? this.corps,
      legende: legende ?? this.legende,
      valeurReglage: valeurReglage ?? this.valeurReglage,
      valeurReglageGrande: valeurReglageGrande ?? this.valeurReglageGrande,
      annotation: annotation ?? this.annotation,
    );
  }

  @override
  StylesPhanelie lerp(StylesPhanelie? other, double t) {
    if (other == null) return this;
    TextStyle entre(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return StylesPhanelie(
      titreEcran: entre(titreEcran, other.titreEcran),
      sousTitre: entre(sousTitre, other.sousTitre),
      corps: entre(corps, other.corps),
      legende: entre(legende, other.legende),
      valeurReglage: entre(valeurReglage, other.valeurReglage),
      valeurReglageGrande: entre(
        valeurReglageGrande,
        other.valeurReglageGrande,
      ),
      annotation: entre(annotation, other.annotation),
    );
  }
}
