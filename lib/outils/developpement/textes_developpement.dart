// Textes de l'outil Développer un RAW (Dart pur, sans import Flutter).

import '../../calcul/developpement.dart';
import '../../commun/format_nombres.dart';

const _ins = espaceInsecable;

/// Titre d'une page de la chaîne.
String titreEtape(EtapeDeveloppement e) => switch (e) {
  EtapeDeveloppement.recadrage => 'Recadrer et redresser',
  EtapeDeveloppement.correctionsObjectif => 'Corrections de l’objectif',
  EtapeDeveloppement.balanceBlancs => 'Balance des blancs',
  EtapeDeveloppement.exposition => 'Exposition',
  EtapeDeveloppement.hautesLumieresOmbres => 'Hautes lumières et ombres',
  EtapeDeveloppement.tonalites => 'Blancs, noirs et contraste',
  EtapeDeveloppement.couleurs => 'Couleurs',
  EtapeDeveloppement.netteteEtBruit => 'Netteté et bruit',
};

/// Explication courte d'une page.
String explicationEtape(EtapeDeveloppement e) => switch (e) {
  EtapeDeveloppement.recadrage =>
    'Choisissez le format et la taille du cadre, puis remettez l’horizon '
        'droit. Ce qui sort du cadre disparaît de l’image finale, avec ses '
        'pixels$_ins: recadrez avec mesure. Le fichier RAW, lui, reste '
        'entier$_ins: on peut toujours revenir en arrière.',
  EtapeDeveloppement.correctionsObjectif =>
    'Un objectif assombrit souvent les coins (vignetage) et courbe les '
        'lignes droites (distorsion). Ces défauts se corrigent ici. Le '
        'logiciel sait souvent le faire tout seul$_ins: il reconnaît '
        'l’objectif et applique son profil. Il efface aussi les franges '
        'colorées au bord des branches.',
  EtapeDeveloppement.balanceBlancs =>
    'Le RAW garde les couleurs telles que le capteur les a reçues$_ins: la '
        'balance des blancs se choisit encore, sans aucune perte.',
  EtapeDeveloppement.exposition =>
    'Le RAW garde une marge au-dessus du blanc. En baissant l’exposition, '
        'le ciel brûlé retrouve ses nuages, tant que le capteur n’était pas '
        'saturé lui aussi$_ins; un JPEG les a perdus.',
  EtapeDeveloppement.hautesLumieresOmbres =>
    'Baissez les hautes lumières pour retrouver le ciel, relevez les '
        'ombres pour déboucher les zones sombres, en touchant peu au reste.',
  EtapeDeveloppement.tonalites =>
    'Les points noir et blanc fixent le plus sombre et le plus clair de '
        'l’image. Le contraste écarte les tons clairs des tons sombres. La '
        'courbe le dose plus finement.',
  EtapeDeveloppement.couleurs =>
    'La saturation agit sur toutes les couleurs, la vibrance surtout sur '
        'les plus ternes. Par teinte, on ajuste une seule famille de '
        'couleurs. Essayez$_ins: baissez la luminance des bleus, le ciel se '
        'renforce.',
  EtapeDeveloppement.netteteEtBruit =>
    'Réduisez d’abord le bruit, puis accentuez la netteté$_ins: sinon on '
        'accentue aussi le bruit. Trop de l’un ou de l’autre se voit vite.',
};

const String titreLibre = 'Développement libre';
const String explicationLibre =
    'Tous les réglages sur la même photo, dans l’ordre de la chaîne. '
    '« Réinitialiser » rend l’image d’origine.';

/// « Étape 3 sur 8 », ou le titre du développement libre.
String reperePage(int page) => page < EtapeDeveloppement.values.length
    ? 'Étape ${page + 1} sur ${EtapeDeveloppement.values.length}'
    : titreLibre;

/// Valeur signée : « +0,5 », « −0,3 », « 0 ».
String valeurSignee(double v, {int decimales = 2}) {
  final texte = formaterDecimal(v, decimales: decimales);
  return v > 0 && texte != '0' ? '+$texte' : texte;
}

/// « 5 500 K ».
String libelleKelvins(double k) => '${formaterEntier(k.round())}${_ins}K';

/// « 2,5° ».
String libelleAngle(double deg) => '${valeurSignee(deg, decimales: 1)}°';

/// « 80 % ».
String libellePourcent(double v) =>
    '${formaterEntier((v * 100).round())}$_ins%';

/// Nom d'une bande de teinte.
String nomBande(BandeTeinte b) => switch (b) {
  BandeTeinte.rouge => 'Rouges',
  BandeTeinte.jaune => 'Jaunes',
  BandeTeinte.vert => 'Verts',
  BandeTeinte.cyan => 'Cyans',
  BandeTeinte.bleu => 'Bleus',
  BandeTeinte.magenta => 'Magentas',
};

/// Légende de la comparaison RAW / JPEG de la page Exposition.
const String libelleJpeg = 'Partir d’un JPEG 8 bits';
const String detailJpeg =
    'Le JPEG a écrêté tout ce qui dépassait le blanc$_ins: baisser '
    'l’exposition ne rend que du gris.';

/// Ajouté au crédit de la photo, en développement libre, si l'on part du
/// JPEG.
const String creditDepartJpeg = ' · départ$_ins: JPEG 8 bits';

/// Calcul en échec après un réglage (mémoire pleine, par exemple).
const String reglageNonApplique = 'Réglage non appliqué. Réessayez.';

/// Avant / après des verticales fuyantes (page Recadrage).
const String titreVerticales = 'Les verticales fuyantes';
const String texteVerticales =
    'Photographiés vers le haut, les murs semblent tomber les uns vers '
    'les autres. Le logiciel les redresse, au prix d’un recadrage.';
