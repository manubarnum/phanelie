// Prise de vue : traitements d'image des simulations, en Dart pur, lancés
// dans un isolate par l'appelant.
//
// Les images de travail sont en RGB 8 bits (3 octets par pixel, ligne après
// ligne). Les effets suivent l'ordre de la chaîne d'un appareil : durée de
// pose (rafale moyennée), puis gain (exposition), puis grain (bruit amplifié
// par l'ISO). Le décodage JPEG et la réduction de taille, qui demandent le
// paquet image, sont dans outils/prise_de_vue/simulation_image.dart.

import 'dart:math' as math;
import 'dart:typed_data';

import 'raw.dart' show lineaireVersSrgb, srgbVersLineaire;

/// Vrai si les images du viseur sont en BT.601 pleine plage (JFIF, Y de 0
/// à 255), faux pour la plage réduite (Y de 16 à 235). À confirmer sur
/// téléphone : la moyenne d'une seule image doit avoir la même luminance
/// moyenne que la photo réduite.
const bool fluxPleinePlage = true;

/// Une image du flux du viseur, copiée telle quelle (YUV 4:2:0, plans
/// séparés, dans l'orientation du capteur).
class ImageFlux {
  /// Crée une image du flux.
  const ImageFlux({
    required this.largeur,
    required this.hauteur,
    required this.y,
    required this.u,
    required this.v,
    required this.ligneY,
    required this.ligneUV,
    required this.pasUV,
  });

  /// Largeur en pixels.
  final int largeur;

  /// Hauteur en pixels.
  final int hauteur;

  /// Plan de luminance.
  final Uint8List y;

  /// Plan de chrominance bleue.
  final Uint8List u;

  /// Plan de chrominance rouge.
  final Uint8List v;

  /// Octets par ligne du plan Y.
  final int ligneY;

  /// Octets par ligne des plans U et V.
  final int ligneUV;

  /// Octets entre deux échantillons U (ou V) d'une même ligne : 1 pour des
  /// plans séparés, 2 pour des plans entrelacés (NV21).
  final int pasUV;
}

/// Plus grand côté des images du viseur gardées pour la rafale (E2) : 16
/// images en pleine définition satureraient la mémoire d'un téléphone
/// d'entrée de gamme ; l'aperçu n'en montre que 1 280 pixels.
const int coteFluxMax = 1920;

/// Copie d'une image du viseur YUV 4:2:0 (plans du greffon, réutilisés
/// ensuite par celui-ci), sous-échantillonnée d'un pixel sur `pas` pour que
/// son grand côté reste au plus [coteMax] (E2). Les plans copiés sont
/// séparés et compacts (`pasUV` = 1).
ImageFlux copierFlux({
  required int largeur,
  required int hauteur,
  required Uint8List y,
  required Uint8List u,
  required Uint8List v,
  required int ligneY,
  required int ligneUV,
  required int pasUV,
  int coteMax = coteFluxMax,
}) {
  final pas = math.max(1, (math.max(largeur, hauteur) / coteMax).ceil());
  final l = largeur ~/ pas, h = hauteur ~/ pas;
  final lc = (l + 1) >> 1, hc = (h + 1) >> 1;
  final ny = Uint8List(l * h);
  for (var py = 0; py < h; py++) {
    final source = py * pas * ligneY;
    if (pas == 1) {
      // Pleine définition : une copie par ligne plutôt qu'octet par octet.
      ny.setRange(py * l, py * l + l, y, source);
      continue;
    }
    for (var px = 0; px < l; px++) {
      ny[py * l + px] = y[source + px * pas];
    }
  }
  final nu = Uint8List(lc * hc), nv = Uint8List(lc * hc);
  for (var cy = 0; cy < hc; cy++) {
    // Échantillon de chrominance du pixel source (2·cx·pas, 2·cy·pas).
    final source = cy * pas * ligneUV;
    for (var cx = 0; cx < lc; cx++) {
      final c = source + cx * pas * pasUV;
      nu[cy * lc + cx] = u[c];
      nv[cy * lc + cx] = v[c];
    }
  }
  return ImageFlux(
    largeur: l,
    hauteur: h,
    y: ny,
    u: nu,
    v: nv,
    ligneY: l,
    ligneUV: lc,
    pasUV: 1,
  );
}

