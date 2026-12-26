// Textes de l'outil « Collimateurs et mise au point » (fonctions pures, sans
// import Flutter, testées).

import '../../calcul/collimateurs.dart';
import '../../calcul/exposition.dart' show libelleOuverture;
import '../../calcul/identifiants.dart';
import '../../calcul/mise_au_point.dart';
import '../../calcul/profondeur_champ.dart' show ZoneNettete;
import '../../commun/a_savoir.dart';
import '../../commun/format_nombres.dart';
import '../../commun/typographie.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../profondeur_champ/textes_profondeur_champ.dart'
    show libelleDistance, libelleFocale;

const String lienProfondeur = 'Voir la profondeur de champ';

String nomMode(ModeCollimateurs m) => switch (m) {
  ModeCollimateurs.decouverte => 'Découverte',
  ModeCollimateurs.mouvement => 'Mouvement',
  ModeCollimateurs.defi => 'Défi',
};

// ── Découverte ──

const String titreChoix = 'Choix des collimateurs';

String nomChoix(ChoixCollimateur c) => switch (c) {
  ChoixCollimateur.auto => 'Auto',
  ChoixCollimateur.pointUnique => 'Point unique',
  ChoixCollimateur.zone => 'Zone',
};

final String introDecouverte = typographier(
  "L'appareil ne sait pas quel est votre sujet. En Auto, il choisit "
  'lui-même, souvent ce qui est le plus proche. Touchez un collimateur pour '
  'décider à sa place.',
);

/// Sous l'image : d'où vient le flou, et l'appui long.
String legendeVue(Textes t, SceneMiseAuPoint s) => typographier(
  'Flou simulé, comme au ${libelleFocale(t, s.focaleMm)}. '
  "Appui long sur l'image : tout est net.",
);

/// Ce que montre la scène de la Découverte, pour TalkBack.
final String descriptionBranche = typographier(
  'Un chat blanc, noir et roux sur un muret, derrière une fine branche ; au '
  'fond, des troncs et de l\'herbe.',
);

/// Résultat de la mise au point : le plan net, puis le sujet resté flou ou,
/// si le sujet est net, le premier plan qui ne l'est pas.
String messageMiseAuPoint(
  Textes t,
  SceneMiseAuPoint s,
  ChoixCollimateur choix,
  int collimateur,
) {
  final plan = faireLePoint(s, choix, collimateur).plan;
  final net = s.plans[plan], sujet = s.plans[s.planSujet];
  final zoneSurSujet = zoneAutour(collimateur)
      .any((i) => s.planVise[i] == s.planSujet);
  final raison = switch (choix) {
    ChoixCollimateur.auto => "L'appareil a pris le plan le plus proche. ",
    ChoixCollimateur.zone when plan != s.planSujet && zoneSurSujet =>
      'La zone couvre aussi ${net.nom}. ',
    _ => '',
  };
  final suite = plan == s.planSujet
      ? "c'est le bon plan. "
            '${_majuscule(_situer(t, s.plans.first))}, ${s.plans.first.flou}.'
      : '${_situer(t, sujet)}, ${sujet.flou}.';
  return typographier('${raison}Le point est sur ${_situer(t, net)} : $suite');
}

/// État du viseur pour TalkBack : « Collimateur droite : le chat ».
String valeurViseur(
  Textes t,
  SceneMiseAuPoint s,
  ChoixCollimateur choix,
  int collimateur,
) {
  final nom = nomCollimateur(t, collimateur);
  final ou = switch (choix) {
    ChoixCollimateur.auto => 'Auto',
    ChoixCollimateur.pointUnique => 'Collimateur $nom',
    ChoixCollimateur.zone => 'Zone autour du collimateur $nom',
  };
  final plan = s.plans[faireLePoint(s, choix, collimateur).plan];
  return typographier('$ou : ${plan.nom}');
}

/// « la branche, à 12 m », « l'arrière-plan, à 5 km ».
String _situer(Textes t, PlanScene p) {
  final distance = p.distanceM < 1000
      ? libelleDistance(t, p.distanceM * 1000)
      : '${formaterDecimal(p.distanceM / 1000)} km';
  return '${p.nom}, à $distance';
}

