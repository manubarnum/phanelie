// Boussole du téléphone (outil Heure dorée) : lecture des événements du
// canal natif et angle relatif au soleil. Dart pur ; le canal lui-même est
// dans `lib/natif/`.

/// Une lecture de la boussole du téléphone.
class LectureBoussole {
  /// Crée une lecture.
  const LectureBoussole({
    required this.disponible,
    this.cap,
    this.precision = 0,
  });

  /// Lecture d'un téléphone sans boussole, ou d'un événement illisible.
  static const LectureBoussole indisponible = LectureBoussole(
    disponible: false,
  );

  /// Faux sans magnétomètre ni capteur d'orientation : pas de boussole.
  final bool disponible;

  /// Cap du téléphone en degrés depuis le nord géographique, vers l'est,
  /// dans [0, 360[ : le code natif corrige la déclinaison magnétique du
  /// lieu choisi (`GeomagneticField`). Sans correction, l'écart atteindrait
  /// 4° en France métropolitaine, et de 9 à 19° outre-mer.
  final double? cap;

  /// Précision du magnétomètre, de 0 (non fiable) à 3 (haute).
  final int precision;

  /// Vrai si la boussole doit être étalonnée (précision faible ou nulle).
  bool get aEtalonner => disponible && precision <= 1;

  /// Événement natif `{ disponible, cap, precision }` ; [indisponible] s'il
  /// est illisible.
  static LectureBoussole depuisEvenement(Object? evenement) {
    if (evenement is! Map || evenement['disponible'] != true) {
      return indisponible;
    }
    final cap = evenement['cap'];
    final precision = evenement['precision'];
    if (cap is! num || !cap.isFinite) return indisponible;
    return LectureBoussole(
      disponible: true,
      cap: cap.toDouble() % 360,
      precision: precision is int ? precision.clamp(0, 3) : 0,
    );
  }
}

/// Angle de la [cible] (azimut, degrés) vu depuis le [cap] du téléphone,
/// dans ]−180, 180] : positif à droite, négatif à gauche.
double angleRelatif(double cible, double cap) {
  final a = (cible - cap) % 360;
  return a > 180 ? a - 360 : a;
}
