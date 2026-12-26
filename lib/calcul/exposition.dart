// Outil 1 — Exposition. Dart pur : aucun import Flutter.
//
// PRINCIPE : chaque réglage est un ENTIER = position en tiers d'IL dans une
// table de valeurs nominales (3 crans = 1 IL). Les valeurs nominales ne
// servent qu'à l'affichage : aucun calcul ne part d'une valeur affichée.
//
// SENS DES ÉCARTS (quand l'index augmente) :
//   - ouverture ↑ (on ferme le diaphragme) : − de lumière ;
//   - vitesse ↑ (pose plus lente)          : + de lumière ;
//   - ISO ↑                                : + de lumière ;
//   - filtre ND ↑ (filtre plus dense)      : − de lumière.
// Exposition relative (tiers) = −Δouverture + Δvitesse + ΔISO − Δfiltre.

import 'dart:math' as math;

import '../commun/format_nombres.dart';
import '../commun/typographie.dart';

/// Ouvertures nominales (nombre f), par tiers d'IL. Position = index.
/// Index 0 = f/1.4, 15 = f/8, 24 = f/22. Affichage seulement.
const List<double> ouvertures = [
  1.4, 1.6, 1.8, 2, 2.2, 2.5, 2.8, 3.2, 3.5, 4, 4.5, 5, 5.6, //
  6.3, 7.1, 8, 9, 10, 11, 13, 14, 16, 18, 20, 22,
];

/// Vitesses nominales en secondes (forme courte, sans unité), par tiers d'IL.
/// Position = index. Index 0 = 1/4000, 15 = 1/125, 36 = 1 s, 51 = 30 s.
/// Affichage seulement.
const List<String> vitesses = [
  '1/4000', '1/3200', '1/2500', '1/2000', '1/1600', '1/1250', '1/1000', //
  '1/800', '1/640', '1/500', '1/400', '1/320', '1/250', '1/200', '1/160',
  '1/125', '1/100', '1/80', '1/60', '1/50', '1/40', '1/30', '1/25', '1/20',
  '1/15', '1/13', '1/10', '1/8', '1/6', '1/5', '1/4', '0,3', '0,4', '0,5',
  '0,6', '0,8', '1', '1,3', '1,6', '2', '2,5', '3,2', '4', '5', '6', '8',
  '10', '13', '15', '20', '25', '30',
];

/// Sensibilités ISO nominales, par tiers d'IL. Position = index.
/// Index 0 = ISO 100, 24 = ISO 25 600. Affichage seulement.
const List<int> isos = [
  100, 125, 160, 200, 250, 320, 400, 500, 640, 800, 1000, 1250, 1600, //
  2000, 2500, 3200, 4000, 5000, 6400, 8000, 10000, 12800, 16000, 20000, 25600,
];

/// Densité maximale du filtre ND, en tiers d'IL (15 IL).
const int filtreNdMaxTiers = 45;

/// Densité minimale du filtre ND « libre », en tiers d'IL (1 IL).
const int filtreNdLibreMinTiers = 3;

/// Pas du filtre ND « libre », en tiers d'IL (1 IL).
const int filtreNdLibrePasTiers = 3;

/// Un des trois réglages du triangle de l'exposition.
enum Reglage {
  /// Ouverture : index ↑ = diaphragme plus fermé = − de lumière.
  ouverture(24, -1),

  /// Vitesse : index ↑ = pose plus lente = + de lumière.
  vitesse(51, 1),

  /// ISO : index ↑ = sensibilité plus haute = + de lumière.
  iso(24, 1);

  const Reglage(this.indexMax, this.sensLumiere);

  /// Dernier index valide de la table du réglage (le premier est 0).
  final int indexMax;

  /// +1 si la lumière augmente avec l'index, −1 sinon.
  final int sensLumiere;
}

/// Pas des boutons − / + de l'écran.
enum Pas {
  /// 1 IL : 3 crans.
  unIL(3),