/// Image RGB 8 bits de travail.
class ImageRgb {
  /// Crée une image ; [octets] contient largeur × hauteur × 3 valeurs.
  ImageRgb(this.largeur, this.hauteur, this.octets) {
    if (largeur <= 0 ||
        hauteur <= 0 ||
        octets.length != largeur * hauteur * 3) {
      throw ArgumentError(
        'Taille incohérente : $largeur × $hauteur, '
        '${octets.length} octets',
      );
    }
  }

  /// Largeur en pixels.
  final int largeur;

  /// Hauteur en pixels.
  final int hauteur;

  /// Valeurs R, V, B de chaque pixel, ligne après ligne.
  final Uint8List octets;
}

int _octet(double v) => v < 0 ? 0 : (v > 255 ? 255 : v.round());

/// Niveaux sRGB 0 – 255 en lumière linéaire.
final Float64List _lineaire = Float64List.fromList([
  for (var i = 0; i < 256; i++) srgbVersLineaire(i / 255),
]);

/// Seuils du retour en sRGB : les niveaux intermédiaires k + 0,5, en
/// lumière linéaire.
final Float64List _seuilsSrgb = Float64List.fromList([
  for (var k = 0; k < 255; k++) srgbVersLineaire((k + 0.5) / 255),
]);

/// Valeur linéaire [l] → niveau sRGB arrondi, soit
/// `round(255 × lineaireVersSrgb(l))`, par dichotomie sur [_seuilsSrgb]
/// plutôt qu'une puissance par valeur.
int _octetSrgb(double l) {
  var bas = 0, haut = 255;
  while (bas < haut) {
    final milieu = (bas + haut) >> 1;
    if (l < _seuilsSrgb[milieu]) {
      haut = milieu;
    } else {
      bas = milieu + 1;
    }
  }
  return bas;
}

/// Moyenne des images [flux], dans l'orientation du capteur. Les couleurs
/// suivent BT.601, en pleine plage ou non selon [pleinePlage].
/// La moyenne se fait en lumière linéaire, comme la lumière s'accumule
/// pendant une vraie pose : une source présente sur une image sur deux
/// donne le niveau 188, et non 128.
/// Lève [ArgumentError] si la liste est vide ou si les tailles diffèrent.
ImageRgb moyenneFlux(
  List<ImageFlux> flux, {
  bool pleinePlage = fluxPleinePlage,
}) {
  if (flux.isEmpty) throw ArgumentError('Aucune image');
  final l = flux.first.largeur, h = flux.first.hauteur;
  final somme = Float32List(l * h * 3);
  for (final f in flux) {
    if (f.largeur != l || f.hauteur != h) {
      throw ArgumentError('Images de tailles différentes');
    }
    var i = 0;
    for (var py = 0; py < h; py++) {
      final ligne = py * f.ligneY;
      final ligneC = (py >> 1) * f.ligneUV;
      for (var px = 0; px < l; px++) {
        final c = ligneC + (px >> 1) * f.pasUV;
        final u = f.u[c] - 128, v = f.v[c] - 128;
        final y = f.y[ligne + px];
        if (pleinePlage) {
          somme[i++] += _lineaire[_octet(y + 1.402 * v)];
          somme[i++] += _lineaire[_octet(y - 0.344136 * u - 0.714136 * v)];
          somme[i++] += _lineaire[_octet(y + 1.772 * u)];
        } else {
          final yy = 1.164 * (y - 16);
          somme[i++] += _lineaire[_octet(yy + 1.596 * v)];
          somme[i++] += _lineaire[_octet(yy - 0.392 * u - 0.813 * v)];
          somme[i++] += _lineaire[_octet(yy + 2.017 * u)];
        }
      }
    }
  }
  final n = flux.length;
  final moyenne = Uint8List(somme.length);
  for (var i = 0; i < somme.length; i++) {
    moyenne[i] = _octetSrgb(somme[i] / n);
  }
  return ImageRgb(l, h, moyenne);
}

