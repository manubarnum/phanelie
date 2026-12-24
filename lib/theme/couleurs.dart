import 'package:flutter/material.dart';

import '../calcul/exposition.dart' show EtatExposition;

/// Cerne qui contraste le plus avec [couleur], pour qu'un tracé reste lisible
/// sur une photo : blanc sous le mauve foncé du thème jour, noir sous le mauve
/// clair du thème nuit.
Color cerneContraste(Color couleur) {
  final l = couleur.computeLuminance();
  final surBlanc = 1.05 / (l + 0.05), surNoir = (l + 0.05) / 0.05;
  return surBlanc > surNoir ? Colors.white : Colors.black;
}

/// Palette de la charte graphique, dans ses versions jour (« carnet ») et
/// nuit (« chambre noire »), aux couleurs de Spiphoto depuis le 19/12/2026 :
/// olive pour les boutons principaux, mauve pour l'accent. Les couleurs
/// d'état et de domaine (heures dorée et bleue) ne changent pas.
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
    required this.graphisme,
    required this.etatCorrecte,
    required this.etatSousExposee,
    required this.etatSurexposee,
    required this.etatLimite,
    required this.heureDoree,
    required this.heureBleue,
  });

  static const jour = CouleursPhanelie(
    fond: Color(0xFFF7F3EC),
    surface: Color(0xFFFFFFFF),
    textePrincipal: Color(0xFF1C1E0F),
    texteSecondaire: Color(0xFF3E4028),
    trait: Color(0xFF7A7660),
    accent: Color(0xFF7A5579),
    accentTexte: Color(0xFF7A5579),
    boutonFond: Color(0xFF4B5A22),
    boutonTexte: Color(0xFFF2EFE8),
    graphisme: Color(0xFF4B5A22),
    etatCorrecte: Color(0xFF2E7046),
    etatSousExposee: Color(0xFF2F5FA8),
    etatSurexposee: Color(0xFFB4501A),
    etatLimite: Color(0xFFB3261E),
    heureDoree: Color(0xFFD9A23A),
    heureBleue: Color(0xFF3E6FB0),
  );

  static const nuit = CouleursPhanelie(
    fond: Color(0xFF0D0E09),
    surface: Color(0xFF161A0E),
    textePrincipal: Color(0xFFF2EFE8),
    texteSecondaire: Color(0xFF9E9A8E),
    trait: Color(0xFF7C7870),
    accent: Color(0xFFB08AB0),
    accentTexte: Color(0xFFB08AB0),
    boutonFond: Color(0xFF4B5A22),
    boutonTexte: Color(0xFFF2EFE8),
    graphisme: Color(0xFF6A7E30),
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

  /// Éléments graphiques olive (zone nette du schéma de profondeur de
  /// champ) : l'olive des boutons le jour, l'olive clair la nuit, où l'olive
  /// des boutons n'atteint pas 3:1 sur les cartes.
  final Color graphisme;
  final Color etatCorrecte;
  final Color etatSousExposee;
  final Color etatSurexposee;

  /// Limite atteinte : icône cadenas obligatoire.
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
    Color? graphisme,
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
      graphisme: graphisme ?? this.graphisme,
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
      graphisme: entre(graphisme, other.graphisme),
      etatCorrecte: entre(etatCorrecte, other.etatCorrecte),
      etatSousExposee: entre(etatSousExposee, other.etatSousExposee),
      etatSurexposee: entre(etatSurexposee, other.etatSurexposee),
      etatLimite: entre(etatLimite, other.etatLimite),
      heureDoree: entre(heureDoree, other.heureDoree),
      heureBleue: entre(heureBleue, other.heureBleue),
    );
  }
}
