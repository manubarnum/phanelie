// Textes de l'outil Balance des blancs (fonctions pures, sans import
// Flutter, testées). Espace fine insécable pour les milliers
// (« 5 500 K »), espace insécable avant l'unité et les deux-points.

import '../../calcul/balance_blancs.dart';
import '../../commun/format_nombres.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import 'photo_balance_blancs.dart' show PhotoPipette;

const _ins = espaceInsecable;

/// Écart de teinte en dessous duquel la dominante verte ou magenta ne se
/// voit pas.
const double _seuilTeinte = 0.2;

/// Nom d'un onglet de l'outil.
String nomModeOutil(Textes t, ModeBalanceBlancs m) => switch (m) {
  ModeBalanceBlancs.decouverte => t.modeDecouverte,
  ModeBalanceBlancs.defi => t.modeDefi,
  ModeBalanceBlancs.pipette => t.bbModePipette,
};

/// Nom d'un préréglage, avec majuscule : « Ampoule », « Néon ».
String nomPrereglage(Textes t, PrereglageLumiere p) => switch (p) {
  PrereglageLumiere.bougie => t.prereglageBougie,
  PrereglageLumiere.ampoule => t.prereglageAmpoule,
  PrereglageLumiere.neon => t.prereglageNeon,
  PrereglageLumiere.soleil => t.prereglageSoleil,
  PrereglageLumiere.flash => t.prereglageFlash,
  PrereglageLumiere.nuageux => t.prereglageNuageux,
  PrereglageLumiere.ombre => t.prereglageOmbre,
};

/// « 5 500 K », « 10 000 K ».
String libelleKelvin(Textes t, double kelvin) =>
    '${formaterEntier(kelvin.round(), langue: t.langue)}${_ins}K';

/// Pour TalkBack : « Réglage de l'appareil : 3 200 K, ampoule ».
String semantiqueReglage(
  Textes t,
  double kelvin,
  PrereglageLumiere? prereglage,
) => prereglage == null
    ? t.bbReglageLu(kelvin: libelleKelvin(t, kelvin))
    : t.bbReglageNommeLu(
        kelvin: libelleKelvin(t, kelvin),
        prereglage: nomLumiere(t, prereglage),
      );

/// Où l'on est : « en plein soleil (5 500 K) », « au flash (5 500 K) »,
/// « sous une lumière à 4 300 K ».
String _sousLumiere(Textes t, double kelvin, PrereglageLumiere? scene) {
  final k = libelleKelvin(t, kelvin);
  return switch (scene) {
    PrereglageLumiere.bougie => t.bbSousBougie(kelvin: k),
    PrereglageLumiere.ampoule => t.bbSousAmpoule(kelvin: k),
    PrereglageLumiere.neon => t.bbSousNeon(kelvin: k),
    PrereglageLumiere.soleil => t.bbSousSoleil(kelvin: k),
    PrereglageLumiere.flash => t.bbSousFlash(kelvin: k),
    PrereglageLumiere.nuageux => t.bbSousNuageux(kelvin: k),
    PrereglageLumiere.ombre => t.bbSousOmbre(kelvin: k),
    null => t.bbSousLibre(kelvin: k),
  };
}

/// « Réglage ampoule (3 200 K) », « Réglage à 4 300 K ».
String _reglage(Textes t, double kelvin, PrereglageLumiere? prereglage) {
  final k = libelleKelvin(t, kelvin);
  return prereglage == null
      ? t.bbReglage(kelvin: k)
      : t.bbReglageNomme(prereglage: nomLumiere(t, prereglage), kelvin: k);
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
  final reglage = _reglage(t, reglageK, prereglage);
  final lumiere = _sousLumiere(t, sceneK, scene);
  return switch (dominante(sceneK, reglageK)) {
    Dominante.neutre =>
      messageTeinte(t, teinteScene, teinteReglage) == null
          ? t.bbAccorde
          : t.bbTemperatureAccordee,
    Dominante.bleue => t.bbPhotoBleuit(reglage: reglage, lumiere: lumiere),
    Dominante.orange => t.bbPhotoOrange(reglage: reglage, lumiere: lumiere),
  };
}

