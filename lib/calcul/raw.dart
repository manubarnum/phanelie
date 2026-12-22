// Outil 5 — Du capteur à l'image (RAW). Dart pur, aucun import Flutter.
//
// Conventions :
// - Les images sont en RVB flottant ; 0 = noir, 1 = blanc du JPEG.
// - Sauf mention contraire, les valeurs sont LINÉAIRES et peuvent dépasser 1
//   (marge du RAW jusqu'à 2). Seuls `quantifier`, `simulerJpeg`, `versRgba8`
//   et `octetSrgb` bornent les valeurs.
// - L'exposition se compte en tiers d'IL entiers : +3 tiers = +1 IL = ×2
//   (signe + : plus de lumière).

import 'dart:math' as math;
import 'dart:typed_data';

import 'balance_blancs.dart' show Rvb, coefficients;
import 'image_lineaire.dart';

/// Les 6 pages de l'outil, dans l'ordre d'affichage.
enum EtapeRaw {
  photosites,
  matriceBayer,
  dematricage,
  balanceEtCouleurs,
  courbeGamma,
  rawContreJpeg,
}

/// Couleur du filtre posé sur un photosite.
enum CouleurBayer { rouge, vert, bleu }

/// Méthode de dématriçage.
enum Dematricage { plusProcheVoisin, bilineaire }

/// Marge du RAW au-dessus du blanc du JPEG, en tiers d'IL
/// (3 tiers = 1 IL : le blanc du RAW vaut 2 × le blanc du JPEG).
const int margeRawTiers = 3;