/// [image] tournée de [degres] (0, 90, 180 ou 270) dans le sens des
/// aiguilles d'une montre. Lève [ArgumentError] pour un autre angle.
/// Une copie, sauf à 0° : renvoie alors [image] elle-même. La copier avant
/// une fonction « sur place » ([appliquerGain], [appliquerTable], [ajouterGrain]) si [image] doit rester intacte.
ImageRgb tourner(ImageRgb image, int degres) {
  final l = image.largeur, h = image.hauteur;
  final src = image.octets;
  switch (degres % 360) {
    case 0:
      return image;
    case 180:
      final dst = Uint8List(src.length);
      for (var p = 0, q = (l * h - 1) * 3; p < src.length; p += 3, q -= 3) {
        dst[q] = src[p];
        dst[q + 1] = src[p + 1];
        dst[q + 2] = src[p + 2];
      }
      return ImageRgb(l, h, dst);
    case 90:
    case 270:
      final horaire = degres % 360 == 90;
      final dst = Uint8List(src.length);
      // Nouvelle image : h de large, l de haut.
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < l; x++) {
          final nx = horaire ? h - 1 - y : y;
          final ny = horaire ? x : l - 1 - x;
          final p = (y * l + x) * 3, q = (ny * h + nx) * 3;
          dst[q] = src[p];
          dst[q + 1] = src[p + 1];
          dst[q + 2] = src[p + 2];
        }
      }
      return ImageRgb(h, l, dst);
    default:
      throw ArgumentError.value(degres, 'degres', 'rotation non gérée');
  }
}

/// Luminances d'une miniature [l] × [h] de [image] (moyenne par bloc). Un
/// pixel sur deux dans chaque sens, sauf pour une petite image : chaque bloc
/// doit recevoir au moins un pixel, quelle que soit l'orientation.
Float64List miniature(ImageRgb image, int l, int h) {
  final m = Float64List(l * h);
  final n = Uint32List(l * h);
  final pas = image.largeur >= 4 * l && image.hauteur >= 4 * h ? 2 : 1;
  for (var y = 0; y < image.hauteur; y += pas) {
    final my = y * h ~/ image.hauteur;
    for (var x = 0; x < image.largeur; x += pas) {
      final p = (y * image.largeur + x) * 3;
      final i = my * l + x * l ~/ image.largeur;
      m[i] +=
          0.299 * image.octets[p] +
          0.587 * image.octets[p + 1] +
          0.114 * image.octets[p + 2];
      n[i]++;
    }
  }
  for (var i = 0; i < m.length; i++) {
    if (n[i] > 0) m[i] /= n[i];
  }
  return m;
}

/// Rotation (0, 90, 180, 270) qui remet [flux] dans le sens de [photo] :
/// parmi celles qui donnent la même orientation (portrait ou paysage),
/// celle dont la miniature ressemble le plus à celle de la photo. Plus sûr
/// que les conventions d'orientation du capteur et de l'appareil.
int rotationVers(ImageRgb flux, ImageRgb photo) {
  const cote = 24;
  final photoPortrait = photo.hauteur > photo.largeur;
  final fluxPortrait = flux.hauteur > flux.largeur;
  final candidats = photoPortrait == fluxPortrait
      ? const [0, 180]
      : const [90, 270];
  final l = photoPortrait ? cote * 3 ~/ 4 : cote;
  final h = photoPortrait ? cote : cote * 3 ~/ 4;
  final cible = _normaliser(miniature(photo, l, h));
  // Miniature du flux dans son orientation, tournée ensuite pour chaque
  // candidat : tourner l'image entière coûterait une copie de plusieurs Mo.
  final quart = candidats.first == 90;
  final ml = quart ? h : l, mh = quart ? l : h;
  final mini = miniature(flux, ml, mh);
  var meilleure = candidats.first;
  var ecartMin = double.infinity;
  for (final r in candidats) {
    final m = _normaliser(_tournerGrille(mini, ml, mh, r));
    var ecart = 0.0;
    for (var i = 0; i < m.length; i++) {
      ecart += (m[i] - cible[i]) * (m[i] - cible[i]);
    }
    if (ecart < ecartMin) {
      ecartMin = ecart;
      meilleure = r;
    }
  }
  return meilleure;
}

// Centrée réduite : les écarts de luminosité entre flux et photo comptent
// moins que les formes.
/// Grille [m] de [l] × [h] valeurs tournée de [degres] (0, 90, 180 ou 270)
/// dans le sens des aiguilles d'une montre, comme [tourner].
Float64List _tournerGrille(Float64List m, int l, int h, int degres) {
  final r = Float64List(m.length);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < l; x++) {
      final q = switch (degres) {
        90 => x * h + (h - 1 - y),
        180 => (h - 1 - y) * l + (l - 1 - x),
        270 => (l - 1 - x) * h + y,
        _ => y * l + x,
      };
      r[q] = m[y * l + x];
    }
  }
  return r;
}

Float64List _normaliser(Float64List m) {
  final moyenne = m.reduce((a, b) => a + b) / m.length;
  var variance = 0.0;
  for (final v in m) {
    variance += (v - moyenne) * (v - moyenne);
  }
  final ecartType = math.sqrt(variance / m.length);
  return Float64List.fromList([
    for (final v in m) ecartType == 0 ? 0 : (v - moyenne) / ecartType,
  ]);
}

