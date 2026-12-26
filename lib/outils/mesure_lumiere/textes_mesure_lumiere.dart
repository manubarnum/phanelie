// Textes de l'outil « Mesure de la lumière » (fonctions pures, sans import
// Flutter, testées).

import '../../calcul/exposition.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/mesure_lumiere.dart';
import '../../calcul/prereglage.dart';
import '../../calcul/raw.dart' show EtapeRaw;
import '../../commun/a_savoir.dart';
import '../../commun/typographie.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../exposition/textes_exposition.dart' show ecartIL;

String nomModeOutil(Textes t, ModeMesureLumiere m) => switch (m) {
  ModeMesureLumiere.decouverte => t.modeDecouverte,
  ModeMesureLumiere.defi => t.modeDefi,
};

// ── Découverte ──

/// « Pondérée centrale » ferait passer « Spot » à la ligne sur un téléphone :
/// le nom entier est dans « À savoir ».
String nomMesure(Textes t, ModeMesure m) => switch (m) {
  ModeMesure.evaluative => t.mesEvaluative,
  ModeMesure.ponderee => t.mesPonderee,
  ModeMesure.spot => t.mesSpot,
};

String nomPlace(Textes t, PlaceSpot p) => switch (p) {
  PlaceSpot.centre => t.mesPlaceCentre,
  PlaceSpot.collimateur => t.mesPlaceCollimateur,
};

/// Ce que mesure le mode choisi, d'après les tracés de l'image.
String legendeMesure(Textes t, ModeMesure m) => switch (m) {
  ModeMesure.evaluative => t.mesLegendeEvaluative,
  ModeMesure.ponderee => t.mesLegendePonderee,
  ModeMesure.spot => t.mesLegendeSpot,
};

/// Sous la jauge, qui est celle qu'on voit dans le viseur de l'appareil.
String libelleCorrection(Textes t, int correction) => correction == 0
    ? t.mesAucuneCorrection
    : t.mesCorrectionDe(ecart: ecartIL(t, correction));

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
    _ when memorisee => t.mesMemorisee,
    ModeMesure.evaluative => t.mesCompromis,
    ModeMesure.ponderee => t.mesGrandCercle,
    ModeMesure.spot => switch (cercle) {
      Cible.sujet => t.mesCercleStatue,
      Cible.fond => t.mesCercleNeige,
      Cible.bord => t.mesCercleBord,
    },
  };
  final effet = switch (correction) {
    > 0 => t.mesEclaircit(quantite: quantiteIL(t, correction)),
    < 0 => t.mesAssombrit(quantite: quantiteIL(t, correction)),
    _ => null,
  };
  final rendu = switch (statue) {
    EtatSujet.tropSombre => t.mesStatueSombre,
    EtatSujet.correct => t.mesStatueBien,
    EtatSujet.tropClair => t.mesStatueClaire,
  };
  final fond = switch (brulee) {
    > 0.5 => t.mesNeigeBrulee,
    > 0.005 => t.mesNeigeBruleeParEndroits,
    _ => switch (neige) {
      EtatSujet.tropSombre => t.mesNeigeGrisFonce,
      EtatSujet.correct => t.mesNeigeGrise,
      // Plus claire que le gris moyen : c'est ce qu'on attend d'elle.
      EtatSujet.tropClair => null,
    },
  };
  final resultat = fond == null
      ? t.mesResultat(statue: rendu)
      : statue == EtatSujet.correct
      ? t.mesResultatMais(statue: rendu, neige: fond)
      : t.mesResultatEt(statue: rendu, neige: fond);
  return [mesure, ?effet, resultat].join(' ');
}

/// Sous le message : pendant la visée, le geste suivant ; sinon la netteté,
/// que seul le collimateur décide. [point] : ce qu'il vise.
String aideMesure(
  Textes t, {
  required Cible point,
  required bool vise,
  required bool memorisee,
}) {
  if (vise) return memorisee ? t.mesAideRevenir : t.mesAideMemoriser;
  return switch (point) {
    Cible.sujet => t.mesNetteteStatue,
    Cible.bord => t.mesNetteteBord,
    Cible.fond => t.mesNetteteNeige,
  };
}

