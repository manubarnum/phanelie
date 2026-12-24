import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/outils/mesure_lumiere/zone_mesuree.dart';

const taille = Size(300, 200);

PeintreZoneMesuree peintre(
  ModeMesure mode, {
  int collimateur = 3,
  PlaceSpot place = PlaceSpot.centre,
}) => PeintreZoneMesuree(mode: mode, collimateur: collimateur, place: place);

/// Vérifie qu'un tracé fermé entoure les points [dedans] et pas [dehors].
void entoure(
  PeintreZoneMesuree p, {
  required List<Offset> dedans,
  required List<Offset> dehors,
}) => expect(
  (Canvas c) => p.paint(c, taille),
  paints..something(
    (methode, arguments) =>
        methode == #drawPath &&
        dedans.every((arguments[0] as Path).contains) &&
        !dehors.any((arguments[0] as Path).contains),
  ),
);

void main() {
  // Rayon du spot : 9,2 % de la largeur, soit 27,6 dp.
  test('spot : le cercle mesuré, au centre ou sur le collimateur', () {
    for (final (place, cx) in [
      (PlaceSpot.centre, 150.0),
      (PlaceSpot.collimateur, 81.0),
    ]) {
      entoure(
        peintre(ModeMesure.spot, place: place),
        dedans: [Offset(cx, 100), Offset(cx + 27, 100), Offset(cx, 73)],
        dehors: [Offset(cx + 28.5, 100), Offset(cx, 71)],
      );
    }
  });

  test('pondérée : le disque central, d’un tiers de la largeur', () {
    entoure(
      peintre(ModeMesure.ponderee),
      dedans: const [Offset(150, 100), Offset(199, 100), Offset(150, 51)],
      dehors: const [Offset(201, 100), Offset(150, 49)],
    );
  });

  test('évaluative : la zone du collimateur actif, au trait épais', () {
    // Collimateur gauche : 2e zone sur 7 en largeur, 3e sur 5 en hauteur.
    entoure(
      peintre(ModeMesure.evaluative),
      dedans: const [Offset(81, 100), Offset(44, 81), Offset(85, 119)],
      dehors: const [Offset(41, 100), Offset(87, 100), Offset(81, 79)],
    );
    expect(
      (Canvas c) => peintre(ModeMesure.evaluative).paint(c, taille),
      paints
        ..path(strokeWidth: 3)
        ..path(strokeWidth: 1)
        ..path(strokeWidth: 5)
        ..path(strokeWidth: 3),
    );
  });

  test('redessiné si le mode, le collimateur ou la place change', () {
    final p = peintre(ModeMesure.spot);
    expect(p.shouldRepaint(peintre(ModeMesure.spot)), isFalse);
    for (final autre in [
      peintre(ModeMesure.ponderee),
      peintre(ModeMesure.spot, collimateur: 5),
      peintre(ModeMesure.spot, place: PlaceSpot.collimateur),
    ]) {
      expect(p.shouldRepaint(autre), isTrue);
    }
  });
}
