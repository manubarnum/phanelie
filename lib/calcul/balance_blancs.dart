// Outil 4 — Balance des blancs : calcul en Dart pur (aucun import Flutter).
//
// Conventions :
// - températures en kelvins (K), de [kelvinMin] à [kelvinMax] ;
// - curseurs, interpolations et écarts en mireds (10⁶ / K), affichage en K ;
// - couleurs et coefficients en valeurs LINÉAIRES relatives (pas de gamma) ;
// - teinte de −1 (vert) à +1 (magenta) ;
// - réglage plus bas que la scène (en K) → l'image bleuit (b > r) ;
//   réglage plus haut → l'image vire à l'orange (r > b).

import 'dart:math' as math;

import 'raw.dart' show srgbVersLineaire;

/// Triplet rouge, vert, bleu en valeurs linéaires relatives.
typedef Rvb = ({double r, double g, double b});

/// Température la plus basse acceptée, en kelvins.
const double kelvinMin = 1900;

/// Température la plus haute acceptée, en kelvins.
const double kelvinMax = 10000;

/// Valeur minimale d'un canal de [couleurDeLumiere] (le bleu brut est
/// légèrement négatif à 1 900 K, ce qui donnerait une division par zéro).
const double plancherCanal = 0.01;

/// Force de la teinte : facteur vert = 2^(−teinte × [exposantTeinte]).
/// Valeur de départ 0,5 (vert × 0,71 à × 1,41), à ajuster par essai à l'écran ;
/// si elle change, mettre à jour les deux tests de teinte.
const double exposantTeinte = 0.5;

/// Préréglages de lumière (scène) et de balance des blancs (appareil).
///
/// Attention : [soleil] et [flash] ont la même température ; ne jamais
/// identifier un préréglage par ses kelvins.
enum PrereglageLumiere {
  bougie(1900, 'bougie'),
  ampoule(3200, 'ampoule'),
  neon(4000, 'néon'),
  soleil(5500, 'soleil'),
  flash(5500, 'flash'),
  nuageux(6500, 'nuageux'),
  ombre(7500, 'ombre');

  const PrereglageLumiere(this.kelvin, this.nom);

  /// Température de couleur, en kelvins.
  final double kelvin;

  /// Libellé en minuscules, (majuscule à l'affichage).
  final String nom;
}

/// Modes de l'écran de l'outil.
enum ModeBalanceBlancs { decouverte, defi, pipette }

/// Convertit des kelvins en mireds (10⁶ / K).
///
/// Lève [ArgumentError] si [k] n'est pas un nombre fini strictement positif.
double kelvinVersMired(double k) {
  if (!k.isFinite || k <= 0) {
    throw ArgumentError.value(k, 'k', 'température finie et > 0 attendue');
  }
  return 1e6 / k;
}

/// Convertit des mireds en kelvins (10⁶ / mired).
///
/// Lève [ArgumentError] si [m] n'est pas un nombre fini strictement positif.
double miredVersKelvin(double m) {
  if (!m.isFinite || m <= 0) {
    throw ArgumentError.value(m, 'm', 'valeur finie et > 0 attendue');
  }
  return 1e6 / m;
}

/// Luminance relative d'une couleur linéaire (coefficients Rec. 709).
double luminance(Rvb c) => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;

