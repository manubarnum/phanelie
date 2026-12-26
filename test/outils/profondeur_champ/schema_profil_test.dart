import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/profondeur_champ.dart';
import 'package:phanelie/outils/profondeur_champ/schema_profil.dart';

import '../../commun/aide_widgets.dart';

/// Rectangle de la zone nette (les seuls RRect de 34 dp de haut), dessiné
/// pour [zone] dans un schéma de 360 dp de large.
Future<Rect> rectangleZone(
  WidgetTester tester,
  ZoneNettete zone,
  double distanceMm,
) async {
  await tester.pumpWidget(
    Center(
      child: CustomPaint(
        size: const Size(360, 130),
        painter: PeintreSchemaProfil(
          procheM: zone.procheMm / 1000,
          lointaineM: zone.lointaineMm / 1000,
          distanceM: distanceMm / 1000,
          hyperfocaleM: 100,
          trait: Colors.black,
          zone: Colors.green,
          sujet: Colors.black,
          repere: Colors.purple,
          styleTexte: const TextStyle(fontSize: 12),
          textes: textes,
          echelleTexte: TextScaler.noScaling,
        ),
      ),
    ),
  );
  final rects = <Rect>[];
  expect(
    find.byType(CustomPaint),
    paints..everything((methode, args) {
      if (methode == #drawRRect) {
        final r = (args[0] as RRect).outerRect;
        if ((r.height - 34).abs() < 1e-9) rects.add(r);
      }
      return true;
    }),
  );
  expect(rects, isNotEmpty);
  return rects.first;
}

/// Position sur l'échelle du peintre (360 dp : de 48 à 322 dp, 20 cm à
/// 150 m, logarithmique).
double x(double distanceM) =>
    48 + log(distanceM / 0.2) / log(150 / 0.2) * (322 - 48);

void main() {
  testWidgets('portrait (85 mm, f/2.8, 2 m) : zone nette visible', (
    tester,
  ) async {
    // De 1,956 à 2,046 m : moins de 2 dp à l'échelle.
    final zone = zoneNettete(85, nombreOuvertureExact(6), 0.030, 2000);
    final milieu = (x(zone.procheMm / 1000) + x(zone.lointaineMm / 1000)) / 2;
    final r = await rectangleZone(tester, zone, 2000);
    expect(r.width, closeTo(PeintreSchemaProfil.largeurZoneMin, 1e-9));
    expect(r.center.dx, closeTo(milieu, 1e-9));
  });

  testWidgets('zone large (50 mm, f/8, 3 m) : limites inchangées', (
    tester,
  ) async {
    final zone = zoneNettete(50, nombreOuvertureExact(15), 0.030, 3000);
    final r = await rectangleZone(tester, zone, 3000);
    expect(r.left, closeTo(x(zone.procheMm / 1000), 1e-9));
    expect(r.right, closeTo(x(zone.lointaineMm / 1000), 1e-9));
  });
}
