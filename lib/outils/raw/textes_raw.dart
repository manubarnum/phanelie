// Textes de l'outil « Du capteur à l'image » (fonctions pures, sans import
// Flutter, testées). Espace fine insécable pour les milliers
// (« 16 384 »), espace insécable avant « % », l'unité et les deux-points.

import '../../calcul/exposition.dart' show quantiteIL;
import '../../calcul/raw.dart';
import '../../commun/format_nombres.dart';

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
    'Le boîtier place le blanc d’un JPEG environ 1${_ins}IL sous la '
        'saturation des photosites$_ins: ce qui dépasse est écrêté à '
        'l’enregistrement, et perdu. Le RAW garde tout jusqu’à la '
        'saturation, sur 16\u202F384 niveaux. Sur une photo trop claire, on '
        'assombrit le RAW au développement et presque toutes les hautes '
        'lumières reviennent$_ins; le JPEG ne rend qu’un aplat uniforme, '
        'sans détail. Dans les ombres, l’écart est plus discret.',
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

String nomFormat(FormatFichier f) => switch (f) {
  FormatFichier.raw => 'RAW (14${_ins}bits)',
  FormatFichier.jpeg => 'JPEG (8${_ins}bits)',
};

String nomCas(CasRawJpeg c) => switch (c) {
  CasRawJpeg.hautesLumieres => 'Trop claire',
  CasRawJpeg.ombres => 'Trop sombre',
};

/// Ce que montre chaque cas.
String legendeCas(CasRawJpeg c) => switch (c) {
  CasRawJpeg.hautesLumieres =>
    'Assombrie au développement$_ins: le RAW retrouve les zones claires et '
        'leurs détails. Dans le JPEG, elles restent écrêtées$_ins: aplats '
        'gris, couleurs faussées.',
  CasRawJpeg.ombres =>
    'Éclaircie au développement$_ins: ici, RAW et JPEG se ressemblent, avec '
        'le même bruit. Sur une vraie photo, la compression du JPEG efface en '
        'plus des détails sombres$_ins: le RAW garde l’avantage.',
};

/// « Prise surexposée de 1 IL 1/3 », « Prise sous-exposée de 2 IL ».
String detailPrise(int tiers) => switch (tiers.sign) {
  1 => 'Prise surexposée de ${quantiteIL(tiers)}',
  -1 => 'Prise sous-exposée de ${quantiteIL(tiers)}',
  _ => 'Prise bien exposée',
};

/// « 40 % des pixels écrêtés dans le JPEG ».
String libelleEcretes(double part, FormatFichier f) {
  final fichier = f == FormatFichier.raw ? 'le RAW' : 'le JPEG';
  final p = _pourcentage(part);
  return p == null
      ? 'Aucun pixel écrêté dans $fichier'
      : '$p des pixels écrêtés dans $fichier';
}
