import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/outils/collimateurs/scene_cycliste.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/vue_mouvement.dart';
import 'package:phanelie/outils/collimateurs/vue_trois_plans.dart';

import '../../commun/aide_widgets.dart';

Future<void> poser(
  WidgetTester tester,
  ModeAf mode,
  double tempsS, {
  double largeur = 300,
}) {
  final photo = sceneCycliste.photo(mode, tempsS);
  return tester.pumpWidget(
    enveloppe(
      Center(
        child: SizedBox(
          width: largeur,
          child: VueMouvement(
            scene: sceneCycliste,
            sujetMm: photo.sujetMm,
            pointMm: photo.pointMm,
            libelle: 'Un cycliste',
          ),
        ),
      ),
    ),
  );
}

final vues = find.byType(VueTroisPlans);

void main() {
  testWidgets('AF ponctuel à 0,2 s : cycliste et fond flous ; AF continu : '
      'cycliste net', (tester) async {
    await poser(tester, ModeAf.ponctuel, 0.2);
    var [cycliste, fond] = tester.widget<VueTroisPlans>(vues.first).taches;
    expect(cycliste, closeTo(0.00175, 0.00002));
    expect(fond, closeTo(0.00935, 0.0001));

    await poser(tester, ModeAf.continu, 0.2);
    [cycliste, fond] = tester.widget<VueTroisPlans>(vues.first).taches;
    expect(cycliste, 0);
    expect(fond, closeTo(0.0111, 0.0001));
  });

  for (final largeur in [120.0, 300.0]) {
    testWidgets('photo de $largeur dp : la loupe montre la même photo, six '
        'fois plus grande, centrée sur le visage', (tester) async {
      for (final t in [0.0, 0.4]) {
        await poser(tester, ModeAf.ponctuel, t, largeur: largeur);
        expect(vues, findsNWidgets(2));
        final cadre = tester.getRect(find.byType(VueMouvement));
        expect(cadre.size, Size(largeur, largeur / 1.5));
        expect(tester.getRect(vues.first), cadre);

        final grande = tester.getRect(vues.last);
        expect(grande.width, closeTo(6 * largeur, 0.01));
        expect(grande.height, closeTo(4 * largeur, 0.01));
        expect(
          tester.widget<VueTroisPlans>(vues.last).taches,
          tester.widget<VueTroisPlans>(vues.first).taches,
        );
        final visage = PeintreCycliste.visage(
          sceneCycliste.photo(ModeAf.ponctuel, t).sujetMm / 1000,
        );
        final cote = 0.3 * largeur;
        final milieu = Offset(
          cadre.right - 8 - cote / 2,
          cadre.top + 8 + cote / 2,
        );
        expect(
          grande.topLeft +
              Offset(visage.dx * grande.width, visage.dy * grande.height),
          within(distance: 0.01, from: milieu),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('TalkBack : une seule image, décrite', (tester) async {
    final semantique = tester.ensureSemantics();
    await poser(tester, ModeAf.ponctuel, 0.2);
    expect(
      tester.getSemantics(find.byType(VueMouvement)),
      isSemantics(label: 'Un cycliste', isImage: true),
    );
    semantique.dispose();
  });

  test('renvoi : redessiné si le visage ou la loupe se déplace', () {
    const a = Rect.fromLTWH(0, 0, 10, 10), b = Rect.fromLTWH(1, 0, 10, 10);
    const peintre = PeintreRenvoi(source: a, loupe: b);
    expect(
      peintre.shouldRepaint(const PeintreRenvoi(source: a, loupe: b)),
      isFalse,
    );
    expect(
      peintre.shouldRepaint(const PeintreRenvoi(source: b, loupe: b)),
      isTrue,
    );
    expect(
      peintre.shouldRepaint(const PeintreRenvoi(source: a, loupe: a)),
      isTrue,
    );
  });
}