String _majuscule(String t) => t[0].toUpperCase() + t.substring(1);

/// « À savoir » du mode Découverte : choisir où faire le point.
final List<PointASavoir> aSavoirDecouverte = pointsASavoir(const [
  (
    'Auto',
    "pratique pour un sujet seul et dégagé, risqué dès qu'il y a un premier "
        "plan. L'appli prend toujours le plan le plus proche ; un vrai "
        'boîtier tient aussi compte du contraste, et parfois du sujet '
        'reconnu.',
  ),
  (
    'Point unique',
    "le plus sûr pour un sujet immobile. En portrait : l'œil le plus proche.",
  ),
  (
    'Zone',
    'plus facile pour un sujet mobile, difficile à garder sous un seul '
        "point. Tous les boîtiers ne l'ont pas.",
  ),
  ('Neuf collimateurs', 'leur nombre et leur place changent selon le boîtier.'),
  (
    'Collimateur central',
    'souvent le plus sensible sur un reflex, utile en faible lumière.',
  ),
  (
    'Du contraste',
    "l'autofocus hésite sur un mur uni, un ciel ou dans le noir. Visez un "
        'bord contrasté.',
  ),
  (
    'Mémoriser puis recadrer',
    'faites le point, gardez le déclencheur à mi-course, recadrez. À 85 mm '
        "et 2 m, placer l'œil au tiers de l'image ne décale la netteté que "
        "de 5 mm : sans effet, même à f/1.4. L'amener presque au bord la "
        'décale de 3 cm : encore net à f/2.8, flou à f/1.4. Choisissez '
        "alors un collimateur déjà placé sur l'œil.",
  ),
  (
    'Hybrides récents',
    "la détection de l'œil ou du sujet choisit le point. Vérifiez qu'elle a "
        'pris le bon.',
  ),
  (
    'Téléphone',
    "toucher l'écran choisit le point, un appui long le verrouille souvent. "
        'Le flou y est bien plus faible : le capteur est petit.',
  ),
]);

// ── Mouvement ──

const String titreModeAf = 'Mode autofocus';
const String nomDelai = 'Délai avant la photo';

String nomModeAf(ModeAf m) => switch (m) {
  ModeAf.ponctuel => 'AF ponctuel',
  ModeAf.continu => 'AF continu',
};

/// « 0,2 s ».
String libelleDelai(double tempsS) =>
    '${formaterDecimal(tempsS, decimales: 2)}${espaceInsecable}s';

String introMouvement(Textes t, SceneMouvement s) => typographier(
  'Un cycliste approche à ${formaterDecimal(s.vitesseKmh)} km/h. Vous faites '
  'le point sur lui, à ${libelleDistance(t, s.departM * 1000)}, puis la photo '
  'part un peu plus tard.',
);

/// Sous l'image : d'où vient le flou, et ce que montre la loupe.
String legendeMouvement(Textes t, SceneMouvement s) => typographier(
  'Flou simulé, comme au ${libelleFocale(t, s.focaleMm)}, à '
  '${libelleOuverture(s.ouverture)}. La loupe grossit le visage six fois.',
);

/// Ce que devient la netteté du cycliste, [tempsS] secondes après la mise au
/// point.
String messageMouvement(
  Textes t,
  SceneMouvement s,
  ModeAf mode,
  double tempsS,
) {
  if (mode == ModeAf.continu) {
    return typographier(
      'AF continu : le point suit le cycliste, il reste net.',
    );
  }
  final depart = libelleDistance(t, s.departM * 1000);
  if (tempsS == 0) {
    return typographier(
      "AF ponctuel : le point est à $depart. La photo part aussitôt, le "
      "cycliste n'a pas le temps d'avancer : il est net.",
    );
  }
  final photo = s.photo(mode, tempsS);
  final parcouru = formaterDecimal(s.departM - photo.sujetMm / 1000);
  return typographier(
    'AF ponctuel : le point est resté à $depart. En ${libelleDelai(tempsS)}, '
    'le cycliste a avancé de $parcouru m : '
    '${photo.net ? 'il est encore dans' : 'il est sorti de'} la zone nette.',
  );
}