/// Courbe sRGB inverse : valeur codée sRGB [c] (0 – 1) → valeur linéaire.
double srgbVersLineaire(double c) {
  if (c <= 0.04045) return c / 12.92;
  return math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

/// Courbe sRGB : valeur linéaire [l] → valeur codée (0 – 1).
/// [l] est d'abord bornée à [0, 1].
double lineaireVersSrgb(double l) {
  final v = l.clamp(0.0, 1.0).toDouble();
  if (v <= 0.0031308) return 12.92 * v;
  return 1.055 * math.pow(v, 1 / 2.4) - 0.055;
}

/// Pas de la table de [octetSrgb] : valeurs linéaires de 0 à 1 par 1/16 384.
const int _pasTableSrgb = 16384;

final Uint8List _tableSrgb = Uint8List.fromList([
  for (var i = 0; i <= _pasTableSrgb; i++)
    (lineaireVersSrgb(i / _pasTableSrgb) * 255).round(),
]);

/// Octet codé sRGB (0 – 255) d'une valeur linéaire [l], bornée à [0, 1], lu
/// dans une table : un niveau d'écart au plus avec
/// `round(lineaireVersSrgb(l) × 255)`, sans puissance par valeur.
int octetSrgb(double l) =>
    _tableSrgb[(l.clamp(0.0, 1.0) * _pasTableSrgb).round()];

/// Octets RVBA codés sRGB d'une image linéaire (alpha 255), par la table de
/// [octetSrgb] : comme `versRgba8(appliquerGamma(image))`, en plus rapide.
Uint8List versRgba8Srgb(ImageLineaire image) {
  final n = image.largeur * image.hauteur;
  final d = image.donnees;
  final rgba = Uint8List(n * 4);
  for (var p = 0; p < n; p++) {
    rgba[p * 4] = octetSrgb(d[p * 3]);
    rgba[p * 4 + 1] = octetSrgb(d[p * 3 + 1]);
    rgba[p * 4 + 2] = octetSrgb(d[p * 3 + 2]);
    rgba[p * 4 + 3] = 255;
  }
  return rgba;
}

/// Octets RVBA codés sRGB (alpha ignoré) → image linéaire. Une table de
/// 256 valeurs évite une puissance par valeur.
ImageLineaire lineariserRgba8(Uint8List rgba, int largeur, int hauteur) {
  if (largeur < 1 || hauteur < 1 || rgba.length != largeur * hauteur * 4) {
    throw ArgumentError('Taille incohérente : $largeur × $hauteur');
  }
  final table = Float32List.fromList([
    for (var v = 0; v < 256; v++) srgbVersLineaire(v / 255),
  ]);
  final n = largeur * hauteur;
  final d = Float32List(n * 3);
  for (var p = 0; p < n; p++) {
    d[p * 3] = table[rgba[p * 4]];
    d[p * 3 + 1] = table[rgba[p * 4 + 1]];
    d[p * 3 + 2] = table[rgba[p * 4 + 2]];
  }
  return ImageLineaire(largeur: largeur, hauteur: hauteur, donnees: d);
}

ImageLineaire _transformer(ImageLineaire image, double Function(double) f) {
  final sortie = Float32List(image.donnees.length);
  for (var i = 0; i < sortie.length; i++) {
    sortie[i] = f(image.donnees[i]);
  }
  return ImageLineaire(
    largeur: image.largeur,
    hauteur: image.hauteur,
    donnees: sortie,
  );
}

/// Passe une image codée sRGB en valeurs linéaires.
ImageLineaire lineariser(ImageLineaire image) =>
    _transformer(image, srgbVersLineaire);

/// Applique la courbe sRGB à une image linéaire.
/// [dosage] de 0 (image linéaire inchangée, terne) à 1 (courbe complète) :
/// résultat = (1 − dosage) × l + dosage × sRGB(l).
/// Lève [ArgumentError] si [dosage] sort de [0, 1].
ImageLineaire appliquerGamma(ImageLineaire image, {double dosage = 1}) {
  if (dosage < 0 || dosage > 1) {
    throw ArgumentError('Dosage hors de [0, 1] : $dosage');
  }
  return _transformer(
    image,
    (l) => (1 - dosage) * l + dosage * lineaireVersSrgb(l),
  );
}

/// Gain linéaire d'un écart d'exposition en tiers d'IL : 2^(tiers / 3).
/// +3 → ×2 ; −6 → ×0,25.
double gainTiers(int tiers) => math.pow(2, tiers / 3).toDouble();

/// Change l'exposition d'une image linéaire de [tiers] tiers d'IL
/// (positif = plus clair), sans écrêtage.
ImageLineaire exposer(ImageLineaire image, int tiers) {
  final gain = gainTiers(tiers);
  return _transformer(image, (v) => v * gain);
}

/// Couleur du photosite (x, y) dans le motif RGGB :
/// (pair, pair) rouge ; (impair, impair) bleu ; sinon vert.
CouleurBayer couleurBayer(int x, int y) {
  if (x.isEven && y.isEven) return CouleurBayer.rouge;
  if (x.isOdd && y.isOdd) return CouleurBayer.bleu;
  return CouleurBayer.vert;
}

/// Données brutes du capteur : une seule valeur linéaire par photosite,
/// ligne par ligne.
class Mosaique {
  /// Largeur en photosites.
  final int largeur;

  /// Hauteur en photosites.
  final int hauteur;

  /// Une valeur par photosite ; longueur = largeur × hauteur.
  final Float32List valeurs;

  /// Lève [ArgumentError] si la longueur de [valeurs] n'est pas
  /// largeur × hauteur.
  Mosaique(this.largeur, this.hauteur, this.valeurs) {
    if (largeur < 1 || hauteur < 1 || valeurs.length != largeur * hauteur) {
      throw ArgumentError('Mosaïque incohérente : $largeur × $hauteur');
    }
  }
}

void _verifierDimensionsBayer(int largeur, int hauteur) {
  if (largeur < 2 || hauteur < 2 || largeur.isOdd || hauteur.isOdd) {
    throw ArgumentError(
      'Dimensions paires et ≥ 2 attendues : $largeur × $hauteur',
    );
  }
}

int _canal(CouleurBayer c) => c.index; // rouge 0, vert 1, bleu 2

/// Simule le capteur : ne garde, pour chaque pixel, que le canal de
/// `couleurBayer(x, y)`.
/// Lève [ArgumentError] si une dimension est impaire ou < 2.
Mosaique mosaique(ImageLineaire image) {
  _verifierDimensionsBayer(image.largeur, image.hauteur);
  final valeurs = Float32List(image.largeur * image.hauteur);
  for (var y = 0; y < image.hauteur; y++) {
    for (var x = 0; x < image.largeur; x++) {
      final p = y * image.largeur + x;
      valeurs[p] = image.donnees[p * 3 + _canal(couleurBayer(x, y))];
    }
  }
  return Mosaique(image.largeur, image.hauteur, valeurs);
}

/// Vue de la mosaïque en gris : r = v = b = valeur du photosite.
ImageLineaire mosaiqueEnGris(Mosaique m) {
  final donnees = Float32List(m.valeurs.length * 3);
  for (var p = 0; p < m.valeurs.length; p++) {
    donnees[p * 3] = m.valeurs[p];
    donnees[p * 3 + 1] = m.valeurs[p];
    donnees[p * 3 + 2] = m.valeurs[p];
  }
  return ImageLineaire(
    largeur: m.largeur,
    hauteur: m.hauteur,
    donnees: donnees,
  );
}

/// Vue colorisée de la mosaïque : la valeur dans le canal de son filtre,
/// 0 dans les deux autres.
ImageLineaire mosaiqueColorisee(Mosaique m) {
  final donnees = Float32List(m.valeurs.length * 3);
  for (var y = 0; y < m.hauteur; y++) {
    for (var x = 0; x < m.largeur; x++) {
      final p = y * m.largeur + x;
      donnees[p * 3 + _canal(couleurBayer(x, y))] = m.valeurs[p];
    }
  }
  return ImageLineaire(
    largeur: m.largeur,
    hauteur: m.hauteur,
    donnees: donnees,
  );
}

/// Quantifie sur [bits] bits (8, 12 ou 14) entre 0 et [blanc] :
/// la valeur est bornée à [0, blanc], puis vaut
/// round(v / blanc × (2^bits − 1)) × blanc / (2^bits − 1).
/// Lève [ArgumentError] si [bits] ∉ {8, 12, 14} ou si [blanc] ≤ 0.
ImageLineaire quantifier(ImageLineaire image, int bits, {double blanc = 1}) {
  if (bits != 8 && bits != 12 && bits != 14) {
    throw ArgumentError('Bits attendus : 8, 12 ou 14 (reçu $bits)');
  }
  if (blanc <= 0) throw ArgumentError('Blanc ≤ 0 : $blanc');
  final niveaux = (1 << bits) - 1;
  return _transformer(image, (v) {
    final borne = v.clamp(0.0, blanc);
    return (borne / blanc * niveaux).round() * blanc / niveaux;
  });
}

/// Reconstruit une image RVB à partir de la mosaïque.
///
/// - [Dematricage.plusProcheVoisin] : dans le bloc 2×2 d'origine
///   (x − x % 2, y − y % 2), rouge = photosite haut gauche, bleu = photosite
///   bas droite ; vert = le photosite lui-même s'il est vert, sinon son
///   voisin horizontal dans le bloc.
/// - [Dematricage.bilineaire] : un canal vaut la valeur du photosite s'il
///   est de cette couleur, sinon la moyenne des photosites de cette couleur
///   dans la fenêtre 3×3 limitée à l'image (bords = moyenne des voisins
///   existants).
///
/// Lève [ArgumentError] si une dimension est impaire ou < 2.
ImageLineaire dematricer(Mosaique mosaique, Dematricage methode) {
  final l = mosaique.largeur;
  final h = mosaique.hauteur;
  _verifierDimensionsBayer(l, h);
  final m = mosaique.valeurs;
  final donnees = Float32List(l * h * 3);

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < l; x++) {
      final i = (y * l + x) * 3;
      final couleur = couleurBayer(x, y);
      switch (methode) {
        case Dematricage.plusProcheVoisin:
          final x0 = x - x % 2;
          final y0 = y - y % 2;
          donnees[i] = m[y0 * l + x0];
          donnees[i + 1] = couleur == CouleurBayer.vert
              ? m[y * l + x]
              : m[y * l + (x ^ 1)];
          donnees[i + 2] = m[(y0 + 1) * l + x0 + 1];
        case Dematricage.bilineaire:
          for (final c in CouleurBayer.values) {
            if (c == couleur) {
              donnees[i + _canal(c)] = m[y * l + x];
              continue;
            }
            var somme = 0.0;
            var nombre = 0;
            for (var vy = y - 1; vy <= y + 1; vy++) {
              if (vy < 0 || vy >= h) continue;
              for (var vx = x - 1; vx <= x + 1; vx++) {
                if (vx < 0 || vx >= l) continue;
                if (couleurBayer(vx, vy) != c) continue;
                somme += m[vy * l + vx];
                nombre++;
              }
            }
            donnees[i + _canal(c)] = nombre == 0 ? 0 : somme / nombre;
          }
      }
    }
  }
  return ImageLineaire(largeur: l, hauteur: h, donnees: donnees);
}

