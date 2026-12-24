// Sur la vraie photo : si elle change, les messages de l'écran doivent rester
// vrais.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/commun/photo_illustration.dart';
import 'package:phanelie/outils/mesure_lumiere/photo_mesure.dart';
import 'package:phanelie/outils/mesure_lumiere/scenes_mesure.dart';

import '../../commun/aide_widgets.dart';
import 'aide_mesure_lumiere.dart';

const auCentre = PlaceSpot.centre, suit = PlaceSpot.collimateur;

void main() {
  late PhotoMesuree photo;
  setUpAll(() async {
    await lireStatue();
    photo = PhotoMesuree(statue);
  });

  test('écarts de chaque mode, pour les neuf collimateurs', () {
    for (final (mode, place, attendus) in [
      (ModeMesure.evaluative, auCentre, [-4, -4, -4, -3, -4, -4, -3, -4, -4]),
      (ModeMesure.ponderee, auCentre, List.filled(9, -5)),
      (ModeMesure.spot, auCentre, List.filled(9, -5)),
      (ModeMesure.spot, suit, [-5, -4, -5, 4, -5, -5, -2, -5, -4]),
    ]) {
      expect(
        [for (var i = 0; i < 9; i++) photo.cadrage.ecart(mode, i, place)],
        attendus,
        reason: '${mode.name}, ${place.name}',
      );
    }
    expect(photo.ecartDepart, -3);
    // La visée mesure la statue, comme le spot du collimateur au départ.
    expect(photo.visee.ecart(ModeMesure.spot, 3, auCentre), 4);
  });

  test('cadres : statue à gauche, puis au centre ; toujours dans la photo', () {
    for (final (cadre, collimateur) in [
      (photo.cadrage, sceneStatue.collimateurDepart),
      (photo.visee, collimateurCentral),
    ]) {
      final r = cadre.cadre;
      final c = collimateurs[collimateur];
      expect(r.left + c.x * r.width, closeTo(sceneStatue.sujet.x, 1));
      expect(r.top + c.y * r.height, closeTo(sceneStatue.sujet.y, 1));
      expect(
        const Rectangle<double>(0, 0, 1440, 960).containsRectangle(r),
        isTrue,
      );
      expect(r.width / r.height, closeTo(1.5, 0.001));
      expect(cadre.points[collimateur], Cible.sujet);
      expect(cadre.cercles[collimateur], Cible.sujet);
    }
    expect(photo.cadrage.cercles[collimateurCentral], Cible.fond);
    expect(photo.cadrage.points.where((c) => c == Cible.fond), hasLength(7));
  });

  test('pondérée : le grand cercle est bien surtout sur la neige', () {
    final p = PlanLuminance.depuis(
      lineariserRgba8(statue.rgba, statue.largeur, statue.hauteur),
    );
    final cadre = photo.cadrage.cadre;
    final cx = (cadre.left + cadre.width / 2) / sceneStatue.largeur;
    final cy = (cadre.top + cadre.height / 2) / sceneStatue.hauteur;
    expect(
      cibleVisee(
        p,
        cx,
        cy,
        rayon: rayonCentral * cadre.width / sceneStatue.largeur,
        seuil: seuilStatue,
      ),
      Cible.fond,
    );
  });

  test('photo telle quelle : ni zone brûlée ni zone bouchée à cacher', () {
    for (final cadre in [photo.cadrage, photo.visee]) {
      final rendu = cadre.rendu(0);
      expect(rendu.brulee, lessThan(0.005));
      expect(rendu.bouchee, lessThan(0.005));
    }
  });

  test(
    'statue bien exposée de +1/3 à +2 IL, neige jamais sauvée avec elle',
    () {
      final correcte = [
        for (var e = -9; e <= 13; e++)
          if (photo.etatStatue(e) == EtatSujet.correct) e,
      ];
      expect(correcte, [1, 2, 3, 4, 5, 6]);
      expect(photo.cadrage.rendu(1).brulee, closeTo(0.14, 0.02));
      expect(photo.cadrage.rendu(2).brulee, greaterThan(0.6));
      expect(photo.etatNeige(-3), EtatSujet.correct);
      expect(photo.etatNeige(0), EtatSujet.tropClair);
      expect(photo.etatNeige(-9), EtatSujet.tropSombre);
    },
  );

  test('rendu : gardé tant que l’exposition ne change pas', () {
    final rendu = photo.cadrage.rendu(-3);
    expect(photo.cadrage.rendu(-3).histogramme, same(rendu.histogramme));
    expect(
      photo.cadrage.rendu(3).histogramme.luminance.last,
      greaterThan(rendu.histogramme.luminance.last),
    );
  });

  testWidgets('photo exposée : le gain de l’écart, sur toute la photo sans '
      'cadre', (tester) async {
    Future<void> poser(int ecart, {Rectangle<double>? cadre}) =>
        tester.pumpWidget(
          enveloppe(
            SizedBox(
              width: 300,
              height: 200,
              child: PhotoExposee(photoStatue, ecart: ecart, cadre: cadre),
            ),
          ),
        );
    ColorFilter filtre() =>
        tester.widget<ColorFiltered>(find.byType(ColorFiltered)).colorFilter;
    Rectangle<double> cadre() =>
        tester.widget<PhotoRecadree>(find.byType(PhotoRecadree)).cadre;

    await poser(0);
    expect(filtre(), ColorFilter.matrix(matriceAffichage((r: 1, g: 1, b: 1))));
    expect(cadre(), const Rectangle<double>(0, 0, 1440, 960));
    await poser(3, cadre: photo.visee.cadre);
    expect(filtre(), ColorFilter.matrix(matriceAffichage((r: 2, g: 2, b: 2))));
    expect(cadre(), photo.visee.cadre);
  });
}