/// Couleur d'un corps noir à [kelvin], en sRGB **linéaire**, luminance ≈ 1.
///
/// Approximation de Kim et al. (chromaticité x, y), puis XYZ (Y = 1) → sRGB.
/// Chaque canal est ramené à [plancherCanal] au minimum ; la luminance n'est
/// pas renormalisée ensuite (écart < 0,001 au-dessus de 1 900 K).
/// Lève [ArgumentError] hors de [kelvinMin] – [kelvinMax] (NaN compris).
Rvb couleurDeLumiere(double kelvin) {
  if (!(kelvin >= kelvinMin && kelvin <= kelvinMax)) {
    throw ArgumentError.value(
      kelvin,
      'kelvin',
      'attendu entre $kelvinMin et $kelvinMax K',
    );
  }
  final t = kelvin;
  final t2 = t * t;
  final t3 = t2 * t;

  final double x;
  if (t < 4000) {
    x = -0.2661239e9 / t3 - 0.2343589e6 / t2 + 0.8776956e3 / t + 0.179910;
  } else {
    x = -3.0258469e9 / t3 + 2.1070379e6 / t2 + 0.2226347e3 / t + 0.240390;
  }
  final x2 = x * x;
  final x3 = x2 * x;

  final double y;
  if (t < 2222) {
    y = -1.1063814 * x3 - 1.34811020 * x2 + 2.18555832 * x - 0.20219683;
  } else if (t < 4000) {
    y = -0.9549476 * x3 - 1.37418593 * x2 + 2.09137015 * x - 0.16748867;
  } else {
    y = 3.0817580 * x3 - 5.87338670 * x2 + 3.75112997 * x - 0.37001483;
  }

  // xyY → XYZ avec Y = 1.
  final gx = x / y;
  final gz = (1 - x - y) / y;

  // XYZ → sRGB linéaire (D65).
  final r = 3.2406 * gx - 1.5372 - 0.4986 * gz;
  final g = -0.9689 * gx + 1.8758 + 0.0415 * gz;
  final b = 0.0557 * gx - 0.2040 + 1.0570 * gz;

  return (
    r: math.max(r, plancherCanal),
    g: math.max(g, plancherCanal),
    b: math.max(b, plancherCanal),
  );
}

/// Multiplicateurs à appliquer à l'image quand la scène est éclairée à
/// [sceneK] et que l'appareil est réglé sur [reglageK].
///
/// = couleur(scène) / couleur(réglage), canal par canal ; le vert est ensuite
/// multiplié par 2^(−teinte × [exposantTeinte]) ; le tout est enfin normalisé
/// à luminance 1 (Rec. 709).
/// [teinte] : de −1 (vert) à +1 (magenta) ; 0 = neutre.
/// Lève [ArgumentError] si une température ou la teinte sort de ses bornes.
Rvb coefficients(double sceneK, double reglageK, double teinte) {
  if (!(teinte >= -1 && teinte <= 1)) {
    throw ArgumentError.value(teinte, 'teinte', 'attendue entre −1 et +1');
  }
  final scene = couleurDeLumiere(sceneK);
  final reglage = couleurDeLumiere(reglageK);
  final r = scene.r / reglage.r;
  final g =
      scene.g / reglage.g * math.pow(2, -teinte * exposantTeinte).toDouble();
  final b = scene.b / reglage.b;
  final lum = luminance((r: r, g: g, b: b));
  return (r: r / lum, g: g / lum, b: b / lum);
}

/// Matrice de couleur 4 × 5 (20 valeurs, en ligne) pour `ColorFilter.matrix`.
///
/// Diagonale = multiplicateurs ; 5ᵉ colonne (décalage 0–255) à 0 ; alpha
/// inchangé.
List<double> matriceCouleur(Rvb c) => <double>[
  c.r, 0, 0, 0, 0, //
  0, c.g, 0, 0, 0, //
  0, 0, c.b, 0, 0, //
  0, 0, 0, 1, 0, //
];