/// Multiplie chaque canal d'une image linéaire par son coefficient
/// (balance des blancs), sans écrêtage.
ImageLineaire appliquerMultiplicateurs(ImageLineaire image, Rvb coefficients) {
  final sortie = Float32List(image.donnees.length);
  for (var i = 0; i < sortie.length; i += 3) {
    sortie[i] = image.donnees[i] * coefficients.r;
    sortie[i + 1] = image.donnees[i + 1] * coefficients.g;
    sortie[i + 2] = image.donnees[i + 2] * coefficients.b;
  }
  return ImageLineaire(
    largeur: image.largeur,
    hauteur: image.hauteur,
    donnees: sortie,
  );
}

/// Ajoute un bruit pseudo-aléatoire reproductible, de moyenne nulle et
/// d'écart-type [ecartType] (en valeur linéaire), sans écrêtage.
///
/// Générateur maison (la suite de `Random(graine)` n'est pas garantie d'une
/// version de Dart à l'autre) : e ← (e × 1664525 + 1013904223) mod 2³²,
/// u = e / 2³² ; bruit = (u₁ + u₂ + u₃ + u₄ − 2) × √3 × écart-type
/// (la variance de la somme de 4 tirages uniformes vaut 4/12).
/// Lève [ArgumentError] si [ecartType] < 0.
ImageLineaire ajouterBruit(
  ImageLineaire image, {
  required double ecartType,
  int graine = 1,
}) {
  if (ecartType < 0) throw ArgumentError('Écart-type négatif : $ecartType');
  final sortie = Float32List.fromList(image.donnees);
  if (ecartType == 0) {
    return ImageLineaire(
      largeur: image.largeur,
      hauteur: image.hauteur,
      donnees: sortie,
    );
  }
  const modulo = 4294967296; // 2^32
  final racine3 = math.sqrt(3);
  var e = graine % modulo;
  for (var i = 0; i < sortie.length; i++) {
    var somme = 0.0;
    for (var k = 0; k < 4; k++) {
      // e < 2^32 et 1664525 < 2^21 : le produit reste < 2^53 (exact).
      e = (e * 1664525 + 1013904223) % modulo;
      somme += e / modulo;
    }
    sortie[i] = sortie[i] + (somme - 2) * racine3 * ecartType;
  }
  return ImageLineaire(
    largeur: image.largeur,
    hauteur: image.hauteur,
    donnees: sortie,
  );
}

