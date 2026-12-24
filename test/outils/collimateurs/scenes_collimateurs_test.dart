import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/outils/collimateurs/photos_defi.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/vue_trois_plans.dart';

void main() {
  // Chaque scène, et la plus grande ouverture qu'on peut y choisir.
  for (final (s, plusOuvert) in [
    (sceneBranche, 6), // f/2.8
    for (final photo in photosDefi) (photo.scene, photo.scene.ouverture),
  ]) {
    test('${s.id} : plans du plus proche au plus loin, neuf plans visés, un '
        'collimateur au moins sur le sujet, jamais le sujet en Auto', () {
      final distances = [for (final p in s.plans) p.distanceM];
      expect(distances, hasLength(3));
      expect(distances, [...distances]..sort());
      expect(s.planVise, hasLength(collimateurs.length));
      for (final plan in s.planVise) {
        expect(plan, inInclusiveRange(0, s.plans.length - 1));
      }
      expect(s.planVise, contains(s.planSujet));
      expect(
        faireLePoint(s, ChoixCollimateur.auto, collimateurCentral).plan,
        isNot(s.planSujet),
      );
    });

    test('${s.id} : le fond perdu couvre le plus grand flou', () {
      for (final net in s.plans) {
        for (final autre in s.plans) {
          final tache = tacheRelative(
            s.focaleMm,
            nombreOuvertureExact(plusOuvert),
            net.distanceM * 1000,
            autre.distanceM * 1000,
            largeurCapteurMm: s.largeurCapteurMm,
          );
          // Près de trois écarts types (tache / 4) : au-delà, plus rien ne
          // se voit.
          expect(
            VueTroisPlans.fondPerdu,
            greaterThan(2.9 * tache / 4),
            reason: 'point sur ${net.nom}, ${autre.nom}',
          );
        }
      }
    });
  }

  test('branche : quel que soit le plan net, les deux autres sont flous de '
      'f/2.8 à f/22', () {
    final cercle = cercleConfusionMm(1);
    for (final net in sceneBranche.plans) {
      for (final autre in sceneBranche.plans) {
        for (var i = 6; i <= 24; i++) {
          expect(
            estNet(
              sceneBranche.focaleMm,
              nombreOuvertureExact(i),
              cercle,
              net.distanceM * 1000,
              autre.distanceM * 1000,
            ),
            autre == net,
            reason: 'point sur ${net.nom}, ${autre.nom}, index $i',
          );
        }
      }
    }
  });

  group('branche, dessin à l’appui', () {
    // Cadre de 600 × 400 px, entouré de son fond perdu.
    const largeur = 600, hauteur = 400;
    final marge = (largeur * VueTroisPlans.fondPerdu).round();
    final taille = Size(largeur + 2.0 * marge, hauteur + 2.0 * marge);
    final opacites = <ByteData>[];

    /// Opacité (0 à 255) du calque [i] au point ([x], [y]) du cadre.
    int opacite(int i, num x, num y) => opacites[i].getUint8(
      ((y.round() + marge) * taille.width.toInt() + x.round() + marge) * 4 + 3,
    );

    setUpAll(() async {
      for (final calque in calquesBranche) {
        final enregistreur = ui.PictureRecorder();
        (calque as CustomPaint).painter!.paint(Canvas(enregistreur), taille);
        final dessin = enregistreur.endRecording();
        final image = await dessin.toImage(
          taille.width.toInt(),
          taille.height.toInt(),
        );
        opacites.add(
          (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!,
        );
        image.dispose();
        dessin.dispose();
      }
    });

    test(
      'un calque par plan ; chaque collimateur posé sur le plan annoncé',
      () {
        expect(opacites, hasLength(sceneBranche.plans.length));
        for (final (i, c) in collimateurs.indexed) {
          // Le centre, puis les coins du petit carré (12 dp sur 328).
          for (final (dx, dy) in const [
            (0, 0),
            (-11, -11),
            (11, -11),
            (-11, 11),
            (11, 11),
          ]) {
            final vu = [for (var plan = 0; plan < opacites.length; plan++) plan]
                .firstWhere(
                  (plan) =>
                      opacite(plan, c.x * largeur + dx, c.y * hauteur + dy) >
                      127,
                );
            expect(vu, sceneBranche.planVise[i], reason: '${c.nom} ($dx, $dy)');
          }
        }
      },
    );

    test('ce qui touche un bord se prolonge dans le fond perdu', () {
      final gauche = -marge, haut = -marge;
      final droite = largeur + marge - 1, bas = hauteur + marge - 1;
      for (final (x, y) in [
        (gauche, haut),
        (droite, haut),
        (gauche, bas),
        (droite, bas),
        (gauche, 200),
        (droite, 200),
        (300, haut),
      ]) {
        expect(opacite(2, x, y), 255, reason: 'fond ($x, $y)');
      }
      for (final x in [gauche, 300, droite]) {
        expect(opacite(1, x, bas), 255, reason: 'muret ($x)');
      }
      expect(opacite(0, gauche, 0.607 * hauteur), 255, reason: 'branche');
    });
  });
}
