// Outil 7 — Cadrage et composition : géométrie du recadreur, points forts
// de la règle des tiers et jeu « Où regarde-t-on ? ».
//
// Conventions (valables pour tout le fichier) :
// - unité : pixels de l'image source (jamais des pixels d'écran) ;
// - origine en haut à gauche, x vers la droite, y vers le BAS ;
// - `Rectangle<double>` = (left, top, width, height) ; `Point<double>` = (x, y) ;
// - Dart pur : la conversion écran ↔ image se fait dans le widget, avant
//   d'appeler ces fonctions.

import 'dart:math';

/// Formats proposés par le recadreur (horizontaux seuls en version 1).
///
/// [rapport] = largeur / hauteur, toujours ≥ 1.
enum FormatCadre {
  /// 3:2 (rapport 1,5).
  troisDeux(3 / 2),

  /// 4:3 (rapport ≈ 1,3333).
  quatreTiers(4 / 3),

  /// 1:1 (rapport 1).
  carre(1.0),

  /// 16:9 (rapport ≈ 1,7778).
  seizeNeuf(16 / 9);

  const FormatCadre(this.rapport);

  /// Largeur divisée par hauteur.
  final double rapport;
}

/// Ce qui attire l'œil vers le point d'intérêt (explication du jeu).
enum AttraitRegard { nettete, lumiere, couleur, lignes, cadre }

/// Seuil d'allumage d'un point fort, en fraction de la diagonale du CADRE
/// (et non de l'image) : 5 %. Comparaison stricte (« à moins de »).
const double seuilPointFort = 0.05;

/// Largeur minimale du cadre, en fraction de la largeur de l'image : 20 %.
const double largeurMinRelative = 0.20;

/// Tolérance du jeu, en fraction de la diagonale de l'IMAGE : 10 %.
const double rayonToucheRelatif = 0.10;

/// Diagonale d'un rectangle, en pixels : √(largeur² + hauteur²).
double diagonale(Rectangle<double> rectangle) => sqrt(
  rectangle.width * rectangle.width + rectangle.height * rectangle.height,
);

/// Met [cadre] au [format] et à l'intérieur de [image], en conservant son
/// centre quand c'est possible (sinon le cadre est poussé contre le bord).
///
/// - La largeur demandée est celle de [cadre], relevée à [largeurMin] (px),
///   puis plafonnée à la plus grande largeur qui tient dans l'image à ce
///   format : l'image prime sur [largeurMin].
/// - La hauteur de [cadre] ne sert qu'à situer son centre ; la hauteur
///   renvoyée vaut largeur / rapport.
///
/// Lève [ArgumentError] si la largeur ou la hauteur de [image] est ≤ 0, ou si
/// la largeur de [cadre] est ≤ 0 (`Rectangle` ramène à 0 une largeur négative).
///
/// Les valeurs non finies (NaN, infini) ne sont pas contrôlées : l'appelant
/// ne transmet que des coordonnées finies.
Rectangle<double> contraindreCadre(
  Rectangle<double> cadre,
  Rectangle<double> image,
  FormatCadre format, {
  double largeurMin = 0,
}) {
  if (image.width <= 0 || image.height <= 0) {
    throw ArgumentError.value(image, 'image', 'dimensions nulles');
  }
  if (cadre.width <= 0) {
    throw ArgumentError.value(cadre, 'cadre', 'largeur nulle');
  }
  final r = format.rapport;
  final largeurMax = min(image.width, image.height * r);
  final w = min(max(cadre.width, largeurMin), largeurMax);
  final h = w / r;
  final cx = cadre.left + cadre.width / 2;
  final cy = cadre.top + cadre.height / 2;
  final left = _borner(cx - w / 2, image.left, image.left + image.width - w);
  final top = _borner(cy - h / 2, image.top, image.top + image.height - h);
  return Rectangle<double>(left, top, w, h);
}