/// Simule l'enregistrement RAW d'une scène linéaire exposée de
/// [expositionTiers] tiers d'IL : exposition → bruit → quantification
/// 14 bits avec un blanc à `gainTiers(margeRawTiers)` = 2.
/// Résultat linéaire, de 0 à 2 (le RAW garde ≈ 1 IL au-dessus du blanc
/// du JPEG).
ImageLineaire simulerRaw(
  ImageLineaire scene,
  int expositionTiers, {
  double bruit = 0,
  int graine = 1,
}) {
  final exposee = exposer(scene, expositionTiers);
  final bruitee = ajouterBruit(exposee, ecartType: bruit, graine: graine);
  return quantifier(bruitee, 14, blanc: gainTiers(margeRawTiers));
}

/// Simule l'enregistrement JPEG de la même scène : exposition → bruit →
/// écrêtage à [0, 1] → courbe sRGB → quantification 8 bits → retour en
/// linéaire. Résultat linéaire, de 0 à 1.
/// (Pas de compression JPEG réelle : 8 bits + gamma + écrêtage.)
ImageLineaire simulerJpeg(
  ImageLineaire scene,
  int expositionTiers, {
  double bruit = 0,
  int graine = 1,
}) {
  final exposee = exposer(scene, expositionTiers);
  final bruitee = ajouterBruit(exposee, ecartType: bruit, graine: graine);
  final ecretee = _transformer(bruitee, (v) => v.clamp(0.0, 1.0).toDouble());
  return lineariser(quantifier(appliquerGamma(ecretee), 8));
}

/// Fichier enregistré, page « RAW contre JPEG ».
enum FormatFichier { raw, jpeg }