/// Table d'un gain en lumière linéaire : chaque niveau sRGB passe en
/// linéaire, est multiplié par [gain], puis revient en sRGB, écrêté à 255.
/// Comme un temps de pose multiplié, et non un simple éclaircissement des
/// niveaux affichés. Lève [ArgumentError] si [gain] n'est pas fini et ≥ 0.
Uint8List tableGain(double gain) {
  if (!gain.isFinite || gain < 0) {
    throw ArgumentError.value(gain, 'gain', 'doit être fini et ≥ 0');
  }
  return Uint8List.fromList([
    for (var i = 0; i < 256; i++)
      _octet(255 * lineaireVersSrgb(srgbVersLineaire(i / 255) * gain)),
  ]);
}

/// Applique [table] à chaque canal de [image], sur place. Si [image] peut
/// être partagée (résultat de [tourner], [flouter] ou
/// [flouterArrierePlan]), la copier d'abord.
void appliquerTable(ImageRgb image, Uint8List table) {
  final o = image.octets;
  for (var i = 0; i < o.length; i++) {
    o[i] = table[o[i]];
  }
}

/// Applique un gain d'exposition [gain] à [image], sur place (voir
/// [appliquerTable] pour une image partagée).
void appliquerGain(ImageRgb image, double gain) {
  if (gain == 1) return;
  appliquerTable(image, tableGain(gain));
}

/// Ajoute un grain gaussien d'écart type [ecartType] (niveaux de 0 à 1), le
/// même sur les trois canaux (grain de luminance), sur place. La [graine]
/// fixe le tirage : le grain ne « bouge » pas quand un autre réglage change.
/// Voir [appliquerTable] pour une image partagée.
void ajouterGrain(ImageRgb image, double ecartType, {int graine = 1}) {
  if (ecartType <= 0) return;
  final alea = math.Random(graine);
  final amplitude = 255 * ecartType;
  final o = image.octets;
  double? reserve;
  for (var i = 0; i < o.length; i += 3) {
    // Box-Muller : deux tirages gaussiens par paire d'uniformes.
    double g;
    if (reserve != null) {
      g = reserve;
      reserve = null;
    } else {
      final u1 = 1 - alea.nextDouble(), u2 = alea.nextDouble();
      final r = math.sqrt(-2 * math.log(u1));
      g = r * math.cos(2 * math.pi * u2);
      reserve = r * math.sin(2 * math.pi * u2);
    }
    final d = g * amplitude;
    o[i] = _octet(o[i] + d);
    o[i + 1] = _octet(o[i + 1] + d);
    o[i + 2] = _octet(o[i + 2] + d);
  }
}

// ── Flou de l'arrière-plan ─────────────────────────────────────────────────

/// Masque du sujet : pour chaque pixel, confiance de 0 (arrière-plan) à 1
/// (sujet), ligne après ligne.
class MasqueSujet {
  /// Crée un masque ; [valeurs] contient largeur × hauteur confiances.
  MasqueSujet(this.largeur, this.hauteur, this.valeurs) {
    if (largeur <= 0 || hauteur <= 0 || valeurs.length != largeur * hauteur) {
      throw ArgumentError('Taille de masque incohérente');
    }
  }

  /// Largeur en pixels.
  final int largeur;

  /// Hauteur en pixels.
  final int hauteur;

  /// Confiances, ligne après ligne.
  final Float32List valeurs;

  /// Part de l'image occupée par le sujet (confiance > 0,5).
  double get partSujet {
    var n = 0;
    for (final v in valeurs) {
      if (v > 0.5) n++;
    }
    return n / valeurs.length;
  }

  /// Confiance au point ([u], [v]) en coordonnées relatives (0 à 1),
  /// interpolée entre les quatre pixels voisins.
  double a(double u, double v) {
    final x = (u * largeur - 0.5).clamp(0, largeur - 1).toDouble();
    final y = (v * hauteur - 0.5).clamp(0, hauteur - 1).toDouble();
    final x0 = x.floor(), y0 = y.floor();
    final x1 = math.min(x0 + 1, largeur - 1);
    final y1 = math.min(y0 + 1, hauteur - 1);
    final fx = x - x0, fy = y - y0;
    final haut =
        valeurs[y0 * largeur + x0] * (1 - fx) + valeurs[y0 * largeur + x1] * fx;
    final bas =
        valeurs[y1 * largeur + x0] * (1 - fx) + valeurs[y1 * largeur + x1] * fx;
    return haut * (1 - fy) + bas * fy;
  }

