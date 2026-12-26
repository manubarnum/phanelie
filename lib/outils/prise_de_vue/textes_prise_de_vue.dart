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
String dureeReelle(double t) =>
    t < 0.3 ? '1/${(1 / t).round()}${_ins}s' : '${formaterDecimal(t)}${_ins}s';

/// Sensibilité réelle : « ISO 1 250 ».
String isoReel(num iso) => 'ISO$_ins${formaterReglage(iso.round())}';

/// Réglages réels d'une photo sur une ligne : « f/1.8 · 1/50 s · ISO 1 250 »,
/// typographiés : « f/1.8 » ne se coupe pas en fin de ligne.
String libelleReglagesPhoto(ReglagesPhoto r) => typographier(
  '${ouvertureReelle(r.ouverture)} · ${dureeReelle(r.dureeS)} · '
  '${isoReel(r.iso)}',
);

/// Sous la photo quand ses données ne donnent pas les réglages.
const String reglagesInconnus =
    'Ce téléphone n’indique pas les réglages de la photo$_ins: les '
    'simulations ne sont pas possibles.';

/// Sous l'examen de la photo : un choix que la simulation ne montre pas.
final String rawOuJpeg = typographier(
  'RAW ou JPEG ? Ce choix se fait avant la photo : le RAW garde plus de '
  'détails à récupérer ensuite.',
);

/// Sous [rawOuJpeg] : l'outil RAW, à la page qui compare les deux.
const VoirAussi lienRawOuJpeg = (
  outil: OutilId.raw,
  apport: 'comparer RAW et JPEG',
  prereglage: Prereglage(etapeRaw: EtapeRaw.rawContreJpeg),
);

/// Écart d'exposition de la simulation avec la photo.
String libelleEcartPhoto(Textes t, int tiers) => switch (tiers.sign) {
  1 => '${ecartIL(t, tiers)}$_ins: plus claire que la photo',
  -1 => '${ecartIL(t, tiers)}$_ins: plus sombre que la photo',
  _ => 'Même exposition que la photo',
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
      'ISO au maximum$_ins: il manque ${quantiteIL(t, p.ecartEnTiers)} de '
          'lumière pour ces réglages. Ouvrez davantage ou posez plus '
          'longtemps.'
    else if (p.ecartEnTiers > 0 && choisie.iso == 0)
      'ISO au minimum$_ins: ${quantiteIL(t, p.ecartEnTiers)} de lumière en trop '
          'pour ces réglages. Fermez davantage ou posez moins longtemps.',
    // Un ciel brûlé reste un aplat gris en baissant l'exposition : sans
    // cette remarque, on croirait que sous-exposer ne sauve rien.
    if (p.ecartEnTiers < 0)
      'Les zones déjà brûlées sur la photo restent sans détail$_ins: une '
          'vraie photo moins exposée les garderait.',
    if (p.rayonFlou > 0)
      switch (detourage) {
        null => 'Détourage du sujet…',
        EtatDetourage.sujet =>
          'Flou de l’arrière-plan simulé comme sur un appareil plein '
              'format, en portrait serré. Un reflex APS-C en donne un peu '
              'moins, et le téléphone presque pas.',
        EtatDetourage.aucunSujet =>
          'Aucun sujet au premier plan$_ins: le flou de l’arrière-plan n’est '
              'pas simulé.',
        EtatDetourage.indisponible =>
          'Détourage indisponible pour l’instant (module Google téléchargé à '
              'la première utilisation, réseau requis)$_ins: le flou de '
              'l’arrière-plan n’est pas simulé.',
        EtatDetourage.echec =>
          'Le détourage n’a pas fonctionné$_ins: le flou de l’arrière-plan '
              'n’est pas simulé.',
      },
    if (p.vitesseNonSimulable)
      'Plus rapide que la photo (${dureeReelle(reel.dureeS)})$_ins: un '
          'mouvement déjà flou ne peut pas être figé après coup. Il faut '
          'régler la vitesse à la prise de vue.'
    else if (p.images == 1 && choisie.vitesse > reel.versExposition().vitesse)
      // Pose plus longue que la photo, mais d'une seule image du viseur.
      'Trop court pour être simulé$_ins: essayez '
          '${libelleVitesse(vitessePoseLongueMin(dureeImageS: p.dureeImageS))} '
          'ou plus long.',
    if (p.images > 1 && images < 2)
      'Ce téléphone ne fournit pas les images du viseur$_ins: la pose longue '
          'n’est pas simulée.'
    else if (p.images > images || p.rafalePlafonnee)
      'Pose longue simulée sur '
          '${formaterDecimal(images * p.dureeImageS)}${_ins}s au plus '
          '($images images du viseur).',
    // Les images du viseur écrêtent les lumières fortes : moyennées, leurs
    // traînées sont moins vives que sur une vraie pose (revue du socle, § 3).
    if (p.images > 1 && images >= 2)
      'Une vraie pose longue garde des traînées de lumière plus vives '
          '(phares, lampadaires)$_ins: les images du viseur écrêtent les '
          'lumières fortes.',
  ];
}