/// Moyenne (de 0 à 1 par canal) des pixels d'un carré de [cote] pixels centré
/// sur ([x], [y]), limitée aux pixels existants (bords de l'image).
///
/// [rgba] : octets R, V, B, A ligne par ligne (4 × [largeur] × [hauteur]).
/// Lève [ArgumentError] si le point est hors de l'image, si [cote] n'est pas
/// un impair positif ou si la taille de [rgba] ne correspond pas.
Rvb moyenneZone(
  List<int> rgba,
  int largeur,
  int hauteur,
  int x,
  int y, {
  int cote = 5,
}) {
  if (largeur <= 0 || hauteur <= 0 || rgba.length != largeur * hauteur * 4) {
    throw ArgumentError('dimensions incohérentes avec la taille de rgba');
  }
  if (x < 0 || x >= largeur || y < 0 || y >= hauteur) {
    throw ArgumentError('point ($x, $y) hors de l\'image');
  }
  if (cote <= 0 || cote.isEven) {
    throw ArgumentError.value(cote, 'cote', 'impair positif attendu');
  }
  final demi = cote ~/ 2;
  final x0 = math.max(0, x - demi);
  final x1 = math.min(largeur - 1, x + demi);
  final y0 = math.max(0, y - demi);
  final y1 = math.min(hauteur - 1, y + demi);
  var sr = 0, sg = 0, sb = 0, n = 0;
  for (var j = y0; j <= y1; j++) {
    for (var i = x0; i <= x1; i++) {
      final p = (j * largeur + i) * 4;
      sr += rgba[p];
      sg += rgba[p + 1];
      sb += rgba[p + 2];
      n++;
    }
  }
  final d = n * 255.0;
  return (r: sr / d, g: sg / d, b: sb / d);
}

/// Multiplicateurs qui rendent grise une zone de couleur ([r], [g], [b]) :
/// (Y/r, Y/g, Y/b), Y étant la luminance de la zone (conservée).
///
/// Lève [ArgumentError] si un canal est nul, négatif ou non fini.
Rvb coefficientsPipette(double r, double g, double b) {
  for (final v in [r, g, b]) {
    if (!v.isFinite || v <= 0) {
      throw ArgumentError('canaux finis et > 0 attendus : ($r, $g, $b)');
    }
  }
  final lum = luminance((r: r, g: g, b: b));
  return (r: lum / r, g: lum / g, b: lum / b);
}

/// Température (K) de la lumière que neutralisent les multiplicateurs
/// [coefficients], l'appareil étant réglé sur [reglageK].
///
/// La couleur estimée de la lumière est ∝ couleur(réglage) / coefficients ;
/// on cherche par dichotomie en mireds la température de même rapport r/b
/// (ce rapport décroît quand la température monte). Résultat borné à
/// [kelvinMin] – [kelvinMax], sans exception pour un rapport hors plage.
/// Lève [ArgumentError] si un coefficient rouge ou bleu est nul, négatif ou
/// non fini, ou si [reglageK] sort des bornes.
double temperatureEstimeeK(Rvb coefficients, {double reglageK = 5500}) {
  final cr = coefficients.r;
  final cb = coefficients.b;
  if (!cr.isFinite || !cb.isFinite || cr <= 0 || cb <= 0) {
    throw ArgumentError('coefficients rouge et bleu finis et > 0 attendus');
  }
  final ref = couleurDeLumiere(reglageK);
  final cible = (ref.r * cb) / (ref.b * cr);

  double rapport(double mired) {
    final k = miredVersKelvin(mired).clamp(kelvinMin, kelvinMax).toDouble();
    final c = couleurDeLumiere(k);
    return c.r / c.b;
  }

  var bas = kelvinVersMired(kelvinMax); // 100 mireds, rapport le plus faible
  var haut = kelvinVersMired(kelvinMin); // ≈ 526 mireds, rapport le plus fort
  if (cible <= rapport(bas)) return kelvinMax;
  if (cible >= rapport(haut)) return kelvinMin;
  for (var i = 0; i < 50; i++) {
    final milieu = (bas + haut) / 2;
    if (rapport(milieu) < cible) {
      bas = milieu;
    } else {
      haut = milieu;
    }
  }
  return miredVersKelvin((bas + haut) / 2)
      .clamp(kelvinMin, kelvinMax)
      .toDouble();
}

/// Écart d'une manche du Défi, en mireds : |mired(scène) − mired(réglage)|.
/// Toujours positif ou nul, symétrique.
double ecartDefiMired(double sceneK, double reglageK) =>
    (kelvinVersMired(sceneK) - kelvinVersMired(reglageK)).abs();

