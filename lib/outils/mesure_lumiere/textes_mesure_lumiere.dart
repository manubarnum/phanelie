// Textes de l'outil « Mesure de la lumière » (fonctions pures, sans import
// Flutter, testées).

import '../../calcul/exposition.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/mesure_lumiere.dart';
import '../../calcul/prereglage.dart';
import '../../calcul/raw.dart' show EtapeRaw;
import '../../commun/a_savoir.dart';
import '../../commun/format_nombres.dart';
import '../../commun/typographie.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../exposition/textes_exposition.dart' show ecartIL;

const _ins = espaceInsecable;

String nomModeOutil(ModeMesureLumiere m) => switch (m) {
  ModeMesureLumiere.decouverte => 'Découverte',
  ModeMesureLumiere.defi => 'Défi',
};

// ── Découverte ──

const String titreMesure = 'Mode de mesure';

/// « Pondérée centrale » ferait passer « Spot » à la ligne sur un téléphone :
/// le nom entier est dans « À savoir ».
String nomMesure(ModeMesure m) => switch (m) {
  ModeMesure.evaluative => 'Évaluative',
  ModeMesure.ponderee => 'Pondérée',
  ModeMesure.spot => 'Spot',
};

const String titrePlace = 'Place du cercle';

String nomPlace(PlaceSpot p) => switch (p) {
  PlaceSpot.centre => 'Au centre',
  PlaceSpot.collimateur => 'Suit le collimateur',
};

/// En tête de la Découverte : le lien avec l'outil Collimateurs, juste avant.
final String introMiCourse = typographier(
  "À mi-course, l'appareil fait deux choses à la fois : il fait le point et il "
  'mesure la lumière. Vous avez vu la première, voici la seconde.',
);

final String introDecouverte = typographier(
  "L'appareil ne sait pas ce qu'il photographie : il règle l'exposition pour "
  'que la zone mesurée sorte en gris moyen.',
);

/// Ce que mesure le mode choisi, d'après les tracés de l'image.
String legendeMesure(ModeMesure m) => typographier(switch (m) {
  ModeMesure.evaluative =>
    'Toutes les zones sont analysées ; celle du collimateur actif (trait '
        'épais) compte le plus. Approximation : chaque marque a sa méthode.',
  ModeMesure.ponderee =>
    "Toute l'image compte, mais le grand cercle fait les trois quarts de la "
        'mesure.',
  ModeMesure.spot => "Seul le cercle est mesuré : 4$_ins% de l'image.",
});

/// Pour mesurer hors du centre avec un spot qui y reste : les trois gestes.
final String consigneMemoriser = typographier(
  "Pour mesurer la statue sans changer de cadrage : visez-la, mémorisez "
  "l'exposition, puis recadrez.",
);

const String viser = 'Viser la statue';
const String memoriser = 'Mémoriser (*)';
const String revenir = 'Revenir au cadrage';

const String nomCorrection = 'Correction d’exposition';

/// Sous la jauge, qui est celle qu'on voit dans le viseur de l'appareil.
String libelleCorrection(Textes t, int correction) => typographier(
  correction == 0
      ? 'Dans le viseur : aucune correction'
      : 'Dans le viseur : correction de ${ecartIL(t, correction)}',
);

