// Objectifs du téléphone de l'utilisateur (carte « Votre téléphone » de
// l'outil Capteurs et focales). Les données viennent du canal natif des
// objectifs ; leur lecture est testée ici sur des cartes comme celles qu'il
// renvoie. Dart pur.

import 'capteurs.dart';

/// Côté de l'objectif.
enum SensObjectif { arriere, avant, externe }

/// Un objectif du téléphone, avec ses valeurs réelles lues par le canal
/// natif : focale et dimensions du capteur, en mm.
class ObjectifTelephone {
  /// Crée un objectif à partir des valeurs lues sur l'appareil.
  const ObjectifTelephone({
    required this.focaleMm,
    required this.largeurMm,
    required this.hauteurMm,
    this.id = '',
    this.sens = SensObjectif.arriere,
    this.logique = false,
    this.principal = false,
  });

  /// Focale réelle, en mm.
  final double focaleMm;

  /// Largeur réelle du capteur, en mm.
  final double largeurMm;

  /// Hauteur réelle du capteur, en mm.
  final double hauteurMm;

  /// Identifiant de la caméra pour Android.
  final String id;

  /// Côté de l'objectif.
  final SensObjectif sens;

  /// Caméra logique, qui regroupe des caméras physiques.
  final bool logique;

  /// Objectif principal : celui de la caméra logique arrière, sinon la
  /// première caméra arrière retenue.
  final bool principal;

  /// Coefficient réel, calculé sur les dimensions
  /// (voir [coefficientDepuisDimensions]).
  double get coefficient => coefficientDepuisDimensions(largeurMm, hauteurMm);

  /// Focale équivalente plein format, en mm (ex. 6,9 mm → ≈ 24 mm).
  double get focaleEqMm => focaleMm * coefficient;

  ObjectifTelephone _commePrincipal() => ObjectifTelephone(
    focaleMm: focaleMm,
    largeurMm: largeurMm,
    hauteurMm: hauteurMm,
    id: id,
    sens: sens,
    logique: logique,
    principal: true,
  );

  /// Lecture d'une carte du canal (`id`, `sens`, `focales`, `largeur`,
  /// `hauteur`, `logique`) ; `null` si une valeur manque ou n'a pas de sens.
  /// Seule la première focale de la liste est retenue.
  static ObjectifTelephone? depuisCarte(Map<Object?, Object?> carte) {
    final focales = carte['focales'];
    final largeur = carte['largeur'];
    final hauteur = carte['hauteur'];
    if (focales is! List || focales.isEmpty) return null;
    final focale = focales.first;
    if (focale is! num || largeur is! num || hauteur is! num) return null;
    final valeurs = [focale, largeur, hauteur];
    if (!valeurs.every((v) => v.isFinite && v > 0)) return null;
    return ObjectifTelephone(
      focaleMm: focale.toDouble(),
      largeurMm: largeur.toDouble(),
      hauteurMm: hauteur.toDouble(),
      id: '${carte['id'] ?? ''}',
      sens: switch (carte['sens']) {
        'arriere' => SensObjectif.arriere,
        'avant' => SensObjectif.avant,
        _ => SensObjectif.externe,
      },
      logique: carte['logique'] == true,
    );
  }

  /// Même objectif à 0,05 mm près, du même côté.
  bool _memeQue(ObjectifTelephone o) =>
      o.sens == sens &&
      (o.focaleMm - focaleMm).abs() < 0.05 &&
      (o.largeurMm - largeurMm).abs() < 0.05 &&
      (o.hauteurMm - hauteurMm).abs() < 0.05;

  @override
  String toString() =>
      'ObjectifTelephone($id, ${sens.name}, $focaleMm mm, '
      '$largeurMm × $hauteurMm mm ≈ ${focaleEqMm.round()} mm éq.)';
}

/// Objectifs lus sur le canal : caméras logiques retirées quand des caméras
/// physiques du même côté sont listées, doublons retirés. La principale est
/// la caméra physique identique à la caméra logique arrière (l'ordre des
/// caméras physiques n'est pas garanti par Android), sinon la première
/// caméra arrière restante. Arrière d'abord, puis avant, puis externe,
/// chacun du plus court au plus long. Les entrées illisibles sont ignorées.
List<ObjectifTelephone> objectifsDepuisCanal(List<Object?> brut) {
  final lus = brut
      .whereType<Map<Object?, Object?>>()
      .map(ObjectifTelephone.depuisCarte)
      .whereType<ObjectifTelephone>()
      .toList();
  final retenus = <ObjectifTelephone>[];
  for (final o in lus) {
    if (o.logique && lus.any((p) => !p.logique && p.sens == o.sens)) continue;
    if (retenus.any(o._memeQue)) continue;
    retenus.add(o);
  }
  final logique = lus
      .where((o) => o.logique && o.sens == SensObjectif.arriere)
      .firstOrNull;
  var i = logique == null ? -1 : retenus.indexWhere(logique._memeQue);
  if (i < 0) i = retenus.indexWhere((o) => o.sens == SensObjectif.arriere);
  if (i >= 0) retenus[i] = retenus[i]._commePrincipal();
  retenus.sort((a, b) {
    final s = a.sens.index.compareTo(b.sens.index);
    return s != 0 ? s : a.focaleEqMm.compareTo(b.focaleEqMm);
  });
  return retenus;
}