/// Score du Défi : moyenne des écarts des manches, en mireds (le plus bas est
/// le meilleur). Lève [ArgumentError] si [ecarts] est vide.
double scoreDefi(List<double> ecarts) {
  if (ecarts.isEmpty) {
    throw ArgumentError.value(ecarts, 'ecarts', 'au moins une manche');
  }
  return ecarts.reduce((a, b) => a + b) / ecarts.length;
}

/// Dominante de la photo.
enum Dominante { neutre, bleue, orange }

/// Écart, en mireds, en dessous duquel la dominante ne se voit pas.
const double seuilDominanteMired = 10;

/// Dominante d'une photo prise sous [sceneK] avec un réglage [reglageK] :
/// réglage plus bas que la scène (en K) → bleue ; plus haut → orange ;
/// neutre sous [seuilDominanteMired] d'écart.
Dominante dominante(double sceneK, double reglageK) {
  final e = kelvinVersMired(reglageK) - kelvinVersMired(sceneK);
  if (e.abs() < seuilDominanteMired) return Dominante.neutre;
  return e > 0 ? Dominante.bleue : Dominante.orange;
}

/// Nombre de manches d'une partie complète du Défi.
const int manchesDefi = 5;

/// Niveau d'une partie du Défi, d'après son score en mireds.
enum NiveauDefi { excellent, tresBien, bien, aTravailler }

/// Niveau du score [score] (mireds) : sous 5 excellent, sous 10 très bien,
/// sous 20 bien, sinon à travailler.
NiveauDefi niveauDefi(double score) {
  if (score < 5) return NiveauDefi.excellent;
  if (score < 10) return NiveauDefi.tresBien;
  if (score < 20) return NiveauDefi.bien;
  return NiveauDefi.aTravailler;
}

// ── Teinte des lumières ────────────────────────────────────────────────────

/// Teinte verte d'un néon, exprimée comme le réglage qui la compense
/// (de 0 à +1, vers le magenta).
const double teinteNeon = 0.5;

/// Teinte propre d'une lumière : seul le néon en a une.
double teinteDeLumiere(PrereglageLumiere p) =>
    p == PrereglageLumiere.neon ? teinteNeon : 0;

/// Teinte à donner à [coefficients] : celle du réglage moins celle de la
/// scène, bornée à [−1 ; +1].
double teinteAppliquee(double teinteScene, double teinteReglage) =>
    (teinteReglage - teinteScene).clamp(-1.0, 1.0).toDouble();

// ── Curseur de température ────────────────────────────────────────────────

/// Nombre de pas du curseur de température, régulier en mireds, de
/// [kelvinMin] (index 0, à gauche) à [kelvinMax].
const int pasTemperature = 80;

/// Kelvins de l'index [i] du curseur, arrondis à 50 K.
double kelvinDeIndex(int i) {
  final debut = kelvinVersMired(kelvinMin);
  final fin = kelvinVersMired(kelvinMax);
  final m = debut - i.clamp(0, pasTemperature) / pasTemperature * (debut - fin);
  return ((miredVersKelvin(m) / 50).round() * 50.0)
      .clamp(kelvinMin, kelvinMax)
      .toDouble();
}

/// Index du curseur le plus proche de [kelvin] (en mireds).
int indexDeKelvin(double kelvin) {
  final debut = kelvinVersMired(kelvinMin);
  final fin = kelvinVersMired(kelvinMax);
  final k = kelvin.clamp(kelvinMin, kelvinMax).toDouble();
  return ((debut - kelvinVersMired(k)) / (debut - fin) * pasTemperature)
      .round()
      .clamp(0, pasTemperature);
}

/// Température la plus basse du réglage de l'appareil : le réglage libre
/// des boîtiers s'arrête à 2 500 K, et aucun n'a de préréglage bougie
/// (décision 22 du 22/12/2026). La lumière de la scène descend, elle,
/// jusqu'à [kelvinMin].
const double reglageMinK = 2500;