/// Rappel, sous les réglages, du filtre ND repris du calculateur ([tiers]
/// en tiers d'IL).
String texteFiltreNd(Textes t, int tiers) =>
    'Filtre ${libelleFiltreNd(t, tiers)} repris du calculateur, compté dans '
    'l’exposition simulée.';

/// Rappel, sous les réglages, de leur origine.
String texteOrigine(OrigineReglages origine) => switch (origine) {
  OrigineReglages.calculateur =>
    'Ouverture et vitesse reprises du calculateur, ISO ajusté à '
        'l’exposition de la photo.',
  OrigineReglages.profondeur =>
    'Ouverture reprise de la profondeur de champ, ISO ajusté à l’exposition '
        'de la photo.',
  OrigineReglages.fiche =>
    'Réglage repris de la fiche, ISO ajusté à l’exposition de la photo.',
};

/// Message à la place du viseur ; `null` quand le viseur s'affiche.
String? messageEtatPriseDeVue(EtatPriseDeVue etat) => switch (etat) {
  EtatPriseDeVue.refusee =>
    'Phanélie n’a pas accès à l’appareil photo. Autorisez-le dans les '
        'réglages du téléphone (Applications › Phanélie › Autorisations), '
        'puis réessayez.',
  EtatPriseDeVue.aucuneCamera =>
    'Ce téléphone n’a pas d’appareil photo utilisable.',
  EtatPriseDeVue.erreur =>
    'L’appareil photo n’a pas pu démarrer. Fermez les autres applis qui '
        'l’utilisent, puis réessayez.',
  EtatPriseDeVue.fermee ||
  EtatPriseDeVue.ouverture ||
  EtatPriseDeVue.prete => null,
};

/// Message après « Enregistrer » : de la simulation, ou de la [photo] du
/// téléphone.
String messageEnregistrement(ResultatEnregistrement r, {bool photo = false}) =>
    switch (r) {
      ResultatEnregistrement.enregistre =>
        '${photo ? 'Photo enregistrée' : 'Simulation enregistrée'} dans la '
            'galerie (Images › Phanelie).',
      ResultatEnregistrement.ancienAndroid =>
        'L’enregistrement demande Android 10 ou plus. Utilisez Partager.',
      ResultatEnregistrement.echec =>
        'L’enregistrement n’a pas pu se faire. Réessayez.',
    };

/// Message après un partage qui n'a pas abouti.
const String messagePartageEchec = 'Le partage n’a pas pu se faire. Réessayez.';

/// Pendant le calcul de la simulation à enregistrer ou à partager
/// (plusieurs secondes sur un téléphone).
const String calculImage = 'Calcul de l’image…';

/// Pendant la prise : les images du viseur, puis la photo, demandent
/// jusqu'à deux secondes.
const String neBougezPas = 'Ne bougez pas…';

/// Message quand la photo n'a pas pu être prise.
const String messagePriseEchec = 'La photo n’a pas pu être prise. Réessayez.';

/// Remarque quand la rafale n'a pas le cadre de la photo (E12) : le
/// détourage, fait sur la photo, ne tomberait pas au bon endroit.
const String remarqueCadreRafale =
    'Le viseur n’a pas le même cadre que la photo$_ins: le flou de '
    'l’arrière-plan n’est pas simulé en pose longue.';