  /// 1/3 d'IL : 1 cran.
  tiersIL(1);

  const Pas(this.crans);

  /// Nombre d'index parcourus par appui.
  final int crans;
}

/// Filtre gris neutre (ND) proposé à l'écran.
enum FiltreNd {
  /// Pas de filtre : 0 IL.
  aucun(0),

  /// ND8 : 3 IL.
  nd8(9),

  /// ND64 : 6 IL.
  nd64(18),

  /// ND1000 : ≈ 10 IL.
  nd1000(30),

  /// Densité libre : de [filtreNdLibreMinTiers] à [filtreNdMaxTiers],
  /// par pas de [filtreNdLibrePasTiers].
  libre(null);

  const FiltreNd(this.tiers);

  /// Densité en tiers d'IL ; `null` pour [libre] (valeur choisie à l'écran).
  final int? tiers;
}

/// Mode de l'écran Exposition.
enum ModeExposition {
  /// Un réglage change, un autre compense : l'exposition reste la même.
  equivalence,

  /// Aucune compensation (≈ mode M) : la jauge montre l'écart.
  libre,
}

/// Mode du reflex correspondant à la manipulation en cours.
enum ModeReflex {
  /// « A / Av (priorité ouverture) » : la vitesse compense.
  prioriteOuverture,

  /// « S / Tv (priorité vitesse) » : l'ouverture compense.
  prioriteVitesse,

  /// « M + ISO auto » : l'ISO compense.
  manuelIsoAuto,

  /// « ≈ mode M » : mode Libre, rien ne compense.
  manuel,
}

/// État affiché par la jauge (toujours avec icône et libellé).
enum EtatExposition { correcte, sousExposee, surexposee }

/// Un jeu de réglages, en index de tiers d'IL.
class Exposition {
  /// Crée une exposition à partir des index des tables [ouvertures],
  /// [vitesses] et [isos], et de la densité du filtre ND en tiers d'IL.
  const Exposition(this.ouverture, this.vitesse, this.iso, [this.filtreNd = 0]);

  /// Index dans [ouvertures] (↑ = − de lumière).
  final int ouverture;

  /// Index dans [vitesses] (↑ = + de lumière).
  final int vitesse;

  /// Index dans [isos] (↑ = + de lumière).
  final int iso;

  /// Densité du filtre ND en tiers d'IL, 0 = aucun (↑ = − de lumière).
  final int filtreNd;

  /// Vrai si chaque index est dans sa table et le filtre entre 0 et
  /// [filtreNdMaxTiers].
  bool get estValide =>
      Reglage.values.every(
        (r) => indexDe(r) >= 0 && indexDe(r) <= r.indexMax,
      ) &&
      filtreNd >= 0 &&
      filtreNd <= filtreNdMaxTiers;

  /// Index du réglage [r].
  int indexDe(Reglage r) => switch (r) {
    Reglage.ouverture => ouverture,
    Reglage.vitesse => vitesse,
    Reglage.iso => iso,
  };

  /// Copie avec le réglage [r] placé à l'index [index] (sans contrôle de borne).
  Exposition avecIndex(Reglage r, int index) => switch (r) {
    Reglage.ouverture => copieAvec(ouverture: index),
    Reglage.vitesse => copieAvec(vitesse: index),
    Reglage.iso => copieAvec(iso: index),
  };

  /// Copie avec les champs fournis remplacés.
  Exposition copieAvec({
    int? ouverture,
    int? vitesse,
    int? iso,
    int? filtreNd,
  }) => Exposition(
    ouverture ?? this.ouverture,
    vitesse ?? this.vitesse,
    iso ?? this.iso,
    filtreNd ?? this.filtreNd,
  );

  /// Écart d'exposition par rapport à [reference], en tiers d'IL.
  /// Positif = plus de lumière que la référence (surexposée), négatif = moins.
  /// Formule : −Δouverture + Δvitesse + ΔISO − Δfiltre (Δ = this − reference).
  int ecartEnTiers(Exposition reference) =>
      -(ouverture - reference.ouverture) +
      (vitesse - reference.vitesse) +
      (iso - reference.iso) -
      (filtreNd - reference.filtreNd);