/// Préréglages de balance des blancs proposés par l'appareil : tous, sauf
/// la bougie.
final List<PrereglageLumiere> prereglagesAppareil = [
  for (final p in PrereglageLumiere.values)
    if (p.kelvin >= reglageMinK) p,
];

/// Index du curseur de température à [reglageMinK] : premier cran du
/// réglage de l'appareil.
final int indexReglageMin = indexDeKelvin(reglageMinK);

/// Kelvins du cran voisin de [kelvin] dans le sens [sens] (+1 : plus
/// chaud en kelvins, −1 : moins), en sautant les crans que l'arrondi à
/// 50 K confond ; `null` en bout de course ou sous [minK].
double? kelvinVoisin(double kelvin, int sens, {double minK = kelvinMin}) {
  // On part du cran de [kelvin] lui-même : la comparaison stricte écarte
  // ce cran, et le voisin juste au-dessus d'une valeur entre deux crans
  // n'est plus sauté (5 500 → 5 550, et non 5 750).
  for (
    var i = indexDeKelvin(kelvin);
    i >= 0 && i <= pasTemperature;
    i += sens
  ) {
    final k = kelvinDeIndex(i);
    if (k < minK) return null;
    if (sens > 0 ? k > kelvin : k < kelvin) return k;
  }
  return null;
}

// ── Défi ───────────────────────────────────────────────────────────────────

/// Réglage de l'appareil au début de chaque manche.
const double departDefi = 5500;

/// Plage des lumières cachées : de l'ampoule chaude au ciel couvert.
const double defiMinK = 2500;
const double defiMaxK = 8000;

/// Écart minimal, en mireds, entre la lumière cachée et [departDefi] : sans
/// dominante visible au départ, la manche n'aurait pas d'intérêt.
const double ecartMinDefi = 25;

/// Lumière cachée d'une manche : un cran du curseur entre [defiMinK] et
/// [defiMaxK], à [ecartMinDefi] au moins du départ (le sans-faute est
/// toujours possible). Une lumière sur trois est plus froide que le départ
/// (décision 21 du 22/12/2026) : descendre toujours le curseur ne suffit
/// plus.
double lumiereCachee(math.Random hasard) {
  final froide = hasard.nextInt(3) == 0;
  final crans = <double>[
    for (var i = indexDeKelvin(defiMinK); i <= indexDeKelvin(defiMaxK); i++)
      if (kelvinDeIndex(i) case final k
          when k >= defiMinK &&
              k <= defiMaxK &&
              (k > departDefi) == froide &&
              ecartDefiMired(k, departDefi) >= ecartMinDefi)
        k,
  ];
  return crans[hasard.nextInt(crans.length)];
}

/// Meilleur score mémorisé : arrondi au mired.
int scoreMemorise(double score) => score.round();

// ── Pipette ────────────────────────────────────────────────────────────────

/// Une couleur sRGB codée en lumière linéaire, canal par canal.
Rvb versLineaire(Rvb c) => (
  r: srgbVersLineaire(c.r),
  g: srgbVersLineaire(c.g),
  b: srgbVersLineaire(c.b),
);

/// Valeur 8 bits à partir de laquelle un canal est brûlé.
const int seuilBrule = 250;

/// Luminance (linéaire) en dessous de laquelle une zone est trop sombre
/// pour mesurer sa couleur.
const double luminanceMinPipette = 0.01;

/// Écart (logarithmique) au corps noir au-delà duquel la zone est trop
/// colorée pour être un gris.
const double ecartMaxPipette = 0.15;

/// Vrai si un canal d'un pixel du carré de [cote] pixels centré sur
/// ([x], [y]) atteint [seuilBrule] : sa couleur n'est plus fiable.
bool zoneBrulee(
  List<int> rgba,
  int largeur,
  int hauteur,
  int x,
  int y, {
  int cote = 5,
}) {
  final demi = cote ~/ 2;
  for (
    var j = math.max(0, y - demi);
    j <= math.min(hauteur - 1, y + demi);
    j++
  ) {
    for (
      var i = math.max(0, x - demi);
      i <= math.min(largeur - 1, x + demi);
      i++
    ) {
      final p = (j * largeur + i) * 4;
      if (rgba[p] >= seuilBrule ||
          rgba[p + 1] >= seuilBrule ||
          rgba[p + 2] >= seuilBrule) {
        return true;
      }
    }
  }
  return false;
}