/// Ce qui est mesuré, l'effet de la correction, puis le résultat. [cercle] :
/// ce que couvre le cercle du spot ; [brulee] : part de l'image brûlée ;
/// [neige] n'est dite que si elle sort trop sombre ou brûlée.
String messageMesure(
  Textes t, {
  required ModeMesure mode,
  required Cible cercle,
  required bool memorisee,
  required int correction,
  required EtatSujet statue,
  required EtatSujet neige,
  required double brulee,
}) {
  final mesure = switch (mode) {
    _ when memorisee =>
      'Exposition mémorisée sur la statue : recadrer ne la change plus.',
    ModeMesure.evaluative =>
      "L'appareil cherche un compromis entre la neige et la statue.",
    ModeMesure.ponderee => 'Le grand cercle est surtout sur la neige.',
    ModeMesure.spot => switch (cercle) {
      Cible.sujet =>
        "Le cercle est sur la statue : l'appareil la rend en gris moyen.",
      Cible.fond =>
        "Le cercle est sur la neige : l'appareil la rend en gris moyen.",
      Cible.bord =>
        'Le cercle est à cheval sur la statue et la neige : la mesure mélange '
            'les deux.',
    },
  };
  final corrige = correction == 0
      ? ''
      : ' La correction ${correction > 0 ? 'éclaircit' : 'assombrit'} ensuite '
            'de ${quantiteIL(t, correction)}.';
  final sujet = switch (statue) {
    EtatSujet.tropSombre => 'trop sombre',
    EtatSujet.correct => 'bien exposée',
    EtatSujet.tropClair => 'trop claire',
  };
  final renduNeige = switch (brulee) {
    > 0.5 => 'brûlée',
    > 0.005 => 'brûlée par endroits',
    _ => switch (neige) {
      EtatSujet.tropSombre => 'gris foncé',
      EtatSujet.correct => 'grise',
      // Plus claire que le gris moyen : c'est ce qu'on attend d'elle.
      EtatSujet.tropClair => null,
    },
  };
  final fond = renduNeige == null
      ? ''
      : '${statue == EtatSujet.correct ? ', mais' : ' et'} la neige est '
            '$renduNeige';
  return typographier('$mesure$corrige Résultat : la statue est $sujet$fond.');
}

/// Sous le message : pendant la visée, le geste suivant ; sinon la netteté,
/// que seul le collimateur décide. [point] : ce qu'il vise.
String aideMesure({
  required Cible point,
  required bool vise,
  required bool memorisee,
}) {
  if (vise) {
    return typographier(
      memorisee
          ? "Vous pouvez revenir au cadrage : l'exposition restera la même."
          : "Mémorisez l'exposition avant de revenir au cadrage, sinon "
                "l'appareil mesurera de nouveau la neige.",
    );
  }
  final ou = switch (point) {
    Cible.sujet => 'sur la statue.',
    Cible.bord => 'au bord de la statue : il peut se faire sur la neige.',
    Cible.fond => 'sur la neige : la statue serait floue.',
  };
  return typographier(
    'Netteté : quelle que soit la mesure, le point est $ou Touchez la photo '
    'pour le déplacer.',
  );
}

/// État du viseur pour TalkBack : « Collimateur gauche : la statue ».
String valeurViseur(Textes t, int collimateur, Cible point) {
  final cible = switch (point) {
    Cible.sujet => 'la statue',
    Cible.bord => 'le bord de la statue',
    Cible.fond => 'la neige',
  };
  return typographier('Collimateur ${nomCollimateur(t, collimateur)} : $cible');
}

/// « Brûlé : 12 % · Bouché : 0 % ».
String libelleParts(double brulee, double bouchee) => typographier(
  'Brûlé : ${_pourcent(brulee)} · Bouché : ${_pourcent(bouchee)}',
);

String _pourcent(double part) => part > 0 && part < 0.01
    ? 'moins de 1$_ins%'
    : '${(part * 100).round()}$_ins%';

final String legendeParts = typographier(
  'Brûlé : blanc, sans détail. Bouché : noir, sans détail.',
);

/// Réglage touché en A / Av : « 1/125 → 1/60 s ». [vitesse] : index dans la
/// table des vitesses.
String effetEnAv(int vitesse) {
  final depart = expositionDeDepart.vitesse;
  final valeur = vitesse == depart
      ? libelleVitesse(depart)
      : '${libelleVitesse(depart, court: true)} → ${libelleVitesse(vitesse)}';
  return typographier(
    "En A / Av, à ${libelleOuverture(expositionDeDepart.ouverture)} et "
    "${libelleIso(expositionDeDepart.iso)}, l'appareil règle la vitesse : "
    '$valeur.',
  );
}

// ── Défi ──

const String valider = 'Valider';
const String voirReponse = 'Voir la réponse';
const String photoSuivante = 'Photo suivante';
const String premierePhoto = 'Revenir à la première photo';

/// Noms des deux images comparées une fois la correction validée.
const String sansCorrection = 'Sans correction', corrigee = 'Corrigée';

