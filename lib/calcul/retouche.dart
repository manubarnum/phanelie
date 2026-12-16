// Outil 10 — Retouches élémentaires : masques, gain local, correcteur de
// taches, opérations rejouables et historique annuler / refaire.
//
// Conventions :
// - coordonnées en pixels de l'image, origine en haut à gauche, x vers la
//   droite, y vers le bas ; le pixel (x, y) est évalué au point (x, y) ;
// - index d'un pixel = y * largeur + x ; image RVB entrelacée (3 flottants
//   linéaires par pixel) ;
// - gains en IL : positif = éclaircir, négatif = assombrir ;
// - aucune fonction ne modifie ses entrées ; pas d'écrêtage ici (il se fait à
//   l'affichage, après la courbe gamma).

import 'dart:math';
import 'dart:typed_data';

import 'image_lineaire.dart';

/// Douceur du bord du correcteur de taches (part du rayon en transition).
const double douceurTache = 0.5;

/// Nombre de composantes par pixel (R, V, B).
const int _canaux = 3;

/// Seul endroit où une [ImageLineaire] est construite.
ImageLineaire _creerImage(int largeur, int hauteur, Float32List donnees) =>
    ImageLineaire(largeur: largeur, hauteur: hauteur, donnees: donnees);

/// Copie indépendante d'une image.
ImageLineaire _copier(ImageLineaire image) => _creerImage(
  image.largeur,
  image.hauteur,
  Float32List.fromList(image.donnees),
);

/// Masque : un poids de 0 (aucun effet) à 1 (plein effet) par pixel.
class Masque {
  /// Crée un masque ; [valeurs] doit compter [largeur] × [hauteur] poids.
  Masque(this.largeur, this.hauteur, this.valeurs) {
    if (largeur <= 0 || hauteur <= 0) {
      throw ArgumentError('Dimensions du masque invalides : $largeur×$hauteur');
    }
    if (valeurs.length != largeur * hauteur) {
      throw ArgumentError('Le masque doit contenir largeur × hauteur valeurs');
    }
  }

  /// Dimensions en pixels.
  final int largeur, hauteur;

  /// Poids de 0 à 1, rangés ligne par ligne (index = y * largeur + x).
  final Float32List valeurs;

  /// Poids du pixel ([x], [y]).
  double valeur(int x, int y) => valeurs[y * largeur + x];
}

void _verifierDimensions(int largeur, int hauteur) {
  if (largeur <= 0 || hauteur <= 0) {
    throw ArgumentError('Dimensions invalides : $largeur×$hauteur');
  }
}

void _verifierCercle(double rayon, double douceur) {
  if (!(rayon > 0 && rayon.isFinite)) {
    throw ArgumentError.value(rayon, 'rayon', 'doit être fini et > 0');
  }
  if (!(douceur >= 0 && douceur <= 1)) {
    throw ArgumentError.value(douceur, 'douceur', 'doit être entre 0 et 1');
  }
}

/// Profil du cercle à bord doux, selon la distance [d] au centre (pixels) :
/// 0 si d ≥ rayon ; 1 si d ≤ rayon·(1 − douceur) ; entre les deux t²(3 − 2t)
/// avec t = (rayon − d) / (rayon·douceur).
/// Le test « d ≥ rayon » passe en premier : pas de division par zéro quand
/// la douceur vaut 0, et poids strictement nul au bord.
double _poidsCercle(double d, double rayon, double douceur) {
  if (d >= rayon) return 0;
  if (d <= rayon * (1 - douceur)) return 1;
  final t = (rayon - d) / (rayon * douceur);
  return t * t * (3 - 2 * t);
}

/// Pose un cercle dans [valeurs] en gardant le maximum avec l'existant.
/// Ne parcourt que la boîte englobante du disque.
void _poserCercle(
  Float32List valeurs,
  int largeur,
  int hauteur,
  Point<double> centre,
  double rayon,
  double douceur,
) {
  final x0 = max(0, (centre.x - rayon).floor());
  final x1 = min(largeur - 1, (centre.x + rayon).ceil());
  final y0 = max(0, (centre.y - rayon).floor());
  final y1 = min(hauteur - 1, (centre.y + rayon).ceil());
  for (var y = y0; y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      final dx = x - centre.x, dy = y - centre.y;
      final w = _poidsCercle(sqrt(dx * dx + dy * dy), rayon, douceur);
      final i = y * largeur + x;
      if (w > valeurs[i]) valeurs[i] = w;
    }
  }
}

/// Masque en cercle à bord doux, centré sur [centre], de rayon [rayon] (pixels).
///
/// [douceur] (0 à 1) = part du rayon occupée par la transition : 0 donne un
/// bord net, 1 une transition du centre jusqu'au bord.
/// Lève [ArgumentError] si `rayon ≤ 0`, si [douceur] sort de [0, 1] ou si une
/// dimension est ≤ 0.
Masque masqueCercle(
  Point<double> centre,
  double rayon,
  double douceur, {
  required int largeur,
  required int hauteur,
}) {
  _verifierDimensions(largeur, hauteur);
  _verifierCercle(rayon, douceur);
  final valeurs = Float32List(largeur * hauteur);
  _poserCercle(valeurs, largeur, hauteur, centre, rayon, douceur);
  return Masque(largeur, hauteur, valeurs);
}

