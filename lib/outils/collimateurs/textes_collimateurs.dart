// Textes de l'outil « Collimateurs et mise au point » (fonctions pures,
// testées).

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
import 'photo_plans.dart';
import '../profondeur_champ/textes_profondeur_champ.dart'
    show libelleDistance, libelleFocale;

String nomMode(Textes t, ModeCollimateurs m) => switch (m) {
  ModeCollimateurs.decouverte => t.modeDecouverte,
  ModeCollimateurs.mouvement => t.mapModeMouvement,
  ModeCollimateurs.defi => t.modeDefi,
};

// ── Découverte ──

String nomChoix(Textes t, ChoixCollimateur c) => switch (c) {
  ChoixCollimateur.auto => t.mapAuto,
  ChoixCollimateur.pointUnique => t.mapPointUnique,
  ChoixCollimateur.zone => t.mapZone,
};

/// Sous l'image : d'où vient le flou, et l'appui long.
String legendeVue(Textes t, SceneMiseAuPoint s) =>
    t.mapLegende(focale: libelleFocale(t, s.focaleMm));

/// Résultat de la mise au point, en Découverte : le plan net, puis le sujet
/// resté flou ou, si le sujet est net, le premier plan qui ne l'est pas.
String messageMiseAuPoint(
  Textes t,
  PhotoPlans photo,
  ChoixCollimateur choix,
  int collimateur,
) {
  final s = photo.scene;
  final plan = faireLePoint(s, choix, collimateur).plan;
  final zoneSurSujet = zoneAutour(collimateur)
      .any((i) => s.planVise[i] == s.planSujet);
  final raison = switch (choix) {
    ChoixCollimateur.auto => t.mapPlusProche,
    // La branche est le seul plan devant le sujet.
    ChoixCollimateur.zone when plan != s.planSujet && zoneSurSujet =>
      t.mapZoneCouvreBranche,
    _ => null,
  };
  return [?raison, _phrasePoint(t, photo, plan)].join(' ');
}

/// La phrase du [plan] où le point est fait, avec sa distance et celle du
/// plan resté flou qu'elle peut citer.
String _phrasePoint(Textes t, PhotoPlans photo, int plan) {
  final s = photo.scene;
  final autre = plan == s.planSujet ? 0 : s.planSujet;
  return photo.textesPlans[plan].point(
    t,
    _distance(t, s.plans[plan]),
    _distance(t, s.plans[autre]),
  );
}

/// État du viseur pour TalkBack : « Collimateur droite : le chat ».
String valeurViseur(
  Textes t,
  PhotoPlans photo,
  ChoixCollimateur choix,
  int collimateur,
) {
  final nom = nomCollimateur(t, collimateur);
  final plan = photo
      .textesPlans[faireLePoint(photo.scene, choix, collimateur).plan]
      .nom(t);
  return switch (choix) {
    ChoixCollimateur.auto => t.mapViseurAuto(plan: plan),
    ChoixCollimateur.pointUnique => t.viseurCollimateur(
      collimateur: nom,
      vise: plan,
    ),
    ChoixCollimateur.zone => t.mapViseurZone(collimateur: nom, plan: plan),
  };
}

/// « 12 m », « 5 km ».
String _distance(Textes t, PlanScene p) => p.distanceM < 1000
    ? libelleDistance(t, p.distanceM * 1000)
    : '${formaterDecimal(p.distanceM / 1000, langue: t.langue)}'
          '${espaceInsecable}km';

/// « À savoir » du mode Découverte : choisir où faire le point.
List<PointASavoir> aSavoirDecouverte(Textes t) => pointsASavoir(t, [
  (t.mapAuto, t.mapSavoirAuto),
  (t.mapPointUnique, t.mapSavoirPointUnique),
  (t.mapZone, t.mapSavoirZone),
  (t.mapSavoirNeufTitre, t.mapSavoirNeuf),
  (t.mapSavoirCentralTitre, t.mapSavoirCentral),
  (t.mapSavoirContrasteTitre, t.mapSavoirContraste),
  (t.mapSavoirMemoriserTitre, t.mapSavoirMemoriser),
  (t.mapSavoirHybridesTitre, t.mapSavoirHybrides),
  (t.mapSavoirTelephoneTitre, t.mapSavoirTelephone),
]);

// ── Mouvement ──

String nomModeAf(Textes t, ModeAf m) => switch (m) {
  ModeAf.ponctuel => t.mapAfPonctuel,
  ModeAf.continu => t.mapAfContinu,
};

