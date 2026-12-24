// Outil 12 — Mesure de la lumière. Dart pur : aucun import Flutter.
//
// Conventions :
// - les luminances sont linéaires (0 = noir, 1 = blanc) : le gris moyen vaut
//   0,18, soit 118 sur 255 une fois codé en sRGB ;
// - mesures, écarts et corrections se comptent en tiers d'IL entiers, comme
//   dans `exposition.dart` (+ : plus de lumière) ;
// - les positions sont des parts du cadre (0 à 1), comme celles des
//   [collimateurs].

import 'dart:math' as math;
import 'dart:typed_data';

import 'balance_blancs.dart' show luminance;
import 'collimateurs.dart';
import 'composition.dart' show FormatCadre, contraindreCadre;
import 'exposition.dart' show Reglage, expositionDeDepart;
import 'image_lineaire.dart';
import 'raw.dart' show gainTiers, octetSrgb;

/// Pages de l'outil.
enum ModeMesureLumiere { decouverte, defi }

/// Ce que l'appareil regarde pour régler l'exposition : toute l'image, surtout
/// le centre, ou un petit cercle.
enum ModeMesure { evaluative, ponderee, spot }

/// Le cercle du spot reste au centre, ou suit le collimateur actif.
enum PlaceSpot { centre, collimateur }

/// Luminosité du sujet sur la photo.
enum EtatSujet { tropSombre, correct, tropClair }

/// Ce que vise un collimateur, ou ce que couvre le cercle du spot.
enum Cible { sujet, bord, fond }

/// Les scènes du Défi.
enum SceneMesureId { neige, animalNoir, contreJour }

/// Ce que vaut une correction choisie dans le Défi.
enum VerdictCorrection { mauvaisSens, tropPeu, bonne, trop }

/// Luminance donnée par l'appareil à ce qu'il mesure.
const double grisMoyen = 0.18;

/// Surface du cercle du spot, en part du cadre.
const double partSpot = 0.04;

/// Rayon du disque central de la mesure pondérée, en part de la largeur du
/// cadre : son diamètre en fait le tiers.
const double rayonCentral = 1 / 6;

/// Zones de la mesure évaluative, en largeur et en hauteur.
const int zonesLargeur = 7, zonesHauteur = 5;

/// Poids de la zone du collimateur actif dans la mesure évaluative ; 1 pour
/// les autres.
const int poidsCollimateur = 8;

/// Une zone plus claire que la médiane de tant d'IL ne compte pas davantage :
/// le soleil dans un coin n'assombrit pas toute la photo.
const double _plafondEvaluative = 2;

/// En dessous, une luminance est prise pour cette valeur : l'écart mesuré sur
/// une image noire reste fini.
const double luminancePlancher = 0.001;

double _log2(double v) => math.log(v) / math.ln2;

/// Luminance (Rec. 709) d'une image linéaire, une valeur par pixel.
class PlanLuminance {
  /// Lève une [ArgumentError] si [valeurs] n'a pas une valeur par pixel, ou si
  /// l'image est trop petite pour que chaque zone de la mesure évaluative ait
  /// un pixel.
  PlanLuminance(this.largeur, this.hauteur, this.valeurs) {
    if (largeur < zonesLargeur || hauteur < zonesHauteur) {
      throw ArgumentError('Image trop petite : $largeur × $hauteur');
    }
    if (valeurs.length != largeur * hauteur) {
      throw ArgumentError(
        'Longueur ${valeurs.length}, attendue ${largeur * hauteur}',
      );
    }
  }

  factory PlanLuminance.depuis(ImageLineaire image) {
    final d = image.donnees;
    final valeurs = Float32List(image.largeur * image.hauteur);
    for (var p = 0; p < valeurs.length; p++) {
      valeurs[p] = luminance((r: d[p * 3], g: d[p * 3 + 1], b: d[p * 3 + 2]));
    }
    return PlanLuminance(image.largeur, image.hauteur, valeurs);
  }

  final int largeur, hauteur;

  /// Ligne par ligne, à partir du coin haut gauche.
  final Float32List valeurs;
}

/// Pixels de [p] dont le centre est dans le disque de centre ([cx], [cy]) et de
/// rayon [rayon], en pixels. Près d'un bord, ceux qui sont dans l'image.
List<double> _disque(PlanLuminance p, double cx, double cy, double rayon) {
  final x0 = math.max(0, (cx - rayon).floor());
  final x1 = math.min(p.largeur, (cx + rayon).ceil());
  final y0 = math.max(0, (cy - rayon).floor());
  final y1 = math.min(p.hauteur, (cy + rayon).ceil());
  double carre(double v) => v * v;
  return [
    for (var y = y0; y < y1; y++)
      for (var x = x0; x < x1; x++)
        if (carre(x + 0.5 - cx) + carre(y + 0.5 - cy) <= rayon * rayon)
          p.valeurs[y * p.largeur + x],
  ];
}

