// Outil 9 — Développer un RAW : chaîne de développement sur image linéaire.
// Dart pur : aucun import Flutter.
//
// Les amplitudes (vibrance ; TSL : 6 bandes de 60°, teinte ±30°, luminance
// ±1 IL ; netteté : flou 3×3 ; bruit : bilatéral 5×5, sigma 0,1) sont à
// ajuster à l'essai.

import 'dart:math';
import 'dart:typed_data';

import 'balance_blancs.dart' as bdb;
import 'image_lineaire.dart';
import 'raw.dart' show lineaireVersSrgb, srgbVersLineaire;

/// Les 8 étapes du développement, dans l'ordre de la chaîne.
enum EtapeDeveloppement {
  recadrage,
  correctionsObjectif,
  balanceBlancs,
  exposition,
  hautesLumieresOmbres,
  tonalites,
  couleurs,
  netteteEtBruit,
}

/// Bandes de teinte des réglages TSL : 6 bandes de 60°, centrées sur
/// 0° (rouge), 60°, 120°, 180°, 240° et 300° (magenta).
enum BandeTeinte {
  rouge,
  jaune,
  vert,
  cyan,
  bleu,
  magenta;

  /// Centre de la bande, en degrés sur le cercle des teintes.
  double get centreDeg => index * 60.0;
}

/// Réglage TSL d'une bande : chaque valeur va de −1 à +1, 0 = neutre.
/// - [teinte] : décalage de teinte (+1 = +30° sur le cercle) ;
/// - [saturation] : −1 = gris, +1 = saturation doublée ;
/// - [luminance] : en IL (−1 = moitié moins clair, +1 = deux fois plus clair).
class ReglageTsl {
  const ReglageTsl({this.teinte = 0, this.saturation = 0, this.luminance = 0});

  final double teinte, saturation, luminance;

  /// Vrai si le réglage ne change rien.
  bool get estNeutre => teinte == 0 && saturation == 0 && luminance == 0;

  @override
  bool operator ==(Object other) =>
      other is ReglageTsl &&
      other.teinte == teinte &&
      other.saturation == saturation &&
      other.luminance == luminance;

  @override
  int get hashCode => Object.hash(teinte, saturation, luminance);
}

/// Courbe des tonalités neutre : la diagonale.
const List<Point<double>> courbeIdentite = [Point(0, 0), Point(1, 1)];

/// Tous les curseurs du développement. Immuable ; ne contient que des
/// valeurs simples (transmissible à un isolate).
class ReglagesDeveloppement {
  const ReglagesDeveloppement({
    this.angleDeg = 0,
    this.cadre,
    this.distorsion = 0,
    this.vignetage = 0,
    this.temperatureK = 5500,
    this.teinte = 0,
    this.expositionTiers = 0,
    this.hautesLumieres = 0,
    this.ombres = 0,
    this.noir = 0,
    this.blanc = 1,
    this.contraste = 0,
    this.courbe = courbeIdentite,
    this.saturation = 1,
    this.vibrance = 0,
    this.tsl = const {},
    this.nettete = 0,
    this.bruit = 0,
  });

  /// Réglages neutres : l'image sort inchangée (si la scène est à 5 500 K).
  static const neutres = ReglagesDeveloppement();

  /// Redressement, en degrés ; positif = l'image tourne dans le sens horaire
  /// à l'écran (axe y vers le bas). L'image est agrandie juste assez pour ne
  /// montrer aucun bord vide, comme le recadrage automatique d'un logiciel.
  final double angleDeg;

  /// Cadre conservé, en coordonnées normalisées 0–1 de l'image redressée ;
  /// `null` = image entière.
  final Rectangle<double>? cadre;

  /// Distorsion radiale k : r_source = r·(1 + k·r²). k > 0 resserre les bords
  /// (corrige une distorsion en coussinet), k < 0 l'inverse. 0 = neutre.
  /// Pour k > 0, l'image est agrandie de 1 + k : aucun bord vide.
  final double distorsion;

  /// Vignetage v : gain = 1 + v·r². v > 0 éclaircit les coins. 0 = neutre.
  final double vignetage;

