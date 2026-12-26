// Textes de l'outil Balance des blancs (fonctions pures, sans import
// Flutter, testées). Espace fine insécable pour les milliers
// (« 5 500 K »), espace insécable avant l'unité et les deux-points.

import '../../calcul/balance_blancs.dart';
import '../../commun/format_nombres.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';

const _ins = espaceInsecable;

/// Écart de teinte en dessous duquel la dominante verte ou magenta ne se
/// voit pas.
const double _seuilTeinte = 0.2;

/// Nom d'un onglet de l'outil.
String nomModeOutil(ModeBalanceBlancs m) => switch (m) {
  ModeBalanceBlancs.decouverte => 'Découverte',
  ModeBalanceBlancs.defi => 'Défi',
  ModeBalanceBlancs.pipette => 'Pipette',
};

/// Nom d'un préréglage, avec majuscule : « Ampoule », « Néon ».
String nomPrereglage(Textes t, PrereglageLumiere p) {
  final nom = nomLumiere(t, p);
  return nom[0].toUpperCase() + nom.substring(1);
}

/// « 5 500 K », « 10 000 K ».
String libelleKelvin(double kelvin) =>
    '${formaterEntier(kelvin.round())}${_ins}K';

/// Pour TalkBack : « Réglage de l'appareil : 3 200 K, ampoule ».
String semantiqueReglage(
  Textes t,
  double kelvin,
  PrereglageLumiere? prereglage,
) =>
    'Réglage de l’appareil$_ins: ${libelleKelvin(kelvin)}'
    '${prereglage == null ? '' : ', ${nomLumiere(t, prereglage)}'}';

/// Où l'on est : « en plein soleil (5 500 K) », « au flash (5 500 K) »,
/// « sous une lumière à 4 300 K ».
String _sousLumiere(double kelvin, PrereglageLumiere? scene) {
  final k = libelleKelvin(kelvin);
  return switch (scene) {
    PrereglageLumiere.bougie => 'à la bougie ($k)',
    PrereglageLumiere.ampoule => 'sous une ampoule ($k)',
    PrereglageLumiere.neon => 'sous un néon ($k)',
    PrereglageLumiere.soleil => 'en plein soleil ($k)',
    PrereglageLumiere.flash => 'au flash ($k)',
    PrereglageLumiere.nuageux => 'par temps nuageux ($k)',
    PrereglageLumiere.ombre => 'à l’ombre ($k)',
    null => 'sous une lumière à $k',
  };
}

/// « Réglage ampoule (3 200 K) », « Réglage à 4 300 K ».
String _reglage(Textes t, double kelvin, PrereglageLumiere? prereglage) {
  final k = libelleKelvin(kelvin);
  return prereglage == null
      ? 'Réglage à $k'
      : 'Réglage ${nomLumiere(t, prereglage)} ($k)';
}

/// Message principal : « Réglage ampoule (3 200 K) en plein soleil
/// (5 500 K) : la photo bleuit. »
///
/// [scene] et [prereglage] nomment la lumière et le réglage quand ils
/// viennent d'un préréglage (`null` pour une valeur libre) : deux
/// préréglages peuvent avoir les mêmes kelvins (soleil et flash). Les
/// teintes vont de −1 (vert) à +1 (magenta).
String messageBalance(
  Textes t, {
  required double sceneK,
  PrereglageLumiere? scene,
  double teinteScene = 0,
  required double reglageK,
  PrereglageLumiere? prereglage,
  double teinteReglage = 0,
}) {
  final debut =
      '${_reglage(t, reglageK, prereglage)} '
      '${_sousLumiere(sceneK, scene)}';
  return switch (dominante(sceneK, reglageK)) {
    Dominante.neutre =>
      messageTeinte(teinteScene, teinteReglage) == null
          ? 'Réglage accordé à la lumière$_ins: les blancs restent blancs.'
          : 'Température accordée à la lumière$_ins: '
                'reste la teinte à corriger.',
    Dominante.bleue => '$debut$_ins: la photo bleuit.',
    Dominante.orange => '$debut$_ins: la photo vire à l’orange.',
  };
}

/// Pourquoi : l'appareil compense la lumière qu'il croit avoir.
String? explicationBalance(double sceneK, double reglageK) =>
    switch (dominante(sceneK, reglageK)) {
      Dominante.neutre => null,
      Dominante.bleue =>
        'L’appareil croit la lumière plus chaude qu’elle n’est et ajoute '
            'du bleu pour la compenser.',
      Dominante.orange =>
        'L’appareil croit la lumière plus froide qu’elle n’est et ajoute '
            'de l’orange pour la compenser.',
    };

/// Teinte restante (néon) : `null` si elle ne se voit pas.
String? messageTeinte(double teinteScene, double teinteReglage) {
  final e = teinteScene - teinteReglage;
  if (e.abs() < _seuilTeinte) return null;
  return e > 0
      ? 'Dominante verte$_ins: poussez la teinte vers le magenta.'
      : 'Dominante magenta$_ins: poussez la teinte vers le vert.';
}

