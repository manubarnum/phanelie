// Textes de l'outil « Du capteur à l'image » (fonctions pures, sans import
// Flutter, testées). Espace fine insécable pour les milliers
// (« 16 384 »), espace insécable avant « % », l'unité et les deux-points.

import '../../calcul/raw.dart';
import '../../commun/format_nombres.dart';
import '../../langues/langues.dart';
import '../exposition/textes_exposition.dart' show ecartIL;

String titreEtape(Textes t, EtapeRaw e) => switch (e) {
  EtapeRaw.photosites => t.rawPhotositesTitre,
  EtapeRaw.matriceBayer => t.rawBayerTitre,
  EtapeRaw.dematricage => t.rawDematricageTitre,
  EtapeRaw.balanceEtCouleurs => t.rawBalanceTitre,
  EtapeRaw.courbeGamma => t.rawCourbeTitre,
  EtapeRaw.rawContreJpeg => t.rawContreJpegTitre,
};

String explicationEtape(Textes t, EtapeRaw e) => switch (e) {
  EtapeRaw.photosites => t.rawPhotosites,
  EtapeRaw.matriceBayer => t.rawBayer,
  EtapeRaw.dematricage => t.rawDematricage,
  EtapeRaw.balanceEtCouleurs => t.rawBalance,
  EtapeRaw.courbeGamma => t.rawCourbe,
  EtapeRaw.rawContreJpeg => t.rawContreJpeg,
};

/// Niveaux d'un codage dans les ombres : « 8 bits sans courbe : 4 niveaux »,
/// « JPEG, 8 bits avec courbe : 34 niveaux », « RAW 14 bits : 256 niveaux ».
String libelleNiveaux(Textes t, NiveauxOmbres codage) {
  final nom = switch (codage) {
    NiveauxOmbres.sansCourbe8 => t.rawCodageSansCourbe,
    NiveauxOmbres.jpeg => t.rawCodageJpeg,
    NiveauxOmbres.raw12 => t.rawCodageRaw(bits: '12'),
    NiveauxOmbres.raw14 => t.rawCodageRaw(bits: '14'),
  };
  return t.rawNiveaux(
    codage: nom,
    niveaux: formaterEntier(codage.niveaux, langue: t.langue),
  );
}

/// « 50 % », « moins de 1 % » ; `null` pour une part nulle.
String? _pourcentage(Textes t, double part) {
  if (part <= 0) return null;
  final p = (part * 100).round();
  return p < 1 ? t.rawMoinsUnPourCent : t.pourcentage(valeur: '$p');
}

/// Part des photosites saturés : « Aucun photosite saturé », « Moins de
/// 1 % des photosites saturés », « 12 % des photosites saturés ».
String libelleSaturation(Textes t, double part) {
  final p = _pourcentage(t, part);
  return p == null ? t.rawAucunSature : t.rawSatures(part: p);
}

/// Légende de la page 1 : « (hachurés) » seulement s'il y en a.
String legendePhotosites(Textes t, double partSaturee) {
  final saturation = libelleSaturation(t, partSaturee);
  final legende = partSaturee > 0
      ? t.rawLegendeSatures(saturation: saturation)
      : t.rawLegendeAucunSature(saturation: saturation);
  return '$legende ${t.rawAideZoom}';
}

/// Pour TalkBack : « Le dématriçage : extrait « Briques » agrandi. ».
String semantiqueExtrait(Textes t, EtapeRaw e, String nomExtrait) =>
    t.rawExtraitLu(page: titreEtape(t, e), extrait: nomExtrait);

/// Méthode de la page Dématriçage ; `null` : la mosaïque brute.
String nomMethode(Textes t, Dematricage? m) => switch (m) {
  null => t.rawMosaique,
  Dematricage.plusProcheVoisin => t.rawPlusProcheVoisin,
  Dematricage.bilineaire => t.rawBilineaire,
};

String legendeMethode(Textes t, Dematricage? m) => switch (m) {
  null => t.rawLegendeMosaique,
  Dematricage.plusProcheVoisin => t.rawLegendePlusProche,
  Dematricage.bilineaire => t.rawLegendeBilineaire,
};

/// Dosage de la courbe tonale (0 à 1) : « Aucune (linéaire) », « 50 % »,
/// « Complète (sRGB) ».
String libelleCourbe(Textes t, double dosage) {
  final p = (dosage * 100).round();
  if (p <= 0) return t.rawCourbeAucune;
  if (p >= 100) return t.rawCourbeComplete;
  return t.pourcentage(valeur: '$p');
}

/// « Gris moyen (18 %) affiché à 118 sur 255 ».
String libelleGrisMoyen(Textes t, double dosage) =>
    t.rawGrisMoyen(valeur: '${(courbeTonale(0.18, dosage) * 255).round()}');

String nomFormat(FormatFichier f) => switch (f) {
  FormatFichier.raw => 'RAW',
  FormatFichier.jpeg => 'JPEG',
};

/// « Jusqu'au bout : −1 IL 1/3 ».
String detailCorrection(Textes t) =>
    t.rawJusquAuBout(ecart: ecartIL(t, -tiersPrise));

/// Sous la photo : ce que l'on voit et le geste suivant.
String legendeRawJpeg(Textes t, int correction) {
  if (correction == 0) {
    return t.rawPhotoRatee;
  }
  if (correction != -tiersPrise) return t.rawContinuez;
  return t.rawPhotoCorrigee;
}

/// Sous les boutons RAW et JPEG : ce que montre le fichier choisi.
/// [partPerdue] : part des pixels écrêtés dans le JPEG.
String resultatRawJpeg(
  Textes t,
  FormatFichier format,
  int correction,
  double partPerdue,
) {
  if (correction != -tiersPrise) return t.rawDAbord;
  if (format == FormatFichier.raw) {
    return t.rawResultatRaw;
  }
  final p = _pourcentage(t, partPerdue);
  return p == null ? t.rawResultatJpeg : t.rawResultatJpegPart(part: p);
}