double _somme(List<double> valeurs) => valeurs.fold(0, (a, b) => a + b);

/// Rayon du cercle du spot dans un cadre de [largeur] × [hauteur], dans la même
/// unité : 9,2 % de la largeur en 3:2.
double rayonSpot(double largeur, double hauteur) =>
    math.sqrt(partSpot * largeur * hauteur / math.pi);

/// Mesure spot : la moyenne du cercle centré en ([x], [y]). Près d'un bord,
/// seule compte la partie qui est dans l'image.
double mesureSpot(PlanLuminance p, double x, double y) {
  final rayon = rayonSpot(p.largeur.toDouble(), p.hauteur.toDouble());
  final cercle = _disque(
    p,
    x * p.largeur,
    y * p.hauteur,
    // Sur une image minuscule, au moins le pixel visé.
    math.max(rayon, math.sqrt1_2),
  );
  return _somme(cercle) / cercle.length;
}

/// Mesure pondérée centrale : le disque central compte pour les trois quarts,
/// le reste de l'image pour un quart.
double mesurePonderee(PlanLuminance p) {
  final centre = _disque(
    p,
    p.largeur / 2,
    p.hauteur / 2,
    p.largeur * rayonCentral,
  );
  final somme = _somme(centre);
  final reste = _somme(p.valeurs) - somme;
  return 0.75 * somme / centre.length +
      0.25 * reste / (p.valeurs.length - centre.length);
}

/// Mesure évaluative, en approximation : chaque marque a la sienne, qu'elle ne
/// publie pas. L'image est découpée en [zonesLargeur] × [zonesHauteur] zones ;
/// le résultat est la moyenne de leurs luminances en IL, où la zone du
/// collimateur actif, en ([x], [y]), pèse [poidsCollimateur] fois plus.
double mesureEvaluative(PlanLuminance p, double x, double y) {
  // Écart de chaque zone au gris moyen, en IL.
  final zones = [
    for (var j = 0; j < zonesHauteur; j++)
      for (var i = 0; i < zonesLargeur; i++)
        _log2(math.max(_moyenneZone(p, i, j), luminancePlancher) / grisMoyen),
  ];
  final mediane = ([...zones]..sort())[zones.length ~/ 2];
  final active =
      math.min((y * zonesHauteur).floor(), zonesHauteur - 1) * zonesLargeur +
      math.min((x * zonesLargeur).floor(), zonesLargeur - 1);
  var somme = 0.0;
  for (final (k, il) in zones.indexed) {
    somme +=
        math.min(il, mediane + _plafondEvaluative) *
        (k == active ? poidsCollimateur : 1);
  }
  final poids = zones.length - 1 + poidsCollimateur;
  return grisMoyen * math.pow(2, somme / poids);
}

/// Moyenne de la zone ([i], [j]) de la mesure évaluative.
double _moyenneZone(PlanLuminance p, int i, int j) {
  final x0 = i * p.largeur ~/ zonesLargeur;
  final x1 = (i + 1) * p.largeur ~/ zonesLargeur;
  final y0 = j * p.hauteur ~/ zonesHauteur;
  final y1 = (j + 1) * p.hauteur ~/ zonesHauteur;
  var somme = 0.0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      somme += p.valeurs[y * p.largeur + x];
    }
  }
  return somme / ((x1 - x0) * (y1 - y0));
}

/// Luminance mesurée en [mode], [collimateur] étant l'index du collimateur
/// actif. [place] ne sert qu'au spot.
double mesurer(
  PlanLuminance p,
  ModeMesure mode,
  int collimateur, {
  PlaceSpot place = PlaceSpot.centre,
}) {
  final c = collimateurs[collimateur];
  return switch (mode) {
    ModeMesure.evaluative => mesureEvaluative(p, c.x, c.y),
    ModeMesure.ponderee => mesurePonderee(p),
    ModeMesure.spot => switch (place) {
      PlaceSpot.centre => mesureSpot(p, 0.5, 0.5),
      PlaceSpot.collimateur => mesureSpot(p, c.x, c.y),
    },
  };
}

/// Écart d'exposition, en tiers d'IL, qui rend gris moyen ce qui a été mesuré :
/// négatif s'il est plus clair, positif s'il est plus sombre.
int ecartMesure(double luminance) =>
    (3 * _log2(grisMoyen / math.max(luminance, luminancePlancher))).round();

/// Écart de la photo prise : celui de la [mesure], ou de l'exposition
/// [memorisee] s'il y en a une, plus la [correction].
int ecartApplique(int mesure, {int? memorisee, int correction = 0}) =>
    (memorisee ?? mesure) + correction;

/// Vitesse choisie par l'appareil en A / Av, à f/8 et ISO 100 : index dans la
/// table de `exposition.dart`, borné à ses extrêmes. La vitesse de départ,
/// 1/125 s, correspond à l'écart [ecartDepart].
int vitesseEnAv(int ecart, int ecartDepart) =>
    (expositionDeDepart.vitesse + ecart - ecartDepart).clamp(
      0,
      Reglage.vitesse.indexMax,
    );