/// État du viseur pour TalkBack : « Collimateur gauche : la statue ».
String valeurViseur(Textes t, int collimateur, Cible point) {
  return t.viseurCollimateur(
    collimateur: nomCollimateur(t, collimateur),
    vise: switch (point) {
      Cible.sujet => t.mesCibleStatue,
      Cible.bord => t.mesCibleBord,
      Cible.fond => t.mesCibleNeige,
    },
  );
}

/// « Brûlé : 12 % · Bouché : 0 % ».
String libelleParts(Textes t, double brulee, double bouchee) =>
    t.mesParts(brulee: _pourcent(t, brulee), bouchee: _pourcent(t, bouchee));

String _pourcent(Textes t, double part) => part > 0 && part < 0.01
    ? t.mesMoinsUnPourCent
    : t.pourcentage(valeur: '${(part * 100).round()}');

/// Réglage touché en A / Av : « 1/125 → 1/60 s ». [vitesse] : index dans la
/// table des vitesses.
String effetEnAv(Textes t, int vitesse) {
  final depart = expositionDeDepart.vitesse;
  final longue = libelleVitesse(vitesse, langue: t.langue);
  final courte = libelleVitesse(depart, court: true, langue: t.langue);
  return typographier(
    t.mesEffetEnAv(
      ouverture: libelleOuverture(expositionDeDepart.ouverture),
      iso: libelleIso(expositionDeDepart.iso, langue: t.langue),
      vitesse: vitesse == depart ? longue : '$courte → $longue',
    ),
    langue: t.langue,
  );
}

// ── Défi ──

/// « Photo 1 sur 3 ».
String numeroPhoto(Textes t, int photo, int total) =>
    t.photoNumero(numero: '${photo + 1}', total: '$total');

/// La photo à corriger, pour TalkBack.
String descriptionSansCorrection(Textes t, String description) =>
    t.mesPhotoSansCorrection(description: description);

/// Retour sur la [correction] validée, ou après « Voir la réponse »
/// ([montre]). [effet] : ce que devient la photo.
String retourDefi(
  Textes t,
  int correction,
  VerdictCorrection verdict,
  String effet, {
  required bool montre,
}) {
  final ecart = ecartIL(t, correction);
  // Aucune photo du Défi n'est réussie sans correction.
  final essai = correction == 0
      ? t.mesRetourSans(effet: effet)
      : montre
      ? t.mesRetourReponse(correction: ecart, effet: effet)
      : verdict == VerdictCorrection.bonne
      ? t.mesRetourBon(correction: ecart, effet: effet)
      : t.mesRetourRate(correction: ecart, effet: effet);
  final conseil = switch (verdict) {
    VerdictCorrection.mauvaisSens => t.mesCorrigerAutreSens,
    VerdictCorrection.tropPeu when correction != 0 => t.mesCorrigerPlus,
    VerdictCorrection.trop => t.mesCorrigerMoins,
    _ => null,
  };
  return [essai, ?conseil].join(' ');
}

// ── À savoir ──

List<PointASavoir> aSavoirDecouverte(Textes t) => pointsASavoir(t, [
  (t.mesSavoirGrisMoyenTitre, t.mesSavoirGrisMoyen),
  (t.mesSavoirEvaluativeTitre, t.mesSavoirEvaluative),
  (t.mesSavoirPondereeTitre, t.mesSavoirPonderee),
  (t.mesSavoirSpotTitre, t.mesSavoirSpot),
  (t.mesSavoirSelectiveTitre, t.mesSavoirSelective),
  (t.mesSavoirSpotCollimateurTitre, t.mesSavoirSpotCollimateur),
  (t.mesSavoirMemoriserTitre, t.mesSavoirMemoriser),
  (t.mesSavoirVisageTitre, t.mesSavoirVisage),
  (t.mesSavoirModeMTitre, t.mesSavoirModeM),
  (t.mesSavoirTelephoneTitre, t.mesSavoirTelephone),
]);

List<VoirAussi> voirAussiMesure(Textes t) => [
  (
    outil: OutilId.collimateurs,
    apport: t.mesVersCollimateurs,
    prereglage: null,
  ),
  (outil: OutilId.exposition, apport: t.mesVersExposition, prereglage: null),
  (
    outil: OutilId.raw,
    apport: t.mesVersRaw,
    prereglage: Prereglage(etapeRaw: EtapeRaw.rawContreJpeg),
  ),
  (outil: OutilId.priseDeVue, apport: t.mesVersPriseDeVue, prereglage: null),
];