  /// Copie adoucie (flou boîte de [rayon] pixels du masque) : transition
  /// progressive entre sujet et arrière-plan, sans liseré.
  MasqueSujet adouci(int rayon) {
    if (rayon <= 0) return this;
    final tampon = Float32List(valeurs.length);
    final sortie = Float32List.fromList(valeurs);
    _boiteFloat(sortie, tampon, largeur, hauteur, rayon, horizontal: true);
    _boiteFloat(tampon, sortie, largeur, hauteur, rayon, horizontal: false);
    return MasqueSujet(largeur, hauteur, sortie);
  }
}

void _boiteFloat(
  Float32List src,
  Float32List dst,
  int l,
  int h,
  int r, {
  required bool horizontal,
}) {
  final lignes = horizontal ? h : l, n = horizontal ? l : h;
  final pas = horizontal ? 1 : l;
  for (var ligne = 0; ligne < lignes; ligne++) {
    final debut = horizontal ? ligne * l : ligne;
    var somme = 0.0;
    for (var k = -r; k <= r; k++) {
      somme += src[debut + k.clamp(0, n - 1) * pas];
    }
    for (var i = 0; i < n; i++) {
      dst[debut + i * pas] = somme / (2 * r + 1);
      somme +=
          src[debut + math.min(i + r + 1, n - 1) * pas] -
          src[debut + math.max(i - r, 0) * pas];
    }
  }
}

// Une passe de flou boîte de rayon [r] sur les trois canaux, de [src] vers
// [dst], horizontale ou verticale. Bords prolongés.
void _boite(
  Uint8List src,
  Uint8List dst,
  int l,
  int h,
  int r, {
  required bool horizontal,
}) {
  final lignes = horizontal ? h : l, n = horizontal ? l : h;
  final pas = (horizontal ? 1 : l) * 3;
  final taille = 2 * r + 1;
  for (var ligne = 0; ligne < lignes; ligne++) {
    final debut = (horizontal ? ligne * l : ligne) * 3;
    for (var c = 0; c < 3; c++) {
      var somme = 0;
      for (var k = -r; k <= r; k++) {
        somme += src[debut + k.clamp(0, n - 1) * pas + c];
      }
      for (var i = 0; i < n; i++) {
        dst[debut + i * pas + c] = (somme + (taille >> 1)) ~/ taille;
        somme +=
            src[debut + math.min(i + r + 1, n - 1) * pas + c] -
            src[debut + math.max(i - r, 0) * pas + c];
      }
    }
  }
}

/// Copie floutée de [image] : trois passes de flou boîte, proches d'un flou
/// gaussien d'écart type [rayon] / 2, en temps indépendant du rayon.
/// Renvoie [image] elle-même si le rayon arrondi est nul : la copier avant
/// une fonction « sur place » ([appliquerGain], [appliquerTable], [ajouterGrain]) si [image] doit rester intacte.
ImageRgb flouter(ImageRgb image, double rayon) {
  final r = (rayon / 2).round();
  if (r <= 0) return image;
  final l = image.largeur, h = image.hauteur;
  final a = Uint8List.fromList(image.octets);
  final b = Uint8List(a.length);
  for (var passe = 0; passe < 3; passe++) {
    _boite(a, b, l, h, r, horizontal: true);
    _boite(b, a, l, h, r, horizontal: false);
  }
  return ImageRgb(l, h, a);
}

// Une passe de flou boîte de rayon [r] sur un plan (un seul canal), de
// [src] vers [dst], horizontale ou verticale. Bords prolongés.
void _boitePlan(
  Uint16List src,
  Uint16List dst,
  int l,
  int h,
  int r, {
  required bool horizontal,
}) {
  final lignes = horizontal ? h : l, n = horizontal ? l : h;
  final pas = horizontal ? 1 : l;
  final taille = 2 * r + 1;
  for (var ligne = 0; ligne < lignes; ligne++) {
    final debut = horizontal ? ligne * l : ligne;
    var somme = 0;
    for (var k = -r; k <= r; k++) {
      somme += src[debut + k.clamp(0, n - 1) * pas];
    }
    for (var i = 0; i < n; i++) {
      dst[debut + i * pas] = (somme + (taille >> 1)) ~/ taille;
      somme +=
          src[debut + math.min(i + r + 1, n - 1) * pas] -
          src[debut + math.max(i - r, 0) * pas];
    }
  }
}

