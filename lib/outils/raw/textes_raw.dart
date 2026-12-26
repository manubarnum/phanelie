// Textes de l'outil « Du capteur à l'image » (fonctions pures, sans import
// Flutter, testées). Espace fine insécable pour les milliers
// (« 16 384 »), espace insécable avant « % », l'unité et les deux-points.

import '../../calcul/raw.dart';
import '../../commun/format_nombres.dart';
import '../../langues/langues.dart';
import '../exposition/textes_exposition.dart' show ecartIL;

const _ins = espaceInsecable;

String titreEtape(EtapeRaw e) => switch (e) {
  EtapeRaw.photosites => 'Les photosites',
  EtapeRaw.matriceBayer => 'La matrice de Bayer',
  EtapeRaw.dematricage => 'Le dématriçage',
  EtapeRaw.balanceEtCouleurs => 'La balance des blancs',
  EtapeRaw.courbeGamma => 'La courbe tonale',
  EtapeRaw.rawContreJpeg => 'RAW contre JPEG',
};

String explicationEtape(EtapeRaw e) => switch (e) {
  EtapeRaw.photosites =>
    'Le capteur est une grille de photosites. Chacun compte la lumière '
        'qu’il reçoit pendant la pose, sans en voir la couleur. Quand il est '
        'plein, il sature$_ins: toute lumière en plus est perdue, c’est une '
        'haute lumière brûlée. Le blanc de l’écran arrive environ 1${_ins}IL '
        'avant$_ins: c’est la marge du RAW (page 6).',
  EtapeRaw.matriceBayer =>
    'Pour voir les couleurs, chaque photosite est coiffé d’un filtre rouge, '
        'vert ou bleu, en damier$_ins: sur presque tous les appareils, c’est '
        'la matrice de Bayer. Chaque photosite '
        'ne mesure donc qu’une seule couleur. Le vert compte double, comme '
        'pour l’œil, plus sensible au vert.',
  EtapeRaw.dematricage =>
    'Pour obtenir une couleur complète à chaque pixel, l’appareil devine '
        'les deux couleurs qui manquent à partir des photosites '
        'voisins$_ins: c’est le dématriçage. Sur les détails fins, la '
        'devinette se trompe$_ins: des fausses couleurs et du moiré '
        'apparaissent. Les appareils emploient des méthodes plus fines, et '
        'souvent un filtre qui adoucit l’image avant le capteur.',
  EtapeRaw.balanceEtCouleurs =>
    'Les données brutes sont verdâtres$_ins: les photosites verts captent '
        'plus de lumière que les rouges et les bleus. L’appareil multiplie le '
        'rouge et le bleu pour que les blancs redeviennent blancs, selon la '
        'lumière de la scène$_ins: c’est la balance des blancs. Dans un RAW, '
        'elle n’est qu’une indication$_ins: on la change après coup sans '
        'rien perdre.',
  EtapeRaw.courbeGamma =>
    'Les photosites comptent la lumière de façon linéaire$_ins: deux fois '
        'plus de lumière, deux fois plus de signal. L’œil, lui, distingue '
        'bien mieux les nuances dans les ombres. Affichées telles quelles, '
        'les valeurs donnent une image sombre et terne$_ins; l’appareil '
        'applique une courbe (gamma) qui éclaircit les ombres et les tons '
        'moyens.',
  EtapeRaw.rawContreJpeg =>
    'Imaginez deux verres que l’on remplit de lumière. Le JPEG est le petit '
        'verre$_ins: ce qui déborde est perdu dès l’enregistrement. '
        'Assombrir la photo ne le fait pas revenir. Le RAW est un verre plus '
        'grand, avec environ 1${_ins}IL de marge$_ins: les détails sont '
        'encore dans le fichier. Au-delà de cette marge, le RAW déborde '
        'aussi. Sur une photo trop sombre, il garde aussi plus de détails.',
};

/// Niveaux d'un codage dans les ombres : « 8 bits sans courbe : 4 niveaux »,
/// « JPEG, 8 bits avec courbe : 34 niveaux », « RAW 14 bits : 256 niveaux ».
String libelleNiveaux(NiveauxOmbres codage) {
  final nom = switch (codage) {
    NiveauxOmbres.sansCourbe8 => '8${_ins}bits sans courbe',
    NiveauxOmbres.jpeg => 'JPEG, 8${_ins}bits avec courbe',
    NiveauxOmbres.raw12 => 'RAW 12${_ins}bits',
    NiveauxOmbres.raw14 => 'RAW 14${_ins}bits',
  };
  return '$nom$_ins: ${formaterEntier(codage.niveaux)} niveaux';
}

/// « 50 % », « moins de 1 % » ; `null` pour une part nulle.
String? _pourcentage(double part) {
  if (part <= 0) return null;
  final p = (part * 100).round();
  return p < 1 ? 'Moins de 1$_ins%' : '$p$_ins%';
}

/// Part des photosites saturés : « Aucun photosite saturé », « Moins de
/// 1 % des photosites saturés », « 12 % des photosites saturés ».
String libelleSaturation(double part) {
  final p = _pourcentage(part);
  return p == null ? 'Aucun photosite saturé' : '$p des photosites saturés';
}