  /// Ramène l'ouverture, la vitesse et l'ISO à des IL entiers (index multiples
  /// de 3) en changeant l'exposition le moins possible, ou au plus près de
  /// [decalage] tiers d'IL.
  ///
  /// Chaque index hors IL entier peut aller au multiple de 3 inférieur ou
  /// supérieur ; on retient la combinaison dont le changement d'exposition
  /// est le plus proche de [decalage], puis de plus petit déplacement.
  /// Arrondir chaque réglage séparément pourrait décaler l'exposition de
  /// 1 IL. Les bornes des tables sont des multiples de 3, donc aucun
  /// dépassement. Le filtre ND n'est pas touché (ses valeurs sont déjà des IL
  /// entiers). [decalage] sert au mode Libre : l'exposition suit l'arrondi de
  /// la référence (voir [arrondiPourPasUnIL]).
  Exposition arrondiAuILEntier({int decalage = 0}) {
    List<int> choix(int i) => i % 3 == 0 ? [i] : [i - i % 3, i - i % 3 + 3];
    var meilleure = this;
    (int, int)? cout;
    for (final o in choix(ouverture)) {
      for (final v in choix(vitesse)) {
        for (final s in choix(iso)) {
          final e = Exposition(o, v, s, filtreNd);
          final ecart = (e.ecartEnTiers(this) - decalage).abs();
          final deplacement =
              (o - ouverture).abs() + (v - vitesse).abs() + (s - iso).abs();
          if (cout == null ||
              ecart < cout.$1 ||
              (ecart == cout.$1 && deplacement < cout.$2)) {
            meilleure = e;
            cout = (ecart, deplacement);
          }
        }
      }
    }
    return meilleure;
  }

  static int _arrondi(int i) => ((i + 1) ~/ 3) * 3;

  @override
  bool operator ==(Object other) =>
      other is Exposition &&
      other.ouverture == ouverture &&
      other.vitesse == vitesse &&
      other.iso == iso &&
      other.filtreNd == filtreNd;

  @override
  int get hashCode => Object.hash(ouverture, vitesse, iso, filtreNd);

  @override
  String toString() => 'Exposition($ouverture, $vitesse, $iso, $filtreNd)';
}

/// Valeurs de départ : f/8, 1/125, ISO 100, sans filtre.
const Exposition expositionDeDepart = Exposition(15, 15, 0);

/// Le réglage qui n'est ni [a] ni [b].
Reglage _troisieme(Reglage a, Reglage b) =>
    Reglage.values.firstWhere((r) => r != a && r != b);

/// Mode Équivalence : place [modifie] à [nouvelIndex] et compense sur le seul
/// réglage restant (ni [modifie], ni [verrouille]) pour garder la même
/// exposition. Le filtre ND ne change pas.
///
/// Renvoie `null` si la compensation sort de la table (butée) : aucun
/// déplacement partiel. Lève [ArgumentError] si `modifie == verrouille` ou si
/// [nouvelIndex] sort de la table de [modifie].
Exposition? compenser(
  Exposition e,
  Reglage modifie,
  int nouvelIndex,
  Reglage verrouille,
) {
  if (modifie == verrouille) {
    throw ArgumentError(
      'Le réglage modifié ne peut pas être le réglage verrouillé.',
    );
  }
  if (nouvelIndex < 0 || nouvelIndex > modifie.indexMax) {
    throw ArgumentError.value(nouvelIndex, 'nouvelIndex', 'hors de la table');
  }
  final compense = _troisieme(modifie, verrouille);
  final d = nouvelIndex - e.indexDe(modifie);
  // Lumière ajoutée par la modification : sens(modifie) × d ; le réglage qui
  // compense doit en retirer autant.
  final indexCompense =
      e.indexDe(compense) - modifie.sensLumiere * compense.sensLumiere * d;
  if (indexCompense < 0 || indexCompense > compense.indexMax) return null;
  return e.avecIndex(modifie, nouvelIndex).avecIndex(compense, indexCompense);
}