/// « 0,2 s ».
String libelleDelai(Textes t, double tempsS) =>
    t.secondes(valeur: formaterDecimal(tempsS, decimales: 2, langue: t.langue));

String introMouvement(Textes t, SceneMouvement s) => typographier(
  t.mapIntroMouvement(
    vitesse: formaterDecimal(s.vitesseKmh, langue: t.langue),
    distance: libelleDistance(t, s.departM * 1000),
  ),
  langue: t.langue,
);

/// Sous l'image : d'où vient le flou, et ce que montre la loupe.
String legendeMouvement(Textes t, SceneMouvement s) => typographier(
  t.mapLegendeMouvement(
    focale: libelleFocale(t, s.focaleMm),
    ouverture: libelleOuverture(s.ouverture),
  ),
  langue: t.langue,
);

/// Ce que devient la netteté du cycliste, [tempsS] secondes après la mise au
/// point.
String messageMouvement(
  Textes t,
  SceneMouvement s,
  ModeAf mode,
  double tempsS,
) {
  if (mode == ModeAf.continu) return t.mapContinuNet;
  final depart = libelleDistance(t, s.departM * 1000);
  if (tempsS == 0) return t.mapPonctuelAussitot(distance: depart);
  final photo = s.photo(mode, tempsS);
  final duree = libelleDelai(t, tempsS);
  final parcouru = formaterDecimal(
    s.departM - photo.sujetMm / 1000,
    langue: t.langue,
  );
  return photo.net
      ? t.mapPonctuelNet(distance: depart, duree: duree, parcouru: parcouru)
      : t.mapPonctuelFlou(distance: depart, duree: duree, parcouru: parcouru);
}

/// Ce que montre la photo, pour TalkBack.
String descriptionMouvement(Textes t, {required bool net}) =>
    net ? t.mapPhotoNette : t.mapPhotoFloue;

/// La bande des distances, pour TalkBack.
String descriptionBande(
  Textes t,
  ZoneNettete zone,
  double pointMm,
  double sujetMm,
) => t.mapBandeLue(
  proche: libelleDistance(t, zone.procheMm),
  lointaine: libelleDistance(t, zone.lointaineMm),
  point: libelleDistance(t, pointMm),
  cycliste: libelleDistance(t, sujetMm),
);

/// « À savoir » du mode Mouvement : garder le point ou le faire suivre.
List<PointASavoir> aSavoirMouvement(Textes t) => pointsASavoir(t, [
  (t.mapSavoirPonctuelTitre, t.mapSavoirPonctuel),
  (t.mapSavoirContinuTitre, t.mapSavoirContinu),
  (t.mapSavoirAutomatiqueTitre, t.mapSavoirAutomatique),
]);

// ── Défi ──

/// « Photo 1 sur 3 ».
String numeroPhoto(Textes t, int photo, int total) =>
    t.photoNumero(numero: '${photo + 1}', total: '$total');

/// Sous la photo : d'où vient le flou, et l'appui long.
String legendeDefi(Textes t, SceneMiseAuPoint s) => typographier(
  t.mapLegendeDefi(
    focale: libelleFocale(t, s.focaleMm),
    ouverture: libelleOuverture(s.ouverture),
  ),
  langue: t.langue,
);

/// Retour après le choix du [collimateur], ou après « Voir la réponse »
/// ([montre]) : il vise alors le sujet.
String retourDefi(
  Textes t,
  PhotoPlans photo,
  int collimateur, {
  required bool montre,
}) {
  final s = photo.scene;
  final plan = s.planVise[collimateur];
  assert(!montre || plan == s.planSujet);
  // Hors du sujet, la phrase du plan dit déjà « Pas tout à fait ».
  final phrase = _phrasePoint(t, photo, plan);
  if (plan != s.planSujet) return phrase;
  final nom = nomCollimateur(t, collimateur);
  final debut = !montre
      ? t.mapBienVu
      : _reponseUnique(s)
      ? t.mapReponse(collimateur: nom)
      : t.mapReponseExemple(collimateur: nom);
  return '$debut $phrase';
}

/// Vrai si un seul collimateur vise le sujet.
bool _reponseUnique(SceneMiseAuPoint s) =>
    s.planVise.where((plan) => plan == s.planSujet).length == 1;

// ── Voir aussi ──

List<VoirAussi> voirAussiCollimateurs(Textes t) => [
  (outil: OutilId.mesureLumiere, apport: t.mapVersMesure, prereglage: null),
];