/// Cas de la page « RAW contre JPEG » : photo trop claire ou trop sombre.
enum CasRawJpeg { hautesLumieres, ombres }

/// Valeur affichée (0 à 1) d'une valeur linéaire [l] après la courbe sRGB
/// dosée par [dosage], comme [appliquerGamma] pour un seul pixel.
double courbeTonale(double l, double dosage) {
  if (dosage < 0 || dosage > 1) {
    throw ArgumentError('Dosage hors de [0, 1] : $dosage');
  }
  return (1 - dosage) * l + dosage * lineaireVersSrgb(l);
}

// ── Pages de l'écran ───────────────────────────────────────────────────────

double _luminancePixel(Float32List d, int p) =>
    0.2126 * d[p * 3] + 0.7152 * d[p * 3 + 1] + 0.0722 * d[p * 3 + 2];

/// Saturation des photosites : le blanc du RAW, [margeRawTiers] au-dessus
/// du blanc du JPEG (2 : 1 IL plus haut).
final double saturationPhotosites = gainTiers(margeRawTiers);

/// Page 1 : ce que comptent des photosites sans filtre — la luminance de
/// la scène exposée de [tiers] tiers d'IL, en gris, écrêtée au blanc de
/// l'écran. Si [marquer], les photosites saturés (au blanc du RAW, comme à
/// la page 6) sont hachurés de rouge et de blanc (pas seulement colorés).
ImageLineaire photositesGris(
  ImageLineaire scene,
  int tiers, {
  bool marquer = true,
}) {
  final gain = gainTiers(tiers);
  final l = scene.largeur;
  final sortie = Float32List(scene.donnees.length);
  for (var p = 0; p < l * scene.hauteur; p++) {
    final v = _luminancePixel(scene.donnees, p) * gain;
    if (marquer && v >= saturationPhotosites) {
      final rayure = ((p % l) + (p ~/ l)) % 4 < 2;
      sortie[p * 3] = 1;
      sortie[p * 3 + 1] = rayure ? 0 : 1;
      sortie[p * 3 + 2] = rayure ? 0 : 1;
    } else {
      sortie.fillRange(p * 3, p * 3 + 3, math.min(v, 1.0));
    }
  }
  return ImageLineaire(largeur: l, hauteur: scene.hauteur, donnees: sortie);
}

/// Part (de 0 à 1) des photosites sans filtre saturés (au blanc du RAW) à
/// [tiers] tiers d'IL.
double partSatureeGris(ImageLineaire scene, int tiers) {
  final gain = gainTiers(tiers);
  final n = scene.largeur * scene.hauteur;
  var satures = 0;
  for (var p = 0; p < n; p++) {
    if (_luminancePixel(scene.donnees, p) * gain >= saturationPhotosites) {
      satures++;
    }
  }
  return satures / n;
}

/// Page 1 : dégradé des ombres codé sur [bits] bits linéaires — de 0 au
/// 1/64 de la plage, quantifié, puis éclairci 64 fois pour l'écran. Une
/// ligne de [largeur] pixels.
///
/// Plafonné au dernier code de la zone : sans cela, le bout du dégradé
/// s'arrondirait au code suivant (3,98 → 4 sur 8 bits), qui en sort, et
/// la bande montrerait un palier de plus que le nombre de niveaux annoncé
/// ([NiveauxOmbres.niveaux]).
ImageLineaire degradeOmbres(int bits, {int largeur = 256}) {
  final max = (1 << bits) - 1;
  final dernier = (max ~/ 64) / max;
  final rampe = imageDegrade(largeur, 1);
  final ombres = _transformer(rampe, (v) => v / 64);
  return _transformer(
    quantifier(ombres, bits),
    (v) => math.min(v, dernier) * 64,
  );
}

/// Le même dégradé dans un JPEG : 8 bits après la courbe sRGB, plafonné
/// au dernier code de la zone (33 ; le bout du dégradé tomberait sur 34).
ImageLineaire degradeOmbresJpeg({int largeur = 256}) {
  final dernier = (NiveauxOmbres.jpeg.niveaux - 1) / 255;
  final ombres = _transformer(imageDegrade(largeur, 1), (v) => v / 64);
  final codes = _transformer(
    quantifier(appliquerGamma(ombres), 8),
    (v) => math.min(v, dernier),
  );
  return _transformer(lineariser(codes), (v) => v * 64);
}