/// Retour au pas de 1 IL (décision du 15/12/2026).
///
/// En Équivalence, si [dernierModifie] est connu et n'est pas verrouillé :
/// on l'arrondit à l'IL entier et on recompense (l'exposition ne change
/// pas). Puis, dans tous les cas, les index encore hors IL entier sont
/// arrondis ensemble ([Exposition.arrondiAuILEntier]), au plus près de la même
/// exposition. En butée de compensation, en mode Libre sans [reference] ou
/// sans réglage modifié : ce seul arrondi, appliqué à [e].
///
/// En mode Libre avec [reference] (arrondie à part par l'écran) : l'arrondi
/// de [e] suit celui de la référence, pour que l'écart de la jauge change le
/// moins possible (1/3 d'IL au plus).
Exposition arrondiPourPasUnIL(
  Exposition e,
  ModeExposition mode,
  Reglage? dernierModifie,
  Reglage verrouille, {
  Exposition? reference,
}) {
  if (mode == ModeExposition.libre && reference != null) {
    final decalage = reference.arrondiAuILEntier().ecartEnTiers(reference);
    return e.arrondiAuILEntier(decalage: decalage);
  }
  Exposition? r;
  if (mode == ModeExposition.equivalence &&
      dernierModifie != null &&
      dernierModifie != verrouille) {
    final cible = Exposition._arrondi(e.indexDe(dernierModifie));
    r = compenser(e, dernierModifie, cible, verrouille);
  }
  return (r ?? e).arrondiAuILEntier();
}

/// Pose, change ou retire le filtre ND ([nouveauFiltreNd] en tiers d'IL) et
/// compense sur le réglage [compense] : vitesse ou ISO +d, ouverture −d
/// (d = variation du filtre).
///
/// Renvoie `null` en butée. Lève [ArgumentError] si [nouveauFiltreNd] sort de
/// 0..[filtreNdMaxTiers].
///
/// Réglage à passer en [compense] : voir [reglageCompensantFiltreNd].
Exposition? compenserFiltreNd(
  Exposition e,
  int nouveauFiltreNd,
  Reglage compense,
) {
  if (nouveauFiltreNd < 0 || nouveauFiltreNd > filtreNdMaxTiers) {
    throw ArgumentError.value(
      nouveauFiltreNd,
      'nouveauFiltreNd',
      'hors de 0..45',
    );
  }
  final d = nouveauFiltreNd - e.filtreNd;
  final indexCompense = e.indexDe(compense) + compense.sensLumiere * d;
  if (indexCompense < 0 || indexCompense > compense.indexMax) return null;
  return e
      .avecIndex(compense, indexCompense)
      .copieAvec(filtreNd: nouveauFiltreNd);
}

/// Réglage qui compense un changement de filtre ND (décision du 15/12/2026) :
/// la vitesse, sauf si elle est verrouillée (alors l'ouverture).
Reglage reglageCompensantFiltreNd(Reglage verrouille) =>
    verrouille == Reglage.vitesse ? Reglage.ouverture : Reglage.vitesse;

/// Mode du reflex à afficher. En Équivalence, il dépend du réglage qui
/// compense : vitesse → priorité ouverture, ouverture → priorité vitesse,
/// ISO → M + ISO auto ; `null` tant que rien n'a été modifié. En Libre :
/// [ModeReflex.manuel]. Lève [ArgumentError] si `modifie == verrouille`
/// en Équivalence.
ModeReflex? modeReflex(
  ModeExposition mode,
  Reglage? modifie,
  Reglage verrouille,
) {
  if (mode == ModeExposition.libre) return ModeReflex.manuel;
  if (modifie == null) return null;
  if (modifie == verrouille) {
    throw ArgumentError(
      'Le réglage modifié ne peut pas être le réglage verrouillé.',
    );
  }
  return switch (_troisieme(modifie, verrouille)) {
    Reglage.vitesse => ModeReflex.prioriteOuverture,
    Reglage.ouverture => ModeReflex.prioriteVitesse,
    Reglage.iso => ModeReflex.manuelIsoAuto,
  };
}

