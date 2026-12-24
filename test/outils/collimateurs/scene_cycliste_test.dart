import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/outils/collimateurs/peintre_calque.dart';
import 'package:phanelie/outils/collimateurs/scene_cycliste.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/vue_mouvement.dart';
import 'package:phanelie/outils/collimateurs/vue_trois_plans.dart';

/// Cadre de 600 × 400 px, entouré de son fond perdu.
const largeur = 600, hauteur = 400;
final marge = (largeur * VueTroisPlans.fondPerdu).round();
final colonnes = largeur + 2 * marge, lignes = hauteur + 2 * marge;

/// Opacité (0 à 255) d'un calque au point (x, y) du cadre, en px.
Future<int Function(int x, int y)> dessiner(PeintreCalque peintre) async {
  final enregistreur = ui.PictureRecorder();
  peintre.paint(
    Canvas(enregistreur),
    Size(colonnes.toDouble(), lignes.toDouble()),
  );
  final dessin = enregistreur.endRecording();
  final image = await dessin.toImage(colonnes, lignes);
  final ByteData octets = (await image.toByteData(
    format: ui.ImageByteFormat.rawRgba,
  ))!;
  image.dispose();
  dessin.dispose();
  return (x, y) =>
      octets.getUint8(((y + marge) * colonnes + x + marge) * 4 + 3);
}

/// Rectangle qu'occupe un calque dans le cadre et son fond perdu, en px.
Rect emprise(int Function(int x, int y) opacite) {
  var gauche = colonnes, haut = lignes, droite = -marge, bas = -marge;
  for (var y = -marge; y < hauteur + marge; y++) {
    for (var x = -marge; x < largeur + marge; x++) {
      if (opacite(x, y) == 0) continue;
      if (x < gauche) gauche = x;
      if (x > droite) droite = x;
      if (y < haut) haut = y;
      if (y > bas) bas = y;
    }
  }
  return Rect.fromLTRB(
    gauche.toDouble(),
    haut.toDouble(),
    droite + 1.0,
    bas + 1.0,
  );
}

void main() {
  final distances = [
    for (var i = 0; i <= 8; i++)
      sceneCycliste.photo(ModeAf.ponctuel, i / 20).sujetMm / 1000,
  ];

  test('le cycliste reste entier dans le cadre, à tous les délais, sans '
      'passer sous la loupe', () async {
    const cote = VueMouvement.partLoupe * largeur;
    // La loupe est à 8 dp du bord droit d'une photo d'au moins 160 dp.
    const gaucheLoupe = largeur - cote - largeur * 8 / 160;
    for (final d in distances) {
      final e = emprise(await dessiner(PeintreCycliste(d)));
      expect(e.top, greaterThan(0), reason: '$d m');
      expect(e.bottom, lessThan(hauteur), reason: '$d m');
      expect(e.right, lessThanOrEqualTo(gaucheLoupe), reason: '$d m');
    }
  });

  test('il grandit comme l’inverse de sa distance', () async {
    final loin = emprise(await dessiner(PeintreCycliste(distances.first)));
    final pres = emprise(await dessiner(PeintreCycliste(distances.last)));
    expect(distances.first / distances.last, closeTo(1.286, 0.001));
    expect(pres.height / loin.height, closeTo(1.286, 0.02));
    expect(pres.width / loin.width, closeTo(1.286, 0.02));
  });

  test('la loupe est toujours pleine de son visage', () async {
    const demi =
        VueMouvement.partLoupe * largeur / VueMouvement.grossissement / 2;
    for (final d in distances) {
      final opacite = await dessiner(PeintreCycliste(d));
      final v = PeintreCycliste.visage(d);
      var plein = 0, total = 0;
      for (var dy = -demi; dy < demi; dy++) {
        for (var dx = -demi; dx < demi; dx++) {
          total++;
          if (opacite(
                (v.dx * largeur + dx).round(),
                (v.dy * hauteur + dy).round(),
              ) ==
              255) {
            plein++;
          }
        }
      }
      expect(plein / total, greaterThan(0.85), reason: '$d m');
    }
  });

  test('le fond couvre le cadre et son fond perdu', () async {
    final opacite = await dessiner(const PeintreSousBois());
    for (var y = -marge; y < hauteur + marge; y += 5) {
      for (var x = -marge; x < largeur + marge; x += 5) {
        expect(opacite(x, y), 255, reason: '($x, $y)');
      }
    }
  });

  test('redessiné quand sa distance change', () {
    const peintre = PeintreCycliste(17.5);
    expect(peintre.shouldRepaint(const PeintreCycliste(17.5)), isFalse);
    expect(peintre.shouldRepaint(const PeintreCycliste(20)), isTrue);
  });

  test('le fond perdu suffit au plus grand flou', () {
    final n = nombreOuvertureExact(sceneCycliste.ouverture);
    for (final mode in ModeAf.values) {
      for (var i = 0; i <= 8; i++) {
        final photo = sceneCycliste.photo(mode, i / 20);
        for (final planMm in [photo.sujetMm, sceneCycliste.fondM * 1000]) {
          final tache = tacheRelative(
            sceneCycliste.focaleMm,
            n,
            photo.pointMm,
            planMm,
          );
          expect(VueTroisPlans.fondPerdu, greaterThan(3 * tache / 4));
        }
      }
    }
  });
}