  /// Température réglée, en kelvins (1 900 à 10 000). Neutre quand elle est
  /// égale à la lumière de la scène ; plus basse → l'image bleuit.
  final double temperatureK;

  /// Teinte vert ↔ magenta, de −1 à +1 (convention de `balance_blancs.dart`).
  final double teinte;

  /// Correction d'exposition en tiers d'IL, de −6 à +6 (±2 IL) ; + = plus clair.
  final int expositionTiers;

  /// Hautes lumières et ombres, de −1 à +1 ; + = plus clair. 0 = neutre.
  final double hautesLumieres, ombres;

  /// Points noir et blanc (valeurs codées sRGB, 0–1) ; neutres : 0 et 1.
  final double noir, blanc;

  /// Contraste, de −1 à +1 ; + = courbe en S plus marquée. 0 = neutre.
  final double contraste;

  /// Points de la courbe des tonalités (x strictement croissants, 0–1).
  final List<Point<double>> courbe;

  /// Saturation, de 0 (gris) à 2 ; neutre : 1.
  final double saturation;

  /// Vibrance, de −1 à +1 : agit surtout sur les couleurs peu saturées.
  final double vibrance;

  /// Réglages par bande de teinte ; une bande absente est neutre.
  final Map<BandeTeinte, ReglageTsl> tsl;

  /// Netteté et réduction du bruit, de 0 (neutre) à 1.
  final double nettete, bruit;

  /// Vrai si [etape] ne change rien avec ces réglages ([sceneK] = lumière de
  /// la scène, en kelvins).
  bool estNeutre(EtapeDeveloppement etape, {double sceneK = 5500}) {
    final c = cadre;
    return switch (etape) {
      EtapeDeveloppement.recadrage =>
        angleDeg == 0 &&
            (c == null ||
                (c.left == 0 && c.top == 0 && c.width == 1 && c.height == 1)),
      EtapeDeveloppement.correctionsObjectif =>
        distorsion == 0 && vignetage == 0,
      EtapeDeveloppement.balanceBlancs => temperatureK == sceneK && teinte == 0,
      EtapeDeveloppement.exposition => expositionTiers == 0,
      EtapeDeveloppement.hautesLumieresOmbres =>
        hautesLumieres == 0 && ombres == 0,
      EtapeDeveloppement.tonalites =>
        noir == 0 &&
            blanc == 1 &&
            contraste == 0 &&
            courbe.length == 2 &&
            courbe[0] == courbeIdentite[0] &&
            courbe[1] == courbeIdentite[1],
      EtapeDeveloppement.couleurs =>
        saturation == 1 &&
            vibrance == 0 &&
            tsl.values.every((t) => t.estNeutre),
      EtapeDeveloppement.netteteEtBruit => nettete == 0 && bruit == 0,
    };
  }

  /// Copie modifiée. [sansCadre] remet le cadre à `null` (image entière).
  ReglagesDeveloppement copieAvec({
    double? angleDeg,
    Rectangle<double>? cadre,
    bool sansCadre = false,
    double? distorsion,
    double? vignetage,
    double? temperatureK,
    double? teinte,
    int? expositionTiers,
    double? hautesLumieres,
    double? ombres,
    double? noir,
    double? blanc,
    double? contraste,
    List<Point<double>>? courbe,
    double? saturation,
    double? vibrance,
    Map<BandeTeinte, ReglageTsl>? tsl,
    double? nettete,
    double? bruit,
  }) => ReglagesDeveloppement(
    angleDeg: angleDeg ?? this.angleDeg,
    cadre: sansCadre ? null : (cadre ?? this.cadre),
    distorsion: distorsion ?? this.distorsion,
    vignetage: vignetage ?? this.vignetage,
    temperatureK: temperatureK ?? this.temperatureK,
    teinte: teinte ?? this.teinte,
    expositionTiers: expositionTiers ?? this.expositionTiers,
    hautesLumieres: hautesLumieres ?? this.hautesLumieres,
    ombres: ombres ?? this.ombres,
    noir: noir ?? this.noir,
    blanc: blanc ?? this.blanc,
    contraste: contraste ?? this.contraste,
    courbe: courbe ?? this.courbe,
    saturation: saturation ?? this.saturation,
    vibrance: vibrance ?? this.vibrance,
    tsl: tsl ?? this.tsl,
    nettete: nettete ?? this.nettete,
    bruit: bruit ?? this.bruit,
  );