/// État de la jauge pour un écart en tiers d'IL : 0 → correcte,
/// négatif → sous-exposée, positif → surexposée.
EtatExposition etatExposition(int tiers) => tiers == 0
    ? EtatExposition.correcte
    : (tiers < 0 ? EtatExposition.sousExposee : EtatExposition.surexposee);

/// Quantité d'IL, sans signe, pour un nombre de tiers : « 0 IL »,
/// « 2/3 IL », « 1 IL », « 1 IL 1/3 » (espaces insécables). Le signe de
/// [tiers] est ignoré.
String quantiteIL(int tiers) {
  final entiers = tiers.abs() ~/ 3;
  final reste = tiers.abs() % 3;
  if (reste == 0) return '$entiers${espaceInsecable}IL';
  if (entiers == 0) return '$reste/3${espaceInsecable}IL';
  return '$entiers${espaceInsecable}IL$espaceInsecable$reste/3';
}

/// Libellé de la jauge pour un écart en tiers d'IL : « Exposition correcte »,
/// « Sous-exposée de 2/3 IL », « Surexposée de 1 IL 1/3 ».
/// Les espaces autour de « IL » sont insécables (U+00A0).
String libelleEcart(int tiers) {
  if (tiers == 0) return 'Exposition correcte';
  final debut = tiers < 0 ? 'Sous-exposée' : 'Surexposée';
  return '$debut de ${quantiteIL(tiers.abs())}';
}

/// Libellé d'une ouverture : « f/8 », « f/5.6 » (point décimal, notation des
/// objectifs). [i] = index dans [ouvertures].
String libelleOuverture(int i) => formaterOuverture(ouvertures[i]);

/// Libellé d'une vitesse : « 1/125 s », « 0,3 s » ; avec [court], sans unité
/// (« 1/125 »). [i] = index dans [vitesses]. Pas de séparateur de milliers
/// (« 1/4000 »).
String libelleVitesse(int i, {bool court = false}) =>
    court ? vitesses[i] : '${vitesses[i]}${espaceInsecable}s';

/// Libellé d'une sensibilité : « ISO 100 », « ISO 1 600 » (espace insécable
/// après « ISO », espace fine insécable pour les milliers).
/// [i] = index dans [isos].
String libelleIso(int i) => 'ISO$espaceInsecable${formaterReglage(isos[i])}';

/// Nom d'un filtre ND d'après sa densité en tiers d'IL : « Sans filtre »,
/// « ND8 », « ND64 », « ND1000 », sinon « ND 5 IL ».
String libelleFiltreNd(int tiers) {
  if (tiers == 0) return 'Sans filtre';
  for (final f in FiltreNd.values) {
    if (f.tiers == tiers) return f.name.toUpperCase();
  }
  return 'ND$espaceInsecable${quantiteIL(tiers)}';
}

/// Libellé court du réglage [r] de [e] : vitesse sans unité pour les
/// fractions (« 1/125 »), avec l'unité dès 0,3 s (« 8 s »).
String _libelleCourt(Reglage r, Exposition e) => switch (r) {
  Reglage.ouverture => libelleOuverture(e.ouverture),
  Reglage.vitesse => libelleVitesse(
    e.vitesse,
    court: vitesses[e.vitesse].contains('/'),
  ),
  Reglage.iso => libelleIso(e.iso),
};