// Trois passes de flou boîte sur [plan], comme [flouter] ; [tampon] de
// même taille.
void _flouterPlan(Uint16List plan, Uint16List tampon, int l, int h, int r) {
  for (var passe = 0; passe < 3; passe++) {
    _boitePlan(plan, tampon, l, h, r, horizontal: true);
    _boitePlan(tampon, plan, l, h, r, horizontal: false);
  }
}

/// Flou du fond seul : chaque pixel compte selon sa part de fond
/// (1 − [masque]), et le résultat est divisé par le poids flouté. Les
/// couleurs du sujet ne débordent pas sur le fond : pas de liseré clair
/// autour d'un sujet clair (E10 de la revue finale). Là où aucun fond n'est
/// à portée (sous le sujet), le pixel d'origine est gardé ; sans sujet, le
/// flou est celui de [flouter].
ImageRgb _flouterFond(ImageRgb image, MasqueSujet masque, double rayon) {
  final r = (rayon / 2).round();
  if (r <= 0) return image;
  final l = image.largeur, h = image.hauteur, n = l * h;
  // Poids du fond, de 0 (sujet) à 255 (fond) ; plans en 16 bits : la
  // mémoire reste modeste en pleine définition.
  final poids = Uint16List(n);
  var toutFond = true;
  for (var y = 0; y < h; y++) {
    final v = (y + 0.5) / h;
    for (var x = 0; x < l; x++) {
      final w = (255 * (1 - masque.a((x + 0.5) / l, v).clamp(0.0, 1.0)))
          .round();
      poids[y * l + x] = w;
      if (w < 255) toutFond = false;
    }
  }
  if (toutFond) return flouter(image, rayon);
  final tampon = Uint16List(n);
  final poidsFlou = Uint16List.fromList(poids);
  _flouterPlan(poidsFlou, tampon, l, h, r);
  final sortie = Uint8List.fromList(image.octets);
  final plan = Uint16List(n);
  for (var c = 0; c < 3; c++) {
    for (var i = 0; i < n; i++) {
      plan[i] = image.octets[i * 3 + c] * poids[i];
    }
    _flouterPlan(plan, tampon, l, h, r);
    for (var i = 0; i < n; i++) {
      final p = poidsFlou[i];
      if (p > 0) sortie[i * 3 + c] = _octet(plan[i] / p);
    }
  }
  return ImageRgb(l, h, sortie);
}

/// [nette] là où [masque] voit le sujet, [floue] ailleurs, avec une
/// transition progressive. Les deux images ont la même taille ; le masque
/// peut être plus petit (il est agrandi).
ImageRgb composer(ImageRgb nette, ImageRgb floue, MasqueSujet masque) {
  if (nette.largeur != floue.largeur || nette.hauteur != floue.hauteur) {
    throw ArgumentError('Images de tailles différentes');
  }
  final l = nette.largeur, h = nette.hauteur;
  final o = Uint8List(nette.octets.length);
  for (var y = 0; y < h; y++) {
    final v = (y + 0.5) / h;
    for (var x = 0; x < l; x++) {
      final m = masque.a((x + 0.5) / l, v).clamp(0.0, 1.0);
      final p = (y * l + x) * 3;
      for (var c = 0; c < 3; c++) {
        o[p + c] = (nette.octets[p + c] * m + floue.octets[p + c] * (1 - m))
            .round();
      }
    }
  }
  return ImageRgb(l, h, o);
}

/// Flou de l'arrière-plan de [image] : rayon [rayonRelatif] × grand côté,
/// sujet gardé net selon [masque] (adouci). Renvoie [image] elle-même si le
/// rayon fait moins de 1 pixel : la copier avant une fonction
/// « sur place » ([appliquerGain], [appliquerTable], [ajouterGrain]) si [image] doit rester intacte.
ImageRgb flouterArrierePlan(
  ImageRgb image,
  MasqueSujet masque,
  double rayonRelatif,
) {
  final rayon = rayonRelatif * math.max(image.largeur, image.hauteur);
  if (rayon < 1) return image;
  // Bord adouci sur environ 1 % du grand côté du masque.
  final doux = masque.adouci(
    math.max(1, (0.01 * math.max(masque.largeur, masque.hauteur)).round()),
  );
  return composer(image, _flouterFond(image, masque, rayon), doux);
}