  @override
  bool operator ==(Object other) {
    if (other is! ReglagesDeveloppement) return false;
    if (other.courbe.length != courbe.length ||
        other.tsl.length != tsl.length) {
      return false;
    }
    for (var i = 0; i < courbe.length; i++) {
      if (other.courbe[i] != courbe[i]) return false;
    }
    for (final e in tsl.entries) {
      if (other.tsl[e.key] != e.value) return false;
    }
    return other.angleDeg == angleDeg &&
        other.cadre == cadre &&
        other.distorsion == distorsion &&
        other.vignetage == vignetage &&
        other.temperatureK == temperatureK &&
        other.teinte == teinte &&
        other.expositionTiers == expositionTiers &&
        other.hautesLumieres == hautesLumieres &&
        other.ombres == ombres &&
        other.noir == noir &&
        other.blanc == blanc &&
        other.contraste == contraste &&
        other.saturation == saturation &&
        other.vibrance == vibrance &&
        other.nettete == nettete &&
        other.bruit == bruit;
  }

  @override
  int get hashCode => Object.hash(
    angleDeg,
    cadre,
    distorsion,
    vignetage,
    temperatureK,
    teinte,
    expositionTiers,
    hautesLumieres,
    ombres,
    noir,
    blanc,
    contraste,
    Object.hashAll(courbe),
    saturation,
    vibrance,
    Object.hashAllUnordered(
      tsl.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    nettete,
    bruit,
  );
}

/// Histogramme à 256 classes par canal (luminance, rouge, vert, bleu).
class Histogramme {
  const Histogramme(this.luminance, this.rouge, this.vert, this.bleu);

  final List<int> luminance, rouge, vert, bleu;
}

// ---------------------------------------------------------------------------
// Fonctions scalaires
// ---------------------------------------------------------------------------

// Luminance Rec. 709 : Y = 0,2126 R + 0,7152 V + 0,0722 B.
const double _yr = 0.2126, _yv = 0.7152, _yb = 0.0722;

double _luminance(double r, double v, double b) => _yr * r + _yv * v + _yb * b;

double _borner(double v, double mini, double maxi) =>
    v < mini ? mini : (v > maxi ? maxi : v);

/// Gain linéaire d'une correction d'exposition de [tiers] tiers d'IL :
/// 2^(tiers / 3). `ArgumentError` hors de −6..+6 (±2 IL).
double gainExposition(int tiers) {
  if (tiers < -6 || tiers > 6) {
    throw ArgumentError.value(tiers, 'tiers', 'attendu entre −6 et +6');
  }
  return pow(2, tiers / 3).toDouble();
}

/// Points noir et blanc : (v − noir) / (blanc − noir), borné à 0–1.
/// Valeurs codées sRGB. `ArgumentError` si blanc ≤ noir.
double niveaux(double v, double noir, double blanc) {
  if (blanc <= noir) {
    throw ArgumentError('Le point blanc doit être supérieur au point noir.');
  }
  return _borner((v - noir) / (blanc - noir), 0, 1);
}

/// Courbe en S sur une valeur codée [v] (0–1) : f(0) = 0, f(0,5) = 0,5,
/// f(1) = 1. [contraste] de −1 à +1 ; 0 = identité ; pente au milieu = 2^contraste.
double courbeContraste(double v, double contraste) {
  final x = _borner(v, 0, 1);
  if (contraste == 0) return x;
  final g = pow(2, contraste);
  return x < 0.5 ? 0.5 * pow(2 * x, g) : 1 - 0.5 * pow(2 * (1 - x), g);
}

/// Courbe des tonalités passant par [points] : spline cubique monotone
/// (Fritsch-Carlson). Hors des x extrêmes, la courbe est prolongée à plat ;
/// la sortie est bornée à 0–1. `ArgumentError` s'il y a moins de 2 points ou
/// si les x ne sont pas strictement croissants.
double Function(double) courbeTonalites(List<Point<double>> points) {
  final n = points.length;
  if (n < 2) throw ArgumentError('Il faut au moins 2 points.');
  for (var i = 0; i < n - 1; i++) {
    if (points[i + 1].x <= points[i].x) {
      throw ArgumentError('Les x doivent être strictement croissants.');
    }
  }
  final xs = [for (final p in points) p.x];
  final ys = [for (final p in points) p.y];
  // Pentes des segments, puis tangentes aux points.
  final d = [
    for (var i = 0; i < n - 1; i++) (ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]),
  ];
  final m = List<double>.filled(n, 0);
  m[0] = d[0];
  m[n - 1] = d[n - 2];
  for (var i = 1; i < n - 1; i++) {
    m[i] = d[i - 1] * d[i] <= 0 ? 0 : (d[i - 1] + d[i]) / 2;
  }
  for (var i = 0; i < n - 1; i++) {
    if (d[i] == 0) {
      m[i] = 0;
      m[i + 1] = 0;
      continue;
    }
    final a = m[i] / d[i], b = m[i + 1] / d[i];
    final s = a * a + b * b;
    if (s > 9) {
      final tau = 3 / sqrt(s);
      m[i] = tau * a * d[i];
      m[i + 1] = tau * b * d[i];
    }
  }
  return (double x) {
    if (x <= xs.first) return _borner(ys.first, 0, 1);
    if (x >= xs.last) return _borner(ys.last, 0, 1);
    var i = 0;
    while (x >= xs[i + 1]) {
      i++;
    }
    final h = xs[i + 1] - xs[i];
    final t = (x - xs[i]) / h, t2 = t * t, t3 = t2 * t;
    final y =
        (2 * t3 - 3 * t2 + 1) * ys[i] +
        (t3 - 2 * t2 + t) * h * m[i] +
        (-2 * t3 + 3 * t2) * ys[i + 1] +
        (t3 - t2) * h * m[i + 1];
    return _borner(y, 0, 1);
  };
}