/// Écart (logarithmique, rapports rouge/vert et bleu/vert) entre la couleur
/// linéaire [gris] et celle d'un gris éclairé à [kelvin], l'appareil étant
/// réglé sur [reglageK].
double ecartAuCorpsNoir(Rvb gris, double kelvin, {double reglageK = 5500}) {
  final l = couleurDeLumiere(kelvin);
  final ref = couleurDeLumiere(reglageK);
  final c = (r: l.r / ref.r, g: l.g / ref.g, b: l.b / ref.b);
  final dr = math.log(c.r / c.g) - math.log(gris.r / gris.g);
  final db = math.log(c.b / c.g) - math.log(gris.b / gris.g);
  return math.sqrt(dr * dr + db * db);
}

/// Résultat d'une mesure à la pipette. [fauxNeutre] : la zone paraît grise
/// mais ne l'est pas (un ciel bleu sous une lumière chaude).
enum MesurePipette { neutralisee, tropColoree, brulee, tropSombre, fauxNeutre }

/// Écart (mireds) entre lumière estimée et lumière réelle au-delà duquel la
/// zone touchée n'était pas neutre : elle le paraissait seulement. Les zones
/// vraiment grises de la photo en sont à moins de 22 mireds, le ciel à plus
/// de 100.
const double ecartMaxLumiere = 40;

/// Mesure à la pipette au point ([x], [y]) d'une image RVBA 8 bits : la
/// zone touchée, rendue grise par [correction] (multiplicateurs linéaires),
/// et la température estimée de la lumière (arrondie à 50 K) si l'appareil
/// était réglé sur [reglageK]. Zone brûlée ou trop sombre : ni correction
/// ni température. Si la vraie lumière [lumiereK] est connue, une
/// estimation trop éloignée signale un faux gris.
({MesurePipette mesure, Rvb? correction, double? kelvin}) mesurerPipette(
  List<int> rgba,
  int largeur,
  int hauteur,
  int x,
  int y, {
  double reglageK = 5500,
  double? lumiereK,
}) {
  final zone = versLineaire(moyenneZone(rgba, largeur, hauteur, x, y));
  if (luminance(zone) < luminanceMinPipette ||
      math.min(zone.r, math.min(zone.g, zone.b)) <= 0) {
    return (mesure: MesurePipette.tropSombre, correction: null, kelvin: null);
  }
  if (zoneBrulee(rgba, largeur, hauteur, x, y)) {
    return (mesure: MesurePipette.brulee, correction: null, kelvin: null);
  }
  final correction = coefficientsPipette(zone.r, zone.g, zone.b);
  final k = temperatureEstimeeK(correction, reglageK: reglageK);
  final ecart = ecartAuCorpsNoir(zone, k, reglageK: reglageK);
  return (
    mesure: ecart > ecartMaxPipette
        ? MesurePipette.tropColoree
        : lumiereK != null && ecartDefiMired(k, lumiereK) > ecartMaxLumiere
        ? MesurePipette.fauxNeutre
        : MesurePipette.neutralisee,
    correction: correction,
    kelvin: (k / 50).round() * 50.0,
  );
}

// ── Affichage ──────────────────────────────────────────────────────────────

/// Matrice de couleur pour l'écran : les multiplicateurs linéaires [c],
/// appliqués à une image codée en sRGB, sont élevés à la puissance 1/2,2 et
/// bornés à [0 ; 4].
List<double> matriceAffichage(Rvb c) {
  double g(double v) => math.pow(v, 1 / 2.2).toDouble().clamp(0.0, 4.0);
  return matriceCouleur((r: g(c.r), g: g(c.g), b: g(c.b)));
}