/// Message du mode Équivalence, ex. :
/// « f/8 → f/11 : −1 IL · donc 1/250 → 1/125 : +1 IL ».
///
/// Le réglage [modifie] est cité en premier ; sans lui, c'est le premier
/// réglage qui diffère dans l'ordre ouverture, vitesse, ISO. Renvoie une
/// chaîne vide si aucun des trois réglages ne change.
///
/// Deux états ne disent pas lequel des deux réglages a été modifié : le
/// préciser avec [modifie] dès qu'il est connu. Un changement de filtre ND
/// n'est pas cité : à l'écran de l'ajouter.
///
/// Typographié : « f/11 » ne se coupe pas en fin de ligne.
String messageCompensation(
  Exposition avant,
  Exposition apres, {
  Reglage? modifie,
}) {
  final changes = [
    for (final r in Reglage.values)
      if (avant.indexDe(r) != apres.indexDe(r)) r,
  ];
  if (changes.isEmpty) return '';
  final premier = (modifie != null && changes.contains(modifie))
      ? modifie
      : changes.first;
  final ordre = [premier, ...changes.where((r) => r != premier)];
  return typographier(
    ordre
        .map((r) {
          final effet = r.sensLumiere * (apres.indexDe(r) - avant.indexDe(r));
          final signe = effet < 0 ? signeMoins : '+';
          return '${_libelleCourt(r, avant)} → ${_libelleCourt(r, apres)}'
              '$espaceInsecable: $signe${quantiteIL(effet.abs())}';
        })
        .join(' · donc '),
  );
}

/// Nombre d'ouverture exact (√2 par IL) : N = 2^((index + 3) / 6).
/// Index 12 (f/5.6) → 5,657 ; index 15 → 8. Sert à l'outil 2.
/// Lève [RangeError] si [index] sort de la table.
double nombreOuvertureExact(int index) {
  RangeError.checkValueInInterval(
    index,
    0,
    Reglage.ouverture.indexMax,
    'index',
  );
  return math.pow(2, (index + 3) / 6).toDouble();
}

/// Durée d'exposition exacte en secondes : t = 2^((index − 36) / 3).
/// Index 15 (1/125) → 1/128 s ; index 51 (30 s) → 32 s.
/// Lève [RangeError] si [index] sort de la table.
double dureeExacteS(int index) {
  RangeError.checkValueInInterval(index, 0, Reglage.vitesse.indexMax, 'index');
  return math.pow(2, (index - 36) / 3).toDouble();
}

// Intensités des effets de la vignette (0 = aucun effet, 1 = effet maximal).

/// Index de la dernière vitesse qui fige un sujet en mouvement (1/500).
const int _vitesseFigee = 9;

/// Index de la première vitesse qui file complètement le sujet (0,5 s).
const int _vitesseFilee = 33;

/// Flou de l'arrière-plan : 1 à f/1.4, 0 à f/22, linéaire en index.
/// Lève [RangeError] si [ouverture] sort de la table.
double intensiteFlouVignette(int ouverture) {
  RangeError.checkValueInInterval(
    ouverture,
    0,
    Reglage.ouverture.indexMax,
    'ouverture',
  );
  return (Reglage.ouverture.indexMax - ouverture) / Reglage.ouverture.indexMax;
}

/// Traînée d'un sujet en mouvement : 0 jusqu'à 1/500, 1 à partir de 0,5 s,
/// linéaire en index entre les deux.
/// Lève [RangeError] si [vitesse] sort de la table.
double intensiteFileVignette(int vitesse) {
  RangeError.checkValueInInterval(
    vitesse,
    0,
    Reglage.vitesse.indexMax,
    'vitesse',
  );
  return ((vitesse - _vitesseFigee) / (_vitesseFilee - _vitesseFigee)).clamp(
    0.0,
    1.0,
  );
}

/// Grain : 0 à ISO 100, 1 à ISO 25 600, linéaire en index.
/// Lève [RangeError] si [iso] sort de la table.
double intensiteGrainVignette(int iso) {
  RangeError.checkValueInInterval(iso, 0, Reglage.iso.indexMax, 'iso');
  return iso / Reglage.iso.indexMax;
}