/// Légende de la page 1 : « (hachurés) » seulement s'il y en a.
String legendePhotosites(double partSaturee) =>
    '${libelleSaturation(partSaturee)}'
    '${partSaturee > 0 ? ' (hachurés)' : ''}. $aideZoom';

/// Pour TalkBack : « Le dématriçage : extrait « Briques » agrandi. ».
String semantiqueExtrait(EtapeRaw e, String nomExtrait) =>
    '${titreEtape(e)}$_ins: extrait «$_ins$nomExtrait$_ins» agrandi.';

const String legendeNiveaux =
    'Les ombres (le 1/64 le plus sombre de la plage) éclaircies pour '
    'l’écran$_ins: avec peu de niveaux, le dégradé se casse en marches. Le '
    'JPEG n’a que 8${_ins}bits, mais sa courbe (page 5) en réserve plus aux '
    'ombres.';

/// Une couleur par ligne : rien n'est coupé à 360 dp.
const String repartitionBayer = '50$_ins% vert\n25$_ins% rouge\n25$_ins% bleu';

const String aideZoom = 'Pincez la photo pour voir les pixels.';

/// Méthode de la page Dématriçage ; `null` : la mosaïque brute.
String nomMethode(Dematricage? m) => switch (m) {
  null => 'Mosaïque',
  Dematricage.plusProcheVoisin => 'Plus proche voisin',
  Dematricage.bilineaire => 'Bilinéaire',
};

String legendeMethode(Dematricage? m) => switch (m) {
  null => 'Les valeurs du capteur$_ins: une seule couleur par pixel.',
  Dematricage.plusProcheVoisin =>
    'Dans chaque bloc de 4 photosites, le rouge et le bleu sont les mêmes '
        'partout$_ins: l’image perd une bonne part de sa définition.',
  Dematricage.bilineaire =>
    'Chaque couleur manquante est la moyenne des voisins$_ins: l’image est '
        'plus douce, mais des couleurs qui n’existent pas bordent les '
        'détails fins.',
};

const String aideAvantApres =
    'Appui long sur la photo$_ins: la scène d’origine.';

/// Dosage de la courbe tonale (0 à 1) : « Aucune (linéaire) », « 50 % »,
/// « Complète (sRGB) ».
String libelleCourbe(double dosage) {
  final p = (dosage * 100).round();
  if (p <= 0) return 'Aucune (linéaire)';
  if (p >= 100) return 'Complète (sRGB)';
  return '$p$_ins%';
}

/// Lecture du graphique de la courbe tonale (page 5), sans titre ni axes
/// nommés.
const String lectureCourbe =
    'En bas$_ins: la lumière reçue. À gauche$_ins: la valeur affichée. Le '
    'point$_ins: le gris moyen.';

/// « Gris moyen (18 %) affiché à 118 sur 255 ».
String libelleGrisMoyen(double dosage) =>
    'Gris moyen (18$_ins%) affiché à '
    '${(courbeTonale(0.18, dosage) * 255).round()} sur 255';

const String lienBalance = 'Ouvrir l’outil Balance des blancs';

/// Page 6 : ouvre l'outil « La compression JPEG ».
const String lienCompression = 'Et sur une photo trop sombre$_ins?';

String nomFormat(FormatFichier f) => switch (f) {
  FormatFichier.raw => 'RAW',
  FormatFichier.jpeg => 'JPEG',
};

/// Page 6 : les deux gestes, dans l'ordre, puis l'explication.
const String titreCorriger = '1. Assombrissez la photo';
const String titreComparer = '2. Comparez RAW et JPEG';
const String titrePourquoi = 'Pourquoi$_ins?';

/// « Jusqu'au bout : −1 IL 1/3 ».
String detailCorrection(Textes t) =>
    'Jusqu’au bout$_ins: ${ecartIL(t, -tiersPrise)}';

/// Sous la photo : ce que l'on voit et le geste suivant.
String legendeRawJpeg(int correction) {
  if (correction == 0) {
    return 'Cette photo est ratée$_ins: elle a reçu trop de lumière. Ses '
        'zones claires ont perdu des détails ou changé de couleur. '
        'Assombrissez-la avec le curseur.';
  }
  if (correction != -tiersPrise) return 'Continuez jusqu’au bout du curseur.';
  return 'Photo corrigée. Comparez RAW et JPEG (2).';
}

/// Sous les boutons RAW et JPEG : ce que montre le fichier choisi.
/// [partPerdue] : part des pixels écrêtés dans le JPEG.
String resultatRawJpeg(
  FormatFichier format,
  int correction,
  double partPerdue,
) {
  if (correction != -tiersPrise) return 'Assombrissez d’abord la photo (1).';
  if (format == FormatFichier.raw) {
    return 'RAW$_ins: les détails des zones claires sont revenus. Touchez '
        'maintenant JPEG.';
  }
  final p = _pourcentage(partPerdue);
  return 'JPEG$_ins: les zones claires restent ternes ou de la mauvaise '
      'couleur. '
      '${p == null ? '' : '$p de la photo a débordé$_ins: '}'
      '${p == null ? 'Ces' : 'ces'} détails n’ont pas été enregistrés en '
      'entier.';
}
