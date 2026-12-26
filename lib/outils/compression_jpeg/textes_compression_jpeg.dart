// Textes de l'outil « La compression JPEG » (fonctions pures, sans import
// Flutter, testées).

import '../../calcul/compression_jpeg.dart';
import '../../commun/format_nombres.dart';
import '../../commun/typographie.dart';
import '../../langues/langues.dart';
import '../exposition/textes_exposition.dart' show ecartIL;

const String titreEclaircir = '1. Éclaircissez la photo';
const String titreComparer = '2. Comparez RAW et JPEG';
const String titreCompression = '3. Changez la compression du JPEG';
final String titrePourquoi = typographier('Pourquoi ?');

/// Correction qui compense la prise : +4 IL, le bout du curseur.
const int correctionMax = -tiersPriseSombre;

/// « Jusqu'au bout : +4 IL ».
String detailCorrection(Textes t) =>
    typographier("Jusqu'au bout : ${ecartIL(t, correctionMax)}");

/// Sous la photo : ce que l'on voit et le geste suivant.
String legendeCompression(int correction) => typographier(switch (correction) {
  0 => 'Cette photo est beaucoup trop sombre. Éclaircissez-la avec le curseur.',
  < correctionMax => "Continuez jusqu'au bout du curseur.",
  _ => 'Photo éclaircie. Comparez RAW et JPEG (2).',
});

final String consigneComparer = typographier(
  'Glissez le trait sur la photo : RAW à gauche, JPEG à droite.',
);

String nomNiveau(NiveauCompression n) => switch (n) {
  NiveauCompression.legere => 'Légère',
  NiveauCompression.moyenne => 'Moyenne',
  NiveauCompression.forte => 'Forte',
};

/// Sous le choix de la compression : ce que montre le JPEG choisi.
String resultatCompression(NiveauCompression n, int correction) => typographier(
  correction < correctionMax
      ? "Éclaircissez d'abord la photo (1)."
      : switch (n) {
          NiveauCompression.legere =>
            "Presque comme le RAW. C'est le réglage à préférer si vous "
                'photographiez en JPEG.',
          NiveauCompression.moyenne =>
            'Des carrés et de fausses couleurs apparaissent.',
          NiveauCompression.forte =>
            "L'œil a perdu ses couleurs et les plumes leurs détails. Ce "
                'réglage est volontairement excessif.',
        },
);

/// Poids des trois fichiers intégrés (vérifiés par les tests).
final String poidsExtrait = typographier(
  'Poids de cet extrait : 5,3${espaceInsecable}Ko (légère), '
  '2,1${espaceInsecable}Ko (moyenne), 1,4${espaceInsecable}Ko (forte).',
);

final String explicationCompression = typographier(
  "Pour prendre moins de place, le JPEG jette les petites différences que "
  "l'œil remarque peu. Dans une photo très sombre, presque toutes les "
  'différences sont petites : beaucoup de détails disparaissent, et dans le '
  'noir on le remarque peu. En éclaircissant la photo, vous rendez cette '
  'perte bien visible. Le RAW, lui, a gardé ces détails. Sur une photo bien '
  'exposée, la perte se voit beaucoup moins. Même en RAW, éclaircir fait '
  "monter le bruit, qui n'est pas montré ici : mieux vaut bien exposer dès "
  'la prise de vue.',
);

/// Lu par TalkBack à la place de la photo.
final String descriptionExtrait = typographier(
  "tête d'un faucon de profil, agrandie. À gauche le RAW, à droite le JPEG.",
);