// ---------------------------------------------------------------------------
// Chaîne de développement
// ---------------------------------------------------------------------------

/// Seul endroit où une [ImageLineaire] est construite.
ImageLineaire _image(int largeur, int hauteur, Float32List donnees) =>
    ImageLineaire(largeur: largeur, hauteur: hauteur, donnees: donnees);

/// Multiplicateurs (r, v, b) de balance des blancs.
bdb.Rvb _multiplicateurs(double sceneK, ReglagesDeveloppement r) {
  if (r.estNeutre(EtapeDeveloppement.balanceBlancs, sceneK: sceneK)) {
    return (r: 1, g: 1, b: 1);
  }
  return bdb.coefficients(sceneK, r.temperatureK, r.teinte);
}

/// Développe [image] (linéaire) avec les réglages [r] et renvoie une image
/// linéaire. Ordre fixe : celui de [EtapeDeveloppement].
///
/// - [sceneK] : lumière de la scène, en kelvins.
/// - Une étape neutre est sautée ([surEtape] n'est pas appelé) ; si toutes le
///   sont, [image] est renvoyée telle quelle (même instance).
/// - Pas d'écrêtage avant l'étape des tonalités : les valeurs > 1 sont la
///   marge du RAW. L'étape des tonalités travaille sur les valeurs codées
///   sRGB bornées à 0–1.
/// - `ArgumentError` : cadre invalide, exposition hors ±6 tiers, blanc ≤ noir,
///   courbe invalide.
ImageLineaire developper(
  ImageLineaire image,
  ReglagesDeveloppement r, {
  double sceneK = 5500,
  void Function(EtapeDeveloppement)? surEtape,
}) {
  var l = image.largeur, h = image.hauteur;
  Float32List d = image.donnees;
  var modifie = false;

  bool actif(EtapeDeveloppement e) {
    if (r.estNeutre(e, sceneK: sceneK)) return false;
    surEtape?.call(e);
    modifie = true;
    return true;
  }

  // 1. Redressement puis recadrage.
  if (actif(EtapeDeveloppement.recadrage)) {
    final c = r.cadre;
    const e = 1e-9;
    if (c != null &&
        (c.width <= 0 ||
            c.height <= 0 ||
            c.left < -e ||
            c.top < -e ||
            c.left + c.width > 1 + e ||
            c.top + c.height > 1 + e)) {
      throw ArgumentError.value(c, 'cadre', 'cadre vide ou hors de 0–1');
    }
    if (r.angleDeg != 0) {
      final a = r.angleDeg * pi / 180;
      // Agrandie juste assez pour qu'aucun coin ne sorte de la photo.
      final e = _echelleRedressement(l, h, a);
      final ca = e * cos(a), sa = e * sin(a);
      d = _reechantillonner(
        d,
        l,
        h,
        (dx, dy) => (ca * dx + sa * dy, -sa * dx + ca * dy),
      );
    }
    if (c != null) {
      final nl = max(1, (c.width * l).round());
      final nh = max(1, (c.height * h).round());
      final x0 = min((c.left * l).round(), l - nl);
      final y0 = min((c.top * h).round(), h - nh);
      final s = Float32List(nl * nh * 3);
      for (var y = 0; y < nh; y++) {
        final debut = ((y0 + y) * l + x0) * 3;
        s.setRange(y * nl * 3, (y + 1) * nl * 3, d, debut);
      }
      d = s;
      l = nl;
      h = nh;
    }
  }

  // 2. Corrections d'objectif : distorsion puis vignetage.
  // r = distance au centre ÷ demi-diagonale (centres de pixels) ; le centre
  // optique est celui de l'image recadrée (accepté en version 1).
  if (actif(EtapeDeveloppement.correctionsObjectif)) {
    final cx = (l - 1) / 2, cy = (h - 1) / 2;
    final demi2 = cx * cx + cy * cy;
    double r2(double dx, double dy) =>
        demi2 == 0 ? 0.0 : (dx * dx + dy * dy) / demi2;
    if (r.distorsion != 0) {
      // k > 0 : les coins liraient hors de la photo ; on agrandit de 1 + k.
      final k = r.distorsion, e = k > 0 ? 1 / (1 + k) : 1.0;
      d = _reechantillonner(d, l, h, (dx, dy) {
        final f = e * (1 + k * e * e * r2(dx, dy));
        return (dx * f, dy * f);
      });
    }
    if (r.vignetage != 0) {
      final s = Float32List(d.length);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < l; x++) {
          final gain = 1 + r.vignetage * r2(x - cx, y - cy);
          final i = (y * l + x) * 3;
          s[i] = d[i] * gain;
          s[i + 1] = d[i + 1] * gain;
          s[i + 2] = d[i + 2] * gain;
        }
      }
      d = s;
    }
  }

  // 3. Balance des blancs.
  if (actif(EtapeDeveloppement.balanceBlancs)) {
    final (r: mr, g: mv, b: mb) = _multiplicateurs(sceneK, r);
    d = _parPixel(d, (a, b, c) => (a * mr, b * mv, c * mb));
  }

  // 4. Exposition.
  if (actif(EtapeDeveloppement.exposition)) {
    final g = gainExposition(r.expositionTiers);
    d = _parPixel(d, (a, b, c) => (a * g, b * g, c * g));
  }

  // 5. Hautes lumières et ombres : gain = 2^(2·ombres·(1−t)² + hautesLumieres·t²),
  // avec t = luminance codée sRGB, bornée à 0–1.
  if (actif(EtapeDeveloppement.hautesLumieresOmbres)) {
    d = _parPixel(d, (a, b, c) {
      final t = lineaireVersSrgb(_luminance(a, b, c));
      final g = pow(
        2,
        2 * r.ombres * (1 - t) * (1 - t) + r.hautesLumieres * t * t,
      );
      return (a * g, b * g, c * g);
    });
  }

  // 6. Noirs, blancs, contraste, courbe : sur valeurs codées, par canal.
  if (actif(EtapeDeveloppement.tonalites)) {
    niveaux(0, r.noir, r.blanc); // valide les points noir et blanc
    final courbe = courbeTonalites(r.courbe);
    double f(double v) => srgbVersLineaire(
      courbe(
        courbeContraste(
          niveaux(lineaireVersSrgb(v), r.noir, r.blanc),
          r.contraste,
        ),
      ),
    );
    d = _parPixel(d, (a, b, c) => (f(a), f(b), f(c)));
  }

  // 7. Couleurs : saturation, vibrance, TSL.
  if (actif(EtapeDeveloppement.couleurs)) {
    d = _parPixel(d, (a, b, c) => _couleurs(a, b, c, r));
  }

  // 8. Réduction du bruit d'abord, puis netteté (pour ne pas accentuer le bruit).
  if (actif(EtapeDeveloppement.netteteEtBruit)) {
    if (r.bruit > 0) d = _reduireBruit(d, l, h, r.bruit);
    if (r.nettete > 0) d = _accentuer(d, l, h, r.nettete);
  }

  return modifie ? _image(l, h, d) : image;
}