/// Pourquoi : l'appareil compense la lumière qu'il croit avoir.
String? explicationBalance(Textes t, double sceneK, double reglageK) =>
    switch (dominante(sceneK, reglageK)) {
      Dominante.neutre => null,
      Dominante.bleue => t.bbPourquoiBleu,
      Dominante.orange => t.bbPourquoiOrange,
    };

/// Teinte restante (néon) : `null` si elle ne se voit pas.
String? messageTeinte(Textes t, double teinteScene, double teinteReglage) {
  final e = teinteScene - teinteReglage;
  if (e.abs() < _seuilTeinte) return null;
  return e > 0 ? t.bbDominanteVerte : t.bbDominanteMagenta;
}

/// Teinte du réglage, de −1 à +1, en crans de 0 à 10 : « Neutre »,
/// « Magenta 5 » (le réglage retire du vert), « Vert 3 ».
String libelleTeinte(Textes t, double teinte) {
  final n = (teinte.abs() * 10).round();
  if (n == 0) return t.bbTeinteNeutre;
  return teinte > 0
      ? t.bbTeinteMagenta(valeur: '$n')
      : t.bbTeinteVert(valeur: '$n');
}

// ── Mode Défi ──────────────────────────────────────────────────────────────

/// « Manche 2 sur 5 » ([manches] : 5, ou 3 depuis le parcours).
String libelleManche(Textes t, int numero, int manches) =>
    t.bbManche(numero: '$numero', total: '$manches');

/// « 12 mireds », « 1 mired », « 0 mired ».
String libelleMireds(Textes t, double m) {
  final n = m.round();
  return t.mireds(
    nombre: n,
    valeur: formaterEntier(n, langue: t.langue),
  );
}

/// Résultat d'une manche : « Votre réglage : 4 600 K, lumière : 4 200 K,
/// 400 K d'écart (21 mireds). »
String resultatManche(Textes t, double sceneK, double reglageK) {
  final reglage = libelleKelvin(t, reglageK),
      lumiere = libelleKelvin(t, sceneK);
  final ecartK = (reglageK - sceneK).abs();
  return ecartK.round() == 0
      ? t.bbResultatExact(reglage: reglage, lumiere: lumiere)
      : t.bbResultat(
          reglage: reglage,
          lumiere: lumiere,
          ecart: libelleKelvin(t, ecartK),
          mireds: libelleMireds(t, ecartDefiMired(sceneK, reglageK)),
        );
}

String nomNiveau(Textes t, NiveauDefi n) => switch (n) {
  NiveauDefi.excellent => t.bbNiveauExcellent,
  NiveauDefi.tresBien => t.niveauTresBien,
  NiveauDefi.bien => t.niveauBien,
  NiveauDefi.aTravailler => t.niveauATravailler,
};

/// « Écart moyen : 14 mireds ».
String libelleScore(Textes t, double score) =>
    t.bbScore(mireds: libelleMireds(t, score));

// ── Mode Pipette ───────────────────────────────────────────────────────────

/// Après une mesure : « Lumière estimée : environ 6 600 K, si l'appareil
/// était réglé sur soleil (5 500 K). »
String messagePipette(Textes t, double kelvin) => t.bbPipetteEstimation(
  kelvin: libelleKelvin(t, kelvin),
  soleil: libelleKelvin(t, PrereglageLumiere.soleil.kelvin),
);

/// La zone paraît grise sans l'être : la lumière estimée ([estimeK]) est
/// loin de la vraie ([lumiereK]).
String pipetteFauxNeutre(Textes t, double lumiereK, double estimeK) =>
    t.bbPipetteFauxNeutre(
      lumiere: libelleKelvin(t, lumiereK),
      estimee: libelleKelvin(t, estimeK),
    );

/// Nom d'une photo de la pipette.
String nomPhotoPipette(Textes t, PhotoPipette p) => switch (p) {
  PhotoPipette.chaude => t.bbPhotoChaude,
  PhotoPipette.froide => t.bbPhotoFroide,
};