/// Ce que couvre le disque de centre ([x], [y]), dans une image où le sujet est
/// plus sombre que [seuil] et le fond plus clair. [rayon] : en part de la
/// largeur. Au bord du sujet, le disque couvre les deux.
Cible cibleVisee(
  PlanLuminance p,
  double x,
  double y, {
  required double rayon,
  required double seuil,
}) {
  final disque = _disque(p, x * p.largeur, y * p.hauteur, rayon * p.largeur);
  final part = disque.where((v) => v < seuil).length / disque.length;
  if (part > 0.9) return Cible.sujet;
  return part < 0.1 ? Cible.fond : Cible.bord;
}

/// État d'un sujet de luminance [luminanceSujet] sur une photo décalée de
/// [ecart] tiers d'IL : correct à 1 IL près du gris moyen.
EtatSujet etatSujet(double luminanceSujet, int ecart) {
  final l = luminanceSujet * gainTiers(ecart);
  if (l < grisMoyen / 2) return EtatSujet.tropSombre;
  if (l > grisMoyen * 2) return EtatSujet.tropClair;
  return EtatSujet.correct;
}

/// Parts (de 0 à 1) de [image], décalée de [ecart] tiers d'IL, qui n'ont plus
/// de détail : brûlées, un canal au moins étant au blanc ; bouchées, dans la
/// première classe de l'histogramme de luminance.
({double brulee, double bouchee}) partsExtremes(
  ImageLineaire image,
  int ecart,
) {
  final gain = gainTiers(ecart);
  final d = image.donnees;
  final n = image.largeur * image.hauteur;
  var brules = 0, bouches = 0;
  for (var i = 0; i < d.length; i += 3) {
    if (math.max(d[i], math.max(d[i + 1], d[i + 2])) * gain >= 1) brules++;
    final l = luminance((r: d[i], g: d[i + 1], b: d[i + 2]));
    if (octetSrgb(l * gain) == 0) bouches++;
  }
  return (brulee: brules / n, bouchee: bouches / n);
}

/// La scène de la Découverte : un sujet dans une photo plus large que le
/// cadre, qui peut donc se déplacer. Longueurs en pixels de la photo.
class SceneDecouverte {
  const SceneDecouverte({
    required this.largeur,
    required this.hauteur,
    required this.sujet,
    required this.largeurCadre,
    required this.collimateurDepart,
  });

  /// Dimensions de la photo.
  final double largeur, hauteur;

  /// Centre du sujet.
  final math.Point<double> sujet;

  /// Largeur du cadre, en 3:2.
  final double largeurCadre;

  /// Collimateur posé sur le sujet au départ.
  final int collimateurDepart;

  /// Le cadre qui pose le [collimateur] sur le sujet, sans sortir de la photo.
  /// Avec le collimateur central, le sujet est visé.
  math.Rectangle<double> cadreSurSujet(int collimateur) {
    final c = collimateurs[collimateur];
    final hauteurCadre = largeurCadre / FormatCadre.troisDeux.rapport;
    return contraindreCadre(
      math.Rectangle(
        sujet.x - c.x * largeurCadre,
        sujet.y - c.y * hauteurCadre,
        largeurCadre,
        hauteurCadre,
      ),
      math.Rectangle(0, 0, largeur, hauteur),
      FormatCadre.troisDeux,
    );
  }
}

/// Une scène du Défi : trouver la correction d'exposition. Son rendu est une
/// donnée, réglée à l'œil : [mesureEvaluative] est trop approchée pour juger
/// une photo.
class SceneMesure {
  const SceneMesure({
    required this.id,
    required this.correctionDuFichier,
    required this.plageMin,
    required this.plageMax,
  });

  final SceneMesureId id;

  /// Correction, en tiers d'IL, que montre le fichier tel quel.
  final int correctionDuFichier;

  /// Corrections conseillées, en tiers d'IL, bornes comprises et de même signe.
  final int plageMin, plageMax;

  /// La réponse montrée : le milieu de la plage.
  int get reponse => (plageMin + plageMax) ~/ 2;

  /// Vrai si [correction] est dans la plage, à un tiers d'IL près.
  bool accepte(int correction) =>
      correction >= plageMin - 1 && correction <= plageMax + 1;

  VerdictCorrection verdict(int correction) {
    if (accepte(correction)) return VerdictCorrection.bonne;
    if (correction.sign == -reponse.sign) return VerdictCorrection.mauvaisSens;
    return correction.abs() < reponse.abs()
        ? VerdictCorrection.tropPeu
        : VerdictCorrection.trop;
  }

  /// Écart, en tiers d'IL, à donner au fichier pour montrer la photo prise
  /// avec [correction].
  int ecart(int correction) => correction - correctionDuFichier;
}