/// Applique [f] à chaque pixel (r, v, b) et renvoie de nouvelles données.
Float32List _parPixel(
  Float32List src,
  (double, double, double) Function(double r, double v, double b) f,
) {
  final s = Float32List(src.length);
  for (var i = 0; i < src.length; i += 3) {
    final (r, v, b) = f(src[i], src[i + 1], src[i + 2]);
    s[i] = r;
    s[i + 1] = v;
    s[i + 2] = b;
  }
  return s;
}

/// Plus grand agrandissement inverse (≤ 1) d'une image [largeur] × [hauteur]
/// tournée de [a] radians sans bord vide : le cadre de même format qui tient
/// dans la photo tournée.
double _echelleRedressement(int largeur, int hauteur, double a) {
  final w = largeur - 1.0, h = hauteur - 1.0;
  if (w == 0 || h == 0) return 1;
  final c = cos(a).abs(), s = sin(a).abs();
  return min(w / (w * c + h * s), h / (w * s + h * c));
}

/// Rééchantillonnage bilinéaire : pour chaque pixel de sortie, [source] donne
/// la position à lire, en pixels par rapport au centre de l'image. Les
/// positions hors image sont ramenées au bord.
Float32List _reechantillonner(
  Float32List src,
  int l,
  int h,
  (double, double) Function(double dx, double dy) source,
) {
  final cx = (l - 1) / 2, cy = (h - 1) / 2;
  final s = Float32List(src.length);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < l; x++) {
      final (sx, sy) = source(x - cx, y - cy);
      final fx = _borner(sx + cx, 0, l - 1.0),
          fy = _borner(sy + cy, 0, h - 1.0);
      final x0 = fx.floor(), y0 = fy.floor();
      final x1 = min(x0 + 1, l - 1), y1 = min(y0 + 1, h - 1);
      final ax = fx - x0, ay = fy - y0;
      for (var c = 0; c < 3; c++) {
        final haut =
            src[(y0 * l + x0) * 3 + c] * (1 - ax) +
            src[(y0 * l + x1) * 3 + c] * ax;
        final bas =
            src[(y1 * l + x0) * 3 + c] * (1 - ax) +
            src[(y1 * l + x1) * 3 + c] * ax;
        s[(y * l + x) * 3 + c] = haut * (1 - ay) + bas * ay;
      }
    }
  }
  return s;
}

