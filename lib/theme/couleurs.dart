import 'package:flutter/material.dart';

import '../calcul/exposition.dart' show EtatExposition;

/// Palette de la charte graphique, dans ses versions jour (« carnet ») et
/// nuit (« chambre noire »).
///
/// Un état n'est jamais signalé par la couleur seule : toujours l'accompagner
/// d'une icône et d'un libellé.
@immutable
class CouleursPhanelie extends ThemeExtension<CouleursPhanelie> {
  const CouleursPhanelie({
    required this.fond,
    required this.surface,
    required this.textePrincipal,
    required this.texteSecondaire,
    required this.trait,
    required this.accent,
    required this.accentTexte,
    required this.boutonFond,
    required this.boutonTexte,
    required this.etatCorrecte,
    required this.etatSousExposee,
    required this.etatSurexposee,
    required this.etatLimite,
    required this.heureDoree,
    required this.heureBleue,
  });

  static const jour = CouleursPhanelie(
    fond: Color(0xFFF6F1E6),
    surface: Color(0xFFFFFCF5),
    textePrincipal: Color(0xFF1F3A5F),
    texteSecondaire: Color(0xFF56657A),
    trait: Color(0xFF7D8A99),
    accent: Color(0xFFA87A24),
    accentTexte: Color(0xFF8A6118),
    boutonFond: Color(0xFF1F3A5F),
    boutonTexte: Color(0xFFF6F1E6),
    etatCorrecte: Color(0xFF2E7046),
    etatSousExposee: Color(0xFF2F5FA8),
    etatSurexposee: Color(0xFFB4501A),
    etatLimite: Color(0xFFB3261E),
    heureDoree: Color(0xFFD9A23A),
    heureBleue: Color(0xFF3E6FB0),
  );

  static const nuit = CouleursPhanelie(
    fond: Color(0xFF100D0C),
    surface: Color(0xFF1C1715),
    textePrincipal: Color(0xFFEDE6DA),
    texteSecondaire: Color(0xFFA89E92),
    trait: Color(0xFF7A706A),
    accent: Color(0xFFD9483B),
    accentTexte: Color(0xFFE8685C),
    boutonFond: Color(0xFFD9483B),
    boutonTexte: Color(0xFF100D0C),
    etatCorrecte: Color(0xFF6DBA88),
    etatSousExposee: Color(0xFF8FA8E0),
    etatSurexposee: Color(0xFFE8925A),
    etatLimite: Color(0xFFFF8A7A),
    heureDoree: Color(0xFFD9A23A),
    heureBleue: Color(0xFF3E6FB0),
  );

  final Color fond;

  /// Fond des cartes.
  final Color surface;
  final Color textePrincipal;
  final Color texteSecondaire;

  /// Traits, graduations et bordures.
  final Color trait;

  /// Graphismes et annotations d'au moins 24 sp ; pour un texte plus petit,
  /// utiliser [accentTexte].
  final Color accent;
  final Color accentTexte;
  final Color boutonFond;
  final Color boutonTexte;
  final Color etatCorrecte;
  final Color etatSousExposee;
  final Color etatSurexposee;

  /// Limite atteinte : icône cadenas obligatoire (proche de l'accent la nuit).
  final Color etatLimite;

  /// Trop peu contrastée sur le papier : la cerner d'un trait en thème jour.
  final Color heureDoree;
  final Color heureBleue;

  /// Couleur d'un état d'exposition, toujours accompagnée d'une icône et d'un
  /// libellé.
  Color couleurEtat(EtatExposition etat) => switch (etat) {
    EtatExposition.correcte => etatCorrecte,
    EtatExposition.sousExposee => etatSousExposee,
    EtatExposition.surexposee => etatSurexposee,
  };

  @override
  CouleursPhanelie copyWith({
    Color? fond,
    Color? surface,
    Color? textePrincipal,
    Color? texteSecondaire,
    Color? trait,
    Color? accent,
    Color? accentTexte,
    Color? boutonFond,
    Color? boutonTexte,
    Color? etatCorrecte,
    Color? etatSousExposee,
    Color? etatSurexposee,
    Color? etatLimite,
    Color? heureDoree,
    Color? heureBleue,
  }) {
    return CouleursPhanelie(
      fond: fond ?? this.fond,
      surface: surface ?? this.surface,
      textePrincipal: textePrincipal ?? this.textePrincipal,
      texteSecondaire: texteSecondaire ?? this.texteSecondaire,
      trait: trait ?? this.trait,
      accent: accent ?? this.accent,
      accentTexte: accentTexte ?? this.accentTexte,
      boutonFond: boutonFond ?? this.boutonFond,
      boutonTexte: boutonTexte ?? this.boutonTexte,
      etatCorrecte: etatCorrecte ?? this.etatCorrecte,
      etatSousExposee: etatSousExposee ?? this.etatSousExposee,
      etatSurexposee: etatSurexposee ?? this.etatSurexposee,
      etatLimite: etatLimite ?? this.etatLimite,
      heureDoree: heureDoree ?? this.heureDoree,
      heureBleue: heureBleue ?? this.heureBleue,
    );
  }

  @override
  CouleursPhanelie lerp(CouleursPhanelie? other, double t) {
    if (other == null) return this;
    Color entre(Color a, Color b) => Color.lerp(a, b, t)!;
    return CouleursPhanelie(
      fond: entre(fond, other.fond),
      surface: entre(surface, other.surface),
      textePrincipal: entre(textePrincipal, other.textePrincipal),
      texteSecondaire: entre(texteSecondaire, other.texteSecondaire),
      trait: entre(trait, other.trait),
      accent: entre(accent, other.accent),
      accentTexte: entre(accentTexte, other.accentTexte),
      boutonFond: entre(boutonFond, other.boutonFond),
      boutonTexte: entre(boutonTexte, other.boutonTexte),
      etatCorrecte: entre(etatCorrecte, other.etatCorrecte),
      etatSousExposee: entre(etatSousExposee, other.etatSousExposee),
      etatSurexposee: entre(etatSurexposee, other.etatSurexposee),
      etatLimite: entre(etatLimite, other.etatLimite),
      heureDoree: entre(heureDoree, other.heureDoree),
      heureBleue: entre(heureBleue, other.heureBleue),
    );
  }
}
