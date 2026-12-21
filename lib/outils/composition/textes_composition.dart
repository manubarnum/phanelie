// Textes de l'outil Cadrage et composition (Dart pur, sans import Flutter).

import '../../calcul/composition.dart';
import '../../commun/format_nombres.dart';

const _ins = espaceInsecable;

/// Un paragraphe titré d'une section.
typedef Paragraphe = ({String titre, String texte});

const String titrePointInteret = 'Le point d’intérêt';
const String titrePlacer = 'Le placer';
const String titreMettreEnValeur = 'Le mettre en valeur';
const String titrePieges = 'Pièges courants';

const List<Paragraphe> textesPointInteret = [
  (
    titre: 'Un seul sujet',
    texte:
        'Avant de déclencher, demandez-vous ce que la photo montre. '
        'Une image qui montre tout ne montre rien.',
  ),
  (
    titre: 'Simplifier',
    texte:
        'Approchez-vous, changez d’angle ou retirez du cadre ce qui '
        'n’aide pas le sujet.',
  ),
];

const List<Paragraphe> textesPlacer = [
  (
    titre: 'La règle des tiers',
    texte:
        'Deux lignes verticales et deux horizontales partagent l’image en '
        'neuf. Leurs quatre croisements sont les points forts$_ins: un sujet '
        'posé dessus donne souvent une image plus vivante qu’au centre. '
        'L’horizon se place le plus souvent sur une ligne des tiers plutôt '
        'qu’au milieu.',
  ),
  (
    titre: 'Centrer, parfois',
    texte:
        'Quand la symétrie est le sujet (un reflet, une façade), le centre '
        'redevient la bonne place.',
  ),
  (
    titre: 'De l’espace devant',
    texte:
        'Laissez de la place dans le sens du regard ou du mouvement du '
        'sujet.',
  ),
];

const String consigneRecadreur =
    'Déplacez le cadre (un doigt) ou changez sa taille (deux doigts, ou '
    'les boutons) pour poser l’îlot sur un point fort.';

const List<Paragraphe> textesMettreEnValeur = [
  (
    titre: 'La netteté',
    texte: 'L’œil va vers ce qui est net sur un fond flou.',
  ),
  (
    titre: 'La lumière',
    texte: 'Il va vers le plus clair et le plus contrasté.',
  ),
  (
    titre: 'La couleur',
    texte: 'Une tache de couleur vive l’attire, sur un fond neutre.',
  ),
  (
    titre: 'Les lignes',
    texte:
        'Il suit les lignes jusqu’à ce vers quoi elles mènent, et se pose '
        'sur ce qu’encadre un cadre naturel (porte, branches).',
  ),
  (
    titre: 'Le point de vue',
    texte:
        'Baissez-vous ou prenez de la hauteur$_ins: le fond change. Au '
        'grand-angle, de près, le premier plan prend de l’importance$_ins; '
        'au téléobjectif, de loin, les plans semblent se rapprocher.',
  ),
];

const String consigneJeu =
    'Où regarde-t-on$_ins? Touchez l’endroit de la photo où votre œil va '
    'en premier.';

const List<String> textesPieges = [
  'Un sujet trop petit, perdu dans le cadre.',
  'Un fond chargé qui attire plus que le sujet.',
  'Un poteau ou une branche qui « sort de la tête ».',
  'Des mains ou des pieds coupés au bord du cadre.',
  'Un horizon penché.',
];

/// Libellé du point fort allumé dans le recadreur.
const String libellePointFort = 'Sur un point fort';

/// Annonce de l'état du recadreur (TalkBack, texte sous l'image).
String etatRecadreur(int? pointFort) => pointFort == null
    ? 'Le sujet n’est sur aucun point fort.'
    : '$libellePointFort$_ins: ${nomPointFort(pointFort)}.';

/// Nom d'un point fort (index de [pointsForts]).
String nomPointFort(int index) => const [
  'en haut à gauche',
  'en haut à droite',
  'en bas à gauche',
  'en bas à droite',
][index];

/// Libellé d'un format de cadre : « 3:2 ».
String libelleFormat(FormatCadre f) => switch (f) {
  FormatCadre.troisDeux => '3:2',
  FormatCadre.quatreTiers => '4:3',
  FormatCadre.carre => '1:1',
  FormatCadre.seizeNeuf => '16:9',
};

/// Nom d'un attrait du regard.
String nomAttrait(AttraitRegard a) => switch (a) {
  AttraitRegard.nettete => 'La netteté',
  AttraitRegard.lumiere => 'La lumière',
  AttraitRegard.couleur => 'La couleur',
  AttraitRegard.lignes => 'Les lignes',
  AttraitRegard.cadre => 'Le cadre naturel',
};

/// Retour du jeu après une touche.
String retourJeu({required bool reussie}) => reussie
    ? 'Bien vu$_ins! C’est là que l’œil va en premier.'
    : 'Pas tout à fait$_ins: le point d’intérêt est entouré.';