/// Saturation (c′ = Y + s·(c − Y)), vibrance et réglages TSL d'un pixel.
(double, double, double) _couleurs(
  double r,
  double v,
  double b,
  ReglagesDeveloppement reg,
) {
  final maxi = max(r, max(v, b)), mini = min(r, min(v, b));
  final chroma = maxi - mini;
  // Saturation du pixel : 0 = gris, 1 = couleur pure.
  final sat = maxi > 0 ? _borner(chroma / maxi, 0, 1) : 0.0;
  var facteur = reg.saturation * (1 + reg.vibrance * (1 - sat));
  var decalageDeg = 0.0, gainIL = 0.0;

  if (chroma > 0 && reg.tsl.isNotEmpty) {
    final double sixieme;
    if (maxi == r) {
      sixieme = ((v - b) / chroma) % 6;
    } else if (maxi == v) {
      sixieme = (b - r) / chroma + 2;
    } else {
      sixieme = (r - v) / chroma + 4;
    }
    final teinteDeg = 60 * sixieme;
    var satTsl = 0.0;
    for (final e in reg.tsl.entries) {
      var ecart = (teinteDeg - e.key.centreDeg).abs();
      if (ecart > 180) ecart = 360 - ecart;
      final poids = max(0.0, 1 - ecart / 60); // triangle : somme des poids = 1
      satTsl += poids * e.value.saturation;
      // Teinte et luminance pondérées par la saturation : les gris ne bougent pas.
      decalageDeg += poids * sat * e.value.teinte * 30;
      gainIL += poids * sat * e.value.luminance;
    }
    facteur *= 1 + satTsl;
    if (decalageDeg != 0) {
      (r, v, b) = _depuisTsv(teinteDeg + decalageDeg, chroma / maxi, maxi);
    }
  }

  if (facteur != 1) {
    final f = max(0.0, facteur);
    final y = _luminance(r, v, b);
    r = y + f * (r - y);
    v = y + f * (v - y);
    b = y + f * (b - y);
  }
  if (gainIL != 0) {
    final g = pow(2, gainIL);
    r *= g;
    v *= g;
    b *= g;
  }
  return (r, v, b);
}