/// Teinte du réglage, de −1 à +1, en crans de 0 à 10 : « Neutre »,
/// « Magenta 5 » (le réglage retire du vert), « Vert 3 ».
String libelleTeinte(double teinte) {
  final n = (teinte.abs() * 10).round();
  if (n == 0) return 'Neutre';
  return teinte > 0 ? 'Magenta $n' : 'Vert $n';
}

/// Sous le curseur de l'appareil : les préréglages varient selon les
/// marques, et certains boîtiers n'ont pas de réglage en kelvins.
const String aideReglageAppareil =
    'Valeurs moyennes$_ins: chaque marque a les siennes. Pas de réglage en '
    'kelvins sur votre appareil$_ins? Photographiez en RAW$_ins: la '
    'température se choisit au développement.';

/// La balance automatique, réglage de la plupart des débutants.
const String aideBalanceAuto =
    'En automatique, l’appareil devine la lumière d’après la photo. Il se '
    'trompe surtout quand une couleur domine$_ins: coucher de soleil, mur '
    'orange, forêt.';

// ── Mode Défi ──────────────────────────────────────────────────────────────

/// « Manche 2 sur 5 » ([manches] : 5, ou 3 depuis le parcours).
String libelleManche(int numero, int manches) => 'Manche $numero sur $manches';

/// « 12 mireds », « 1 mired », « 0 mired ».
String libelleMireds(double m) {
  final n = m.round();
  return '${formaterEntier(n)}${_ins}mired${n > 1 ? 's' : ''}';
}

/// Résultat d'une manche : « Votre réglage : 4 600 K, lumière : 4 200 K,
/// 400 K d'écart (21 mireds). »
String resultatManche(double sceneK, double reglageK) {
  final debut =
      'Votre réglage$_ins: ${libelleKelvin(reglageK)}, '
      'lumière$_ins: ${libelleKelvin(sceneK)}';
  final ecartK = (reglageK - sceneK).abs();
  if (ecartK.round() == 0) return '$debut, dans le mille$_ins!';
  return '$debut, ${libelleKelvin(ecartK)} d’écart '
      '(${libelleMireds(ecartDefiMired(sceneK, reglageK))}).';
}

String nomNiveau(NiveauDefi n) => switch (n) {
  NiveauDefi.excellent => 'Œil de lynx$_ins!',
  NiveauDefi.tresBien => 'Très bien',
  NiveauDefi.bien => 'Bien',
  NiveauDefi.aTravailler => 'À travailler',
};

/// « Écart moyen : 14 mireds ».
String libelleScore(double score) =>
    'Écart moyen$_ins: ${libelleMireds(score)}';

/// Pourquoi le score est en mireds.
const String explicationMireds =
    'Le mired (un million divisé par les kelvins) mesure l’écart comme '
    'l’œil le voit$_ins: 300${_ins}K d’écart se voient bien plus vers '
    '3\u202F000${_ins}K que vers 7\u202F000${_ins}K.';

// ── Mode Pipette ───────────────────────────────────────────────────────────

const String aidePipette =
    'Touchez une zone qui devrait être blanche ou grise$_ins: un mur, une '
    'marche, une pierre.';

/// Après une mesure : « Lumière estimée : environ 6 600 K, si l'appareil
/// était réglé sur soleil (5 500 K). »
String messagePipette(double kelvin) =>
    'Lumière estimée$_ins: environ ${libelleKelvin(kelvin)}, si l’appareil '
    'était réglé sur soleil '
    '(${libelleKelvin(PrereglageLumiere.soleil.kelvin)}).';

const String pipetteNeutralisee =
    'La zone touchée est devenue neutre, et toute la photo avec elle.';

const String pipetteTropColoree =
    'Cette zone est trop colorée pour être un gris$_ins: la correction '
    'fausse les couleurs. Essayez un blanc ou un gris.';

/// La zone paraît grise sans l'être : la lumière estimée ([estimeK]) est
/// loin de la vraie ([lumiereK]).
String pipetteFauxNeutre(double lumiereK, double estimeK) =>
    'Cette zone paraît grise, mais elle est colorée (un ciel bleu sous une '
    'lumière chaude, par exemple). La lumière est à '
    '${libelleKelvin(lumiereK)}, pas à ${libelleKelvin(estimeK)}$_ins: la '
    'correction fausse toute la photo. Essayez un mur ou une marche.';

const String pipetteBrulee =
    'Zone brûlée (blanc pur)$_ins: sa couleur n’est plus fiable. Essayez un '
    'gris ou un blanc moins lumineux.';

const String pipetteTropSombre =
    'Zone trop sombre pour mesurer sa couleur$_ins: essayez plus clair.';

const String explicationPipette =
    'C’est le principe de la balance des blancs personnalisée$_ins: on '
    'photographie une charte grise sous la lumière de la scène, et '
    'l’appareil calcule la correction qui la rend neutre. Attention aux '
    'blancs crème ou aux pelages$_ins: ils ne sont pas tout à fait neutres, '
    'et la correction refroidit alors toute la photo.';