/// Borne [valeur] entre [bas] et [haut]. Si [haut] ≤ [bas] (erreur d'arrondi
/// quand le cadre remplit l'image), renvoie [bas] au lieu de lever une erreur.
double _borner(double valeur, double bas, double haut) {
  if (haut <= bas || valeur < bas) return bas;
  return valeur > haut ? haut : valeur;
}

/// Les 4 points forts de [cadre] (intersections des lignes des tiers), dans
/// l'ordre : haut-gauche (0), haut-droit (1), bas-gauche (2), bas-droit (3).
/// « Haut » = plus petit y.
List<Point<double>> pointsForts(Rectangle<double> cadre) {
  final x1 = cadre.left + cadre.width / 3;
  final x2 = cadre.left + 2 * cadre.width / 3;
  final y1 = cadre.top + cadre.height / 3;
  final y2 = cadre.top + 2 * cadre.height / 3;
  return [
    Point<double>(x1, y1),
    Point<double>(x2, y1),
    Point<double>(x1, y2),
    Point<double>(x2, y2),
  ];
}

/// Index (0 à 3, ordre de [pointsForts]) du point fort le plus proche de
/// [point]. En cas d'égalité, le plus petit index.
int _indexPointFortProche(Point<double> point, List<Point<double>> forts) {
  var meilleur = 0;
  var distanceMin = point.distanceTo(forts[0]);
  for (var i = 1; i < forts.length; i++) {
    final d = point.distanceTo(forts[i]);
    if (d < distanceMin) {
      distanceMin = d;
      meilleur = i;
    }
  }
  return meilleur;
}

/// Distance (px, ≥ 0) de [point] au point fort de [cadre] le plus proche.
double distanceAuPointFort(Point<double> point, Rectangle<double> cadre) {
  final forts = pointsForts(cadre);
  return point.distanceTo(forts[_indexPointFortProche(point, forts)]);
}

/// Index (0 à 3, ordre de [pointsForts]) du point fort « allumé » par
/// [point], ou `null` si aucun ne l'est.
///
/// Un point fort s'allume quand [point] en est à une distance strictement
/// inférieure à [seuilPointFort] × diagonale de [cadre]. Le seuil varie donc
/// quand on redimensionne le cadre.
int? pointFortAllume(Point<double> point, Rectangle<double> cadre) {
  final forts = pointsForts(cadre);
  final index = _indexPointFortProche(point, forts);
  final distance = point.distanceTo(forts[index]);
  return distance < seuilPointFort * diagonale(cadre) ? index : null;
}

/// Jeu « Où regarde-t-on ? » : vrai si [touche] est à [rayon] px ou moins de
/// [pointInteret] (limite incluse).
/// Un rayon négatif renvoie toujours faux.
bool toucheReussie(
  Point<double> touche,
  Point<double> pointInteret,
  double rayon,
) => touche.distanceTo(pointInteret) <= rayon;

/// Données d'une photo du recadreur ou du jeu.
///
/// Pendant le développement : scènes de substitution dessinées par le code ;
/// les coordonnées des photos définitives seront saisies avant publication.
class SceneComposition {
  const SceneComposition({
    required this.id,
    required this.largeur,
    required this.hauteur,
    required this.pointInteret,
    required this.attraits,
    required this.explication,
  });

  /// Identifiant de la scène.
  final String id;

  /// Dimensions de l'image source, en pixels.
  final double largeur, hauteur;

  /// Point d'intérêt, en pixels de l'image source.
  final Point<double> pointInteret;

  /// Ce qui attire l'œil dans cette scène.
  final Set<AttraitRegard> attraits;

  /// Texte affiché après la touche.
  final String explication;

  /// Rectangle de l'image entière : (0, 0, largeur, hauteur).
  Rectangle<double> get image => Rectangle<double>(0, 0, largeur, hauteur);

  /// Tolérance du jeu pour cette scène, en pixels :
  /// [rayonToucheRelatif] × diagonale de l'image.
  double get rayonTouche => rayonToucheRelatif * diagonale(image);
}