/// Teinte (degrés), saturation et valeur → (r, v, b).
(double, double, double) _depuisTsv(double teinteDeg, double s, double val) {
  final hh = (teinteDeg % 360) / 60;
  final c = val * s;
  final x = c * (1 - ((hh % 2) - 1).abs());
  final m = val - c;
  final (r, v, b) = switch (hh.floor()) {
    0 => (c, x, 0.0),
    1 => (x, c, 0.0),
    2 => (0.0, c, x),
    3 => (0.0, x, c),
    4 => (x, 0.0, c),
    _ => (c, 0.0, x),
  };
  return (r + m, v + m, b + m);
}

/// Réduction du bruit : filtre bilatéral simple (fenêtre 5×5, poids selon
/// l'écart de luminance, sigma 0,1), dosé par [force] (0–1).
Float32List _reduireBruit(Float32List src, int l, int h, double force) {
  const rayon = 2;
  const sigma = 0.1;
  final lum = Float64List(l * h);
  for (var p = 0; p < l * h; p++) {
    lum[p] = _luminance(src[p * 3], src[p * 3 + 1], src[p * 3 + 2]);
  }
  final s = Float32List(src.length);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < l; x++) {
      final p = y * l + x;
      var sr = 0.0, sv = 0.0, sb = 0.0, sp = 0.0;
      for (var dy = -rayon; dy <= rayon; dy++) {
        final yy = min(max(y + dy, 0), h - 1);
        for (var dx = -rayon; dx <= rayon; dx++) {
          final xx = min(max(x + dx, 0), l - 1);
          final q = yy * l + xx;
          final e = lum[q] - lum[p];
          final poids = exp(-(e * e) / (2 * sigma * sigma));
          sr += poids * src[q * 3];
          sv += poids * src[q * 3 + 1];
          sb += poids * src[q * 3 + 2];
          sp += poids;
        }
      }
      // sp ≥ 1 : le pixel central a toujours un poids de 1.
      s[p * 3] = src[p * 3] + force * (sr / sp - src[p * 3]);
      s[p * 3 + 1] = src[p * 3 + 1] + force * (sv / sp - src[p * 3 + 1]);
      s[p * 3 + 2] = src[p * 3 + 2] + force * (sb / sp - src[p * 3 + 2]);
    }
  }
  return s;
}