/// Masque en dégradé linéaire : 0 à [depart] et en deçà, 1 à [arrivee] et
/// au-delà (projection du pixel sur l'axe depart → arrivee, bornée à 0..1).
///
/// Lève [ArgumentError] si `depart == arrivee` ou si une dimension est ≤ 0.
Masque masqueDegrade(
  Point<double> depart,
  Point<double> arrivee, {
  required int largeur,
  required int hauteur,
}) {
  _verifierDimensions(largeur, hauteur);
  final ax = arrivee.x - depart.x, ay = arrivee.y - depart.y;
  final norme2 = ax * ax + ay * ay;
  if (norme2 == 0) {
    throw ArgumentError('depart et arrivee doivent être distincts');
  }
  final valeurs = Float32List(largeur * hauteur);
  for (var y = 0; y < hauteur; y++) {
    for (var x = 0; x < largeur; x++) {
      final t = ((x - depart.x) * ax + (y - depart.y) * ay) / norme2;
      valeurs[y * largeur + x] = t.clamp(0.0, 1.0).toDouble();
    }
  }
  return Masque(largeur, hauteur, valeurs);
}

/// Masque d'un trait de pinceau : **maximum** (et non somme) des cercles à
/// bord doux posés sur chacun des [points]. Une liste vide donne un masque nul.
///
/// Mêmes erreurs que [masqueCercle].
Masque masqueTrace(
  List<Point<double>> points,
  double rayon,
  double douceur, {
  required int largeur,
  required int hauteur,
}) {
  _verifierDimensions(largeur, hauteur);
  _verifierCercle(rayon, douceur);
  final valeurs = Float32List(largeur * hauteur);
  for (final p in points) {
    _poserCercle(valeurs, largeur, hauteur, p, rayon, douceur);
  }
  return Masque(largeur, hauteur, valeurs);
}

/// Gain local : sortie = entrée × 2^([gainIL] × poids), sur R, V et B.
///
/// [gainIL] en IL : positif = éclaircir, négatif = assombrir. Pas d'écrêtage.
/// Lève [ArgumentError] si le masque et l'image n'ont pas la même taille.
ImageLineaire appliquerGainLocal(
  ImageLineaire image,
  Masque masque,
  double gainIL,
) {
  if (masque.largeur != image.largeur || masque.hauteur != image.hauteur) {
    throw ArgumentError('Le masque et l\'image doivent avoir la même taille');
  }
  final sortie = Float32List.fromList(image.donnees);
  if (gainIL == 0) return _creerImage(image.largeur, image.hauteur, sortie);
  for (var i = 0; i < masque.valeurs.length; i++) {
    final poids = masque.valeurs[i];
    if (poids == 0) continue;
    final facteur = pow(2.0, gainIL * poids).toDouble();
    for (var c = 0; c < _canaux; c++) {
      sortie[i * _canaux + c] = image.donnees[i * _canaux + c] * facteur;
    }
  }
  return _creerImage(image.largeur, image.hauteur, sortie);
}

/// Correcteur de taches par recopie avec fondu :
/// sortie(p) = (1 − w)·image(p) + w·image(p + source − centre),
/// où w suit le profil de [masqueCercle] (centre, rayon, [douceurTache]).
///
/// Le décalage source − centre est arrondi au pixel ; les coordonnées de
/// lecture sont bornées à l'image. La lecture se fait toujours dans l'image
/// d'entrée. `source == centre` renvoie une copie identique.
/// Lève [ArgumentError] si `rayon ≤ 0`.
ImageLineaire corrigerTache(
  ImageLineaire image,
  Point<double> centre,
  double rayon,
  Point<double> source,
) {
  _verifierCercle(rayon, douceurTache);
  final largeur = image.largeur, hauteur = image.hauteur;
  final sortie = Float32List.fromList(image.donnees);
  final dx = (source.x - centre.x).round();
  final dy = (source.y - centre.y).round();
  if (dx == 0 && dy == 0) return _creerImage(largeur, hauteur, sortie);

  final x0 = max(0, (centre.x - rayon).floor());
  final x1 = min(largeur - 1, (centre.x + rayon).ceil());
  final y0 = max(0, (centre.y - rayon).floor());
  final y1 = min(hauteur - 1, (centre.y + rayon).ceil());
  for (var y = y0; y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      final ex = x - centre.x, ey = y - centre.y;
      final w = _poidsCercle(sqrt(ex * ex + ey * ey), rayon, douceurTache);
      if (w == 0) continue;
      final xs = (x + dx).clamp(0, largeur - 1).toInt();
      final ys = (y + dy).clamp(0, hauteur - 1).toInt();
      final i = (y * largeur + x) * _canaux;
      final j = (ys * largeur + xs) * _canaux;
      for (var c = 0; c < _canaux; c++) {
        sortie[i + c] =
            (1 - w) * image.donnees[i + c] + w * image.donnees[j + c];
      }
    }
  }
  return _creerImage(largeur, hauteur, sortie);
}