/// Page 1 : les codages comparés dans les ombres.
enum NiveauxOmbres {
  /// 8 bits linéaires, sans courbe.
  sansCourbe8(8),

  /// JPEG : 8 bits après la courbe sRGB, qui réserve plus de codes aux
  /// ombres.
  jpeg(8),
  raw12(12),
  raw14(14);

  const NiveauxOmbres(this.bits);
  final int bits;

  /// Le dégradé des ombres ainsi codé ([degradeOmbres] ou
  /// [degradeOmbresJpeg]).
  ImageLineaire degrade({int largeur = 256}) => this == jpeg
      ? degradeOmbresJpeg(largeur: largeur)
      : degradeOmbres(bits, largeur: largeur);

  /// Codes dont la valeur tombe dans les ombres (le 1/64 le plus sombre de
  /// la plage) : 4, 34, 64 et 256.
  int get niveaux {
    final max = (1 << bits) - 1;
    var n = 0;
    while (n <= max) {
      final v = this == jpeg ? srgbVersLineaire(n / max) : n / max;
      if (v > 1 / 64) break;
      n++;
    }
    return n;
  }
}

/// Sensibilité relative des photosites rouges, verts et bleus à la lumière
/// du jour (valeurs typiques) : les données brutes d'un RAW sont verdâtres.
const Rvb sensibiliteCapteur = (r: 0.5, g: 1, b: 0.65);

/// Lumière supposée des extraits, en kelvins.
const double lumiereExtraitsK = 5500;

/// Page 4 : ce que mesure un vrai capteur — la scène vue à travers sa
/// sensibilité, puis la mosaïque de Bayer.
Mosaique capterBrut(ImageLineaire scene) =>
    mosaique(appliquerMultiplicateurs(scene, sensibiliteCapteur));

/// Multiplicateurs de la balance des blancs d'un appareil réglé sur
/// [reglageK] : compenser la sensibilité du capteur, puis l'écart entre la
/// lumière des extraits et le réglage. Réglage = lumière : la scène
/// d'origine.
Rvb multiplicateursBalance(double reglageK) {
  final c = coefficients(lumiereExtraitsK, reglageK, 0);
  return (
    r: c.r / sensibiliteCapteur.r,
    g: c.g / sensibiliteCapteur.g,
    b: c.b / sensibiliteCapteur.b,
  );
}

/// Page 6 : exposition de la prise de chaque cas, en tiers d'IL.
int tiersPrise(CasRawJpeg cas) => switch (cas) {
  CasRawJpeg.hautesLumieres => 4,
  CasRawJpeg.ombres => -6,
};

/// Bruit de la prise (écart-type, linéaire).
const double bruitPrise = 0.002;

/// Page 6 : le fichier [format] de la prise du cas [cas], développé avec
/// une correction de [correctionTiers] tiers d'IL. Résultat linéaire.
ImageLineaire developperPrise(
  ImageLineaire scene,
  CasRawJpeg cas,
  FormatFichier format,
  int correctionTiers,
) {
  final tiers = tiersPrise(cas);
  final fichier = format == FormatFichier.raw
      ? simulerRaw(scene, tiers, bruit: bruitPrise)
      : simulerJpeg(scene, tiers, bruit: bruitPrise);
  return exposer(fichier, correctionTiers);
}

/// Page 6 : part (de 0 à 1) des pixels dont un canal au moins est écrêté
/// dans le fichier [format] de la prise du cas [cas] (sans bruit) : au
/// blanc du RAW ([margeRawTiers] au-dessus de 1) ou à celui du JPEG (1).
double partEcretee(ImageLineaire scene, CasRawJpeg cas, FormatFichier format) {
  final gain = gainTiers(tiersPrise(cas));
  final seuil = format == FormatFichier.raw ? gainTiers(margeRawTiers) : 1.0;
  final d = scene.donnees;
  final n = scene.largeur * scene.hauteur;
  var ecretes = 0;
  for (var p = 0; p < n; p++) {
    if (d[p * 3] * gain >= seuil ||
        d[p * 3 + 1] * gain >= seuil ||
        d[p * 3 + 2] * gain >= seuil) {
      ecretes++;
    }
  }
  return ecretes / n;
}