/// En AF continu : la simplification de l'appli.
final String aideSuivi = typographier(
  'Suivi supposé parfait : un vrai autofocus peut décrocher.',
);

/// Ce que montre la photo, pour TalkBack.
String descriptionMouvement({required bool net}) => typographier(
  'Photo : un cycliste vu de face, sur un chemin. Dans la loupe, son visage '
  'est ${net ? 'net' : 'flou'}.',
);

/// Repères de la bande des distances.
const String libelleZoneNette = 'zone nette';
const String libellePoint = 'point';

/// La bande des distances, pour TalkBack.
String descriptionBande(
  Textes t,
  ZoneNettete zone,
  double pointMm,
  double sujetMm,
) => typographier(
  'Vue de profil : zone nette de ${libelleDistance(t, zone.procheMm)} à '
  '${libelleDistance(t, zone.lointaineMm)}, point à '
  '${libelleDistance(t, pointMm)}, cycliste à ${libelleDistance(t, sujetMm)}.',
);

/// « À savoir » du mode Mouvement : garder le point ou le faire suivre.
final List<PointASavoir> aSavoirMouvement = pointsASavoir(const [
  (
    'AF ponctuel (One-Shot, AF-S)',
    'le point est fait une fois, puis bloqué tant que le déclencheur reste à '
        'mi-course.',
  ),
  ('AF continu (AI Servo, AF-C)', 'la mise au point suit le sujet.'),
  (
    'AF automatique (AI Focus, AF-A)',
    "l'appareil passe de l'un à l'autre. Pour un sujet qui bouge, choisissez "
        "vous-même l'AF continu.",
  ),
]);

// ── Défi ──

const String voirReponse = 'Voir la réponse';
const String photoSuivante = 'Photo suivante';
const String premierePhoto = 'Revenir à la première photo';

/// « Photo 1 sur 3 ».
String numeroPhoto(int photo, int total) => 'Photo ${photo + 1} sur $total';

/// Ce que l'Auto a rendu net, et le sujet à rendre net à sa place.
String consigneDefi(SceneMiseAuPoint s) {
  final auto = faireLePoint(s, ChoixCollimateur.auto, collimateurCentral).plan;
  final sujet = s.plans[s.planSujet];
  // « sont nets » : on ne garde que « nets ».
  final net = sujet.net.split(' ').last;
  return typographier(
    'En Auto, ${s.plans[auto].nom} ${s.plans[auto].net}. Touchez '
    '${_reponseUnique(s) ? 'le' : 'un'} collimateur qui rend ${sujet.nom} '
    '$net.',
  );
}

/// Sous la photo : d'où vient le flou, et l'appui long.
String legendeDefi(Textes t, SceneMiseAuPoint s) => typographier(
  'Flou simulé, comme au ${libelleFocale(t, s.focaleMm)}, à '
  "${libelleOuverture(s.ouverture)}. Appui long sur l'image : tout est net.",
);

/// Retour après le choix du [collimateur], ou après « Voir la réponse »
/// ([montre]).
String retourDefi(
  Textes t,
  SceneMiseAuPoint s,
  int collimateur, {
  required bool montre,
}) {
  final plan = s.planVise[collimateur];
  final point = 'e point est sur ${_situer(t, s.plans[plan])}.';
  if (montre) {
    final exemple = _reponseUnique(s) ? '' : ', par exemple';
    return typographier(
      'Réponse : collimateur ${nomCollimateur(t, collimateur)}$exemple. '
      'L$point',
    );
  }
  return typographier(
    plan == s.planSujet ? 'Bien vu ! L$point' : 'Pas tout à fait : l$point',
  );
}

/// Vrai si un seul collimateur vise le sujet.
bool _reponseUnique(SceneMiseAuPoint s) =>
    s.planVise.where((plan) => plan == s.planSujet).length == 1;

// ── Voir aussi ──

const List<VoirAussi> voirAussiCollimateurs = [
  (
    outil: OutilId.mesureLumiere,
    apport: 'pourquoi une photo sort trop claire ou trop sombre',
    prereglage: null,
  ),
];