/// Zone voisine recopiée par défaut : centre + (2,5 × rayon ; 0), ou du côté
/// gauche si `centre.x + 3,5 × rayon > largeur − 1` (la zone sortirait de
/// l'image). [hauteur] n'intervient pas (décalage horizontal seulement).
/// Lève [ArgumentError] si `rayon ≤ 0`.
Point<double> sourceParDefaut(
  Point<double> centre,
  double rayon,
  int largeur,
  int hauteur,
) {
  if (!(rayon > 0)) {
    throw ArgumentError.value(rayon, 'rayon', 'doit être > 0');
  }
  final aDroite = centre.x + 3.5 * rayon <= largeur - 1;
  final decalage = aDroite ? 2.5 * rayon : -2.5 * rayon;
  return Point<double>(centre.x + decalage, centre.y);
}

/// Une opération de retouche (donnée immuable, rejouable).
sealed class Retouche {
  const Retouche();
}

/// Correction d'une tache : disque ([centre], [rayon]) remplacé par la zone
/// voisine centrée sur [source], avec fondu.
class RetoucheTache extends Retouche {
  /// Crée une correction de tache (coordonnées et rayon en pixels).
  const RetoucheTache({
    required this.centre,
    required this.rayon,
    required this.source,
  });

  /// Centre de la tache et centre de la zone recopiée (pixels).
  final Point<double> centre, source;

  /// Rayon de la correction (pixels).
  final double rayon;
}

/// Filtre dégradé : aucun effet à [depart], plein effet ([gainIL]) à [arrivee].
class RetoucheDegrade extends Retouche {
  /// Crée un filtre dégradé ([gainIL] < 0 pour assombrir un ciel).
  const RetoucheDegrade({
    required this.depart,
    required this.arrivee,
    required this.gainIL,
  });

  /// Extrémités de la transition (pixels) : poids 0 à [depart], 1 à [arrivee].
  final Point<double> depart, arrivee;

  /// Gain au plein effet, en IL (positif = éclaircir).
  final double gainIL;
}

/// Trait de pinceau éclaircir / assombrir.
class RetouchePinceau extends Retouche {
  /// Crée un trait de pinceau ([gainIL] > 0 : éclaircir ; < 0 : assombrir).
  const RetouchePinceau({
    required this.points,
    required this.rayon,
    required this.douceur,
    required this.gainIL,
  });

  /// Points du tracé (pixels).
  final List<Point<double>> points;

  /// Rayon du pinceau (pixels) et douceur du bord (0 à 1).
  final double rayon, douceur;

  /// Gain au cœur du trait, en IL (positif = éclaircir).
  final double gainIL;
}

/// Rejoue [operations] dans l'ordre sur [origine] et renvoie une nouvelle
/// image ; [origine] n'est pas modifiée.
///
/// Fonction de niveau supérieur, utilisable dans un isolate.
/// `compute` n'accepte qu'un seul argument : l'appelant passe par un record
/// `(origine, operations)` et une petite fonction d'adaptation.
ImageLineaire appliquerRetouches(
  ImageLineaire origine,
  List<Retouche> operations,
) {
  var image = _copier(origine);
  for (final operation in operations) {
    image = switch (operation) {
      RetoucheTache t => corrigerTache(image, t.centre, t.rayon, t.source),
      RetoucheDegrade d => appliquerGainLocal(
        image,
        masqueDegrade(
          d.depart,
          d.arrivee,
          largeur: image.largeur,
          hauteur: image.hauteur,
        ),
        d.gainIL,
      ),
      RetouchePinceau p => appliquerGainLocal(
        image,
        masqueTrace(
          p.points,
          p.rayon,
          p.douceur,
          largeur: image.largeur,
          hauteur: image.hauteur,
        ),
        p.gainIL,
      ),
    };
  }
  return image;
}

/// Historique annuler / refaire : il ne garde que les opérations, pas les
/// images (l'image se recalcule par [appliquerRetouches]).
class HistoriqueRetouches {
  final List<Retouche> _faites = [];
  final List<Retouche> _annulees = [];

  /// Opérations actives, dans l'ordre d'application (liste non modifiable).
  List<Retouche> get operations => List.unmodifiable(_faites);

  /// Vrai s'il reste une opération à annuler.
  bool get peutAnnuler => _faites.isNotEmpty;

  /// Vrai s'il reste une opération annulée à refaire.
  bool get peutRefaire => _annulees.isNotEmpty;

  /// Ajoute une opération et vide la pile « refaire ».
  void faire(Retouche r) {
    _faites.add(r);
    _annulees.clear();
  }

  /// Annule la dernière opération ; sans effet s'il n'y en a pas.
  void annuler() {
    if (_faites.isEmpty) return;
    _annulees.add(_faites.removeLast());
  }

  /// Refait la dernière opération annulée ; sans effet s'il n'y en a pas.
  void refaire() {
    if (_annulees.isEmpty) return;
    _faites.add(_annulees.removeLast());
  }
}