/// « Photo 1 sur 3 ».
String numeroPhoto(int photo, int total) => 'Photo ${photo + 1} sur $total';

/// La photo à corriger, pour TalkBack.
String descriptionSansCorrection(String description) =>
    typographier('Photo sans correction : $description');

final String legendeDefi = typographier(
  "Exposition simulée : l'appli éclaircit ou assombrit une même photo.",
);

/// Retour sur la [correction] validée, ou après « Voir la réponse »
/// ([montre]). [effet] : ce que devient la photo.
String retourDefi(
  Textes t,
  int correction,
  VerdictCorrection verdict,
  String effet, {
  required bool montre,
}) {
  final debut = montre
      ? 'Réponse : avec'
      : verdict == VerdictCorrection.bonne
      ? 'Bien vu ! Avec'
      : 'Pas tout à fait : avec';
  // Aucune photo du Défi n'est réussie sans correction.
  final essai = correction == 0
      ? 'Pas tout à fait : sans correction'
      : '$debut ${ecartIL(t, correction)}';
  final conseil = switch (verdict) {
    VerdictCorrection.mauvaisSens => " Corrigez dans l'autre sens.",
    VerdictCorrection.tropPeu when correction != 0 => ' Corrigez davantage.',
    VerdictCorrection.trop => ' Corrigez moins.',
    _ => '',
  };
  return typographier('$essai, $effet.$conseil');
}

// ── À savoir ──

final List<PointASavoir> aSavoirDecouverte = pointsASavoir(const [
  (
    'Gris moyen',
    'ni clair ni sombre, il renvoie environ 18$_ins% de la lumière. Le repère '
        "exact varie un peu d'une marque à l'autre.",
  ),
  (
    'Évaluative (matricielle)',
    "elle analyse toute l'image, en tenant compte du collimateur actif. Bon "
        "choix par défaut. Chaque marque a sa méthode : l'appli n'en montre "
        "qu'une approximation.",
  ),
  ('Pondérée centrale', "toute l'image compte, mais surtout le centre."),
  (
    'Spot',
    "une petite zone, environ 4$_ins% de l'image. Précis, mais une erreur de "
        'visée fausse tout.',
  ),
  (
    'Sélective (Canon)',
    'comme le spot, sur une zone plus large (environ 9$_ins% sur un '
        'EOS 550D).',
  ),
  (
    'Le spot ne suit pas toujours le collimateur',
    'sur beaucoup de Canon, il reste au centre ; sur un reflex Nikon, il suit '
        'le collimateur choisi. Voir la notice.',
  ),
  (
    "Mémoriser l'exposition",
    'mesurez, appuyez sur la touche * (Canon) ou AE-L (Nikon, Sony), puis '
        'recadrez. Sur un Canon en évaluative et AF ponctuel, la mi-course '
        "suffit. En spot, non : sans cette touche, l'exposition change quand "
        'vous recadrez.',
  ),
  (
    'Spot sur un visage',
    'une peau claire est plus lumineuse que le gris moyen, ajoutez +2/3 à '
        '+1 IL. Une peau foncée demande peu de correction, parfois une '
        'correction négative.',
  ),
  (
    'Mode M',
    'sans ISO auto, la correction ne change en général pas '
        "l'exposition. Décalez vous-même la jauge.",
  ),
  (
    'Téléphone',
    "toucher l'écran choisit la zone mesurée ; le curseur qui apparaît "
        'souvent à côté est la correction.',
  ),
]);

const List<VoirAussi> voirAussiMesure = [
  (
    outil: OutilId.collimateurs,
    apport: 'choisir où est la netteté',
    prereglage: null,
  ),
  (
    outil: OutilId.exposition,
    apport: "régler l'ouverture, la vitesse et l'ISO",
    prereglage: null,
  ),
  (
    outil: OutilId.raw,
    apport: "ce que le RAW garde d'une photo trop claire",
    prereglage: Prereglage(etapeRaw: EtapeRaw.rawContreJpeg),
  ),
  (
    outil: OutilId.priseDeVue,
    apport: 'essayer avec votre téléphone',
    prereglage: null,
  ),
];
