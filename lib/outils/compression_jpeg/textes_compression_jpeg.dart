// Textes de l'outil « La compression JPEG » (fonctions pures, sans import
// Flutter, testées).

import '../../calcul/compression_jpeg.dart';
import '../../langues/langues.dart';
import '../exposition/textes_exposition.dart' show ecartIL;

/// Correction qui compense la prise : +4 IL, le bout du curseur.
const int correctionMax = -tiersPriseSombre;

/// « Jusqu'au bout : +4 IL ».
String detailCorrection(Textes t) =>
    t.jpegCorrectionDetail(ecart: ecartIL(t, correctionMax));

/// Sous la photo : ce que l'on voit et le geste suivant.
String legendeCompression(Textes t, int correction) => switch (correction) {
  0 => t.jpegLegendeDepart,
  < correctionMax => t.jpegLegendeSuite,
  _ => t.jpegLegendeFin,
};

String nomNiveau(Textes t, NiveauCompression n) => switch (n) {
  NiveauCompression.legere => t.jpegLegere,
  NiveauCompression.moyenne => t.jpegMoyenne,
  NiveauCompression.forte => t.jpegForte,
};

/// Sous le choix de la compression : ce que montre le JPEG choisi.
String resultatCompression(Textes t, NiveauCompression n, int correction) =>
    correction < correctionMax
    ? t.jpegResultatAvant
    : switch (n) {
        NiveauCompression.legere => t.jpegResultatLegere,
        NiveauCompression.moyenne => t.jpegResultatMoyenne,
        NiveauCompression.forte => t.jpegResultatForte,
      };
