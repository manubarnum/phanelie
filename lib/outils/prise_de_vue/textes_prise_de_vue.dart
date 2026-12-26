// Textes de l'outil Prise de vue (fonctions pures, sans import Flutter,
// testées). Ouvertures notées « f/1.8 » comme sur les objectifs ; virgule
// décimale ailleurs ; espace fine insécable pour les milliers.

import '../../calcul/exposition.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/prereglage.dart';
import '../../calcul/prise_de_vue.dart';
import '../../calcul/raw.dart' show EtapeRaw;
import '../../commun/a_savoir.dart';
import '../../commun/format_nombres.dart';
import '../../commun/typographie.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../exposition/textes_exposition.dart' show ecartIL;

const _ins = espaceInsecable;

/// Ouverture réelle : « f/1.8 », « f/8 ».
String ouvertureReelle(double n) => formaterOuverture(n);

/// Durée de pose réelle : « 1/1600 s » sous 0,3 s, sinon « 0,5 s », « 2 s ».
String dureeReelle(Textes t, double dureeS) => dureeS < 0.3
    ? '1/${(1 / dureeS).round()}${_ins}s'
    : '${formaterDecimal(dureeS, langue: t.langue)}${_ins}s';

/// Sensibilité réelle : « ISO 1 250 ».
String isoReel(Textes t, num iso) =>
    'ISO$_ins${formaterReglage(iso.round(), langue: t.langue)}';

/// Réglages réels d'une photo sur une ligne : « f/1.8 · 1/50 s · ISO 1 250 »,
/// typographiés : « f/1.8 » ne se coupe pas en fin de ligne.
String libelleReglagesPhoto(Textes t, ReglagesPhoto r) => typographier(
  '${ouvertureReelle(r.ouverture)} · ${dureeReelle(t, r.dureeS)} · '
  '${isoReel(t, r.iso)}',
  langue: t.langue,
);

/// Sous « RAW ou JPEG ? » : l'outil RAW, à la page qui compare les deux.
VoirAussi lienRawOuJpeg(Textes t) => (
  outil: OutilId.raw,
  apport: t.pdvVersRaw,
  prereglage: const Prereglage(etapeRaw: EtapeRaw.rawContreJpeg),
);

/// Écart d'exposition de la simulation avec la photo.
String libelleEcartPhoto(Textes t, int tiers) => switch (tiers.sign) {
  1 => t.pdvPlusClaire(ecart: ecartIL(t, tiers)),
  -1 => t.pdvPlusSombre(ecart: ecartIL(t, tiers)),
  _ => t.pdvMemeExposition,
};

/// Remarques sur ce que la simulation ne peut pas montrer. [images] est le
/// nombre d'images du viseur réellement moyennées ; [choisie], les réglages
/// simulés (ISO en butée) ; [detourage], `null` tant qu'il est en cours.
List<String> remarquesSimulation(
  Textes t,
  ParametresSimulation p, {
  required ReglagesPhoto reel,
  required Exposition choisie,
  required int images,
  EtatDetourage? detourage,
}) {
  return [
    if (p.ecartEnTiers < 0 && choisie.iso == Reglage.iso.indexMax)
      t.pdvIsoMaximum(quantite: quantiteIL(t, p.ecartEnTiers))
    else if (p.ecartEnTiers > 0 && choisie.iso == 0)
      t.pdvIsoMinimum(quantite: quantiteIL(t, p.ecartEnTiers)),
    // Un ciel brûlé reste un aplat gris en baissant l'exposition : sans
    // cette remarque, on croirait que sous-exposer ne sauve rien.
    if (p.ecartEnTiers < 0) t.pdvZonesBrulees,
    if (p.rayonFlou > 0)
      switch (detourage) {
        null => t.pdvDetourageEnCours,
        EtatDetourage.sujet => t.pdvFlouSimule,
        EtatDetourage.aucunSujet => t.pdvAucunSujet,
        EtatDetourage.indisponible => t.pdvDetourageIndisponible,
        EtatDetourage.echec => t.pdvDetourageEchec,
      },
    if (p.vitesseNonSimulable)
      t.pdvVitesseNonSimulable(duree: dureeReelle(t, reel.dureeS))
    else if (p.images == 1 && choisie.vitesse > reel.versExposition().vitesse)
      // Pose plus longue que la photo, mais d'une seule image du viseur.
      t.pdvPoseTropCourte(
        duree: libelleVitesse(
          vitessePoseLongueMin(dureeImageS: p.dureeImageS),
          langue: t.langue,
        ),
      ),
    if (p.images > 1 && images < 2)
      t.pdvSansRafale
    else if (p.images > images || p.rafalePlafonnee)
      t.pdvPoseLongue(
        duree: formaterDecimal(images * p.dureeImageS, langue: t.langue),
        images: '$images',
      ),
    // Les images du viseur écrêtent les lumières fortes : moyennées, leurs
    // traînées sont moins vives que sur une vraie pose (revue du socle, § 3).
    if (p.images > 1 && images >= 2) t.pdvTrainees,
  ];
}

/// Rappel, sous les réglages, du filtre ND repris du calculateur ([tiers]
/// en tiers d'IL).
String texteFiltreNd(Textes t, int tiers) =>
    t.pdvFiltreNd(filtre: libelleFiltreNd(t, tiers));

/// Rappel, sous les réglages, de leur origine.
String texteOrigine(Textes t, OrigineReglages origine) => switch (origine) {
  OrigineReglages.calculateur => t.pdvOrigineCalculateur,
  OrigineReglages.profondeur => t.pdvOrigineProfondeur,
  OrigineReglages.fiche => t.pdvOrigineFiche,
};

/// Message à la place du viseur ; `null` quand le viseur s'affiche.
String? messageEtatPriseDeVue(Textes t, EtatPriseDeVue etat) => switch (etat) {
  EtatPriseDeVue.refusee => t.pdvRefusee,
  EtatPriseDeVue.aucuneCamera => t.pdvAucuneCamera,
  EtatPriseDeVue.erreur => t.pdvErreur,
  EtatPriseDeVue.fermee ||
  EtatPriseDeVue.ouverture ||
  EtatPriseDeVue.prete => null,
};

/// Message après « Enregistrer » : de la simulation, ou de la [photo] du
/// téléphone.
String messageEnregistrement(
  Textes t,
  ResultatEnregistrement r, {
  bool photo = false,
}) => switch (r) {
  ResultatEnregistrement.enregistre =>
    photo ? t.pdvPhotoEnregistree : t.pdvSimulationEnregistree,
  ResultatEnregistrement.ancienAndroid => t.pdvAncienAndroid,
  ResultatEnregistrement.echec => t.pdvEnregistrementEchec,
};