/// Netteté par masque flou : c + q·(c − flou(c)), flou = moyenne 3×3.
Float32List _accentuer(Float32List src, int l, int h, double q) {
  final s = Float32List(src.length);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < l; x++) {
      for (var c = 0; c < 3; c++) {
        var somme = 0.0;
        for (var dy = -1; dy <= 1; dy++) {
          final yy = min(max(y + dy, 0), h - 1);
          for (var dx = -1; dx <= 1; dx++) {
            final xx = min(max(x + dx, 0), l - 1);
            somme += src[(yy * l + xx) * 3 + c];
          }
        }
        final i = (y * l + x) * 3 + c;
        s[i] = src[i] + q * (src[i] - somme / 9);
      }
    }
  }
  return s;
}

// ---------------------------------------------------------------------------
// Aperçu direct et histogramme
// ---------------------------------------------------------------------------

/// Matrice de couleur 4×5 (20 valeurs, ligne par ligne : R, V, B, A) des
/// réglages linéaires : balance des blancs × gain d'exposition × saturation.
/// Sert à l'aperçu immédiat pendant un glissement (approximation : la matrice
/// est appliquée à des valeurs déjà codées sRGB).
List<double> matriceApercuDirect(
  ReglagesDeveloppement r, {
  double sceneK = 5500,
}) {
  final (r: mr, g: mv, b: mb) = _multiplicateurs(sceneK, r);
  final g = gainExposition(r.expositionTiers);
  final m = [mr * g, mv * g, mb * g];
  const y = [_yr, _yv, _yb];
  final s = r.saturation;
  return [
    for (var i = 0; i < 3; i++) ...[
      for (var j = 0; j < 3; j++) (y[j] * (1 - s) + (i == j ? s : 0)) * m[j],
      0.0,
      0.0,
    ],
    0.0,
    0.0,
    0.0,
    1.0,
    0.0,
  ];
}

/// Histogramme de [image] : classe = round(valeur codée sRGB bornée × 255),
/// pour la luminance (Rec. 709, calculée en linéaire) et chaque canal.
Histogramme histogramme(ImageLineaire image) {
  final lum = List<int>.filled(256, 0);
  final rouge = List<int>.filled(256, 0);
  final vert = List<int>.filled(256, 0);
  final bleu = List<int>.filled(256, 0);
  int classe(double v) => (lineaireVersSrgb(v) * 255).round();
  final d = image.donnees;
  for (var i = 0; i < d.length; i += 3) {
    rouge[classe(d[i])]++;
    vert[classe(d[i + 1])]++;
    bleu[classe(d[i + 2])]++;
    lum[classe(_luminance(d[i], d[i + 1], d[i + 2]))]++;
  }
  return Histogramme(lum, rouge, vert, bleu);
}

/// Correction des verticales fuyantes (perspective) : homographie qui garde
/// la ligne du bas de l'image et rend verticales les droites qui fuient vers
/// le point ([xFuite], −[distance]), au-dessus de l'image. Le haut de
/// l'image s'élargit (rapport (hauteur + distance) / distance) et se tasse.
/// Coordonnées en px, origine en haut à gauche, y vers le bas.
class RedressementVerticales {
  const RedressementVerticales({
    required this.xFuite,
    required this.distance,
    required this.hauteur,
  });

  /// Abscisse du point de fuite des verticales.
  final double xFuite;

  /// Distance du point de fuite au-dessus du bord haut de l'image (> 0).
  final double distance;

  /// Hauteur de l'image.
  final double hauteur;

  /// Matrice 3 × 3, ligne par ligne : (x, y, 1) → (x′·w, y′·w, w).
  List<double> get matrice {
    final k = hauteur + distance;
    return [
      1,
      xFuite / k,
      -xFuite * hauteur / k,
      0,
      1,
      0,
      0,
      1 / k,
      distance / k,
    ];
  }

  /// Position corrigée du point [p].
  Point<double> appliquer(Point<double> p) {
    final m = matrice;
    final w = m[6] * p.x + m[7] * p.y + m[8];
    return Point(
      (m[0] * p.x + m[1] * p.y + m[2]) / w,
      (m[3] * p.x + m[4] * p.y + m[5]) / w,
    );
  }

  /// La même correction pour l'image affichée à l'échelle [e].
  RedressementVerticales echelle(double e) => RedressementVerticales(
    xFuite: xFuite * e,
    distance: distance * e,
    hauteur: hauteur * e,
  );
}
