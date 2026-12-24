// Textes de l'outil « Collimateurs et mise au point » (fonctions pures, sans
// import Flutter, testées).

import '../../calcul/collimateurs.dart';
import '../../calcul/mise_au_point.dart';
import '../../commun/typographie.dart';
import '../profondeur_champ/textes_profondeur_champ.dart'
    show libelleDistance, libelleFocale;

/// Une entrée de « À savoir ».
typedef PointASavoir = ({String titre, String texte});

const String titreChoix = 'Choix des collimateurs';
const String titreASavoir = 'À savoir';
const String lienProfondeur = 'Voir la profondeur de champ';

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
String legendeVue(SceneMiseAuPoint s) => typographier(
  'Flou simulé, comme au ${libelleFocale(s.focaleMm)}. '
  "Appui long sur l'image : tout est net.",
);

/// Ce que montre la scène de la Découverte, pour TalkBack.
final String descriptionBranche = typographier(
  'Viseur : un chat assis sur un muret, en partie caché par une branche.',
);

/// Résultat de la mise au point : le plan net, puis le sujet resté flou ou,
/// si le sujet est net, le premier plan qui ne l'est pas.
String messageMiseAuPoint(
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
            '${_majuscule(_situer(s.plans.first))}, ${s.plans.first.flou}.'
      : '${_situer(sujet)}, ${sujet.flou}.';
  return typographier('${raison}Le point est sur ${_situer(net)} : $suite');
}

/// État du viseur pour TalkBack : « Collimateur droite : le chat ».
String valeurViseur(
  SceneMiseAuPoint s,
  ChoixCollimateur choix,
  int collimateur,
) {
  final nom = collimateurs[collimateur].nom;
  final ou = switch (choix) {
    ChoixCollimateur.auto => 'Auto',
    ChoixCollimateur.pointUnique => 'Collimateur $nom',
    ChoixCollimateur.zone => 'Zone autour du collimateur $nom',
  };
  final plan = s.plans[faireLePoint(s, choix, collimateur).plan];
  return typographier('$ou : ${plan.nom}');
}

/// « la branche, à 12 m ».
String _situer(PlanScene p) =>
    '${p.nom}, à ${libelleDistance(p.distanceM * 1000)}';

String _majuscule(String t) => t[0].toUpperCase() + t.substring(1);

/// « À savoir » du mode Découverte : choisir où faire le point.
final List<PointASavoir> aSavoirDecouverte = [
  for (final (titre, texte) in const [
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
    (
      'Neuf collimateurs',
      'leur nombre et leur place changent selon le boîtier.',
    ),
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
  ])
    (titre: typographier('$titre : '), texte: typographier(texte)),
];
