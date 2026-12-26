import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/outils/collimateurs/bande_distances.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/textes_collimateurs.dart';

import '../../commun/aide_widgets.dart';

/// Retient la place de chaque texte dessiné.
class Toile extends TestRecordingCanvas {
  final textes = <Rect>[];

  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) =>
      textes.add(offset & Size(paragraph.longestLine, paragraph.height));
}

Future<PeintreBande> poser(
  WidgetTester tester,
  ModeAf mode,
  double tempsS, {
  double largeur = 328,
  double echelle = 1,
  ThemeData? theme,
}) async {
  final photo = sceneCycliste.photo(mode, tempsS);
  await tester.pumpWidget(
    enveloppe(
      theme: theme,
      echelle: echelle,
      Center(
        child: SizedBox(
          width: largeur,
          child: BandeDistances(
            zone: photo.zone,
            pointMm: photo.pointMm,
            sujetMm: photo.sujetMm,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle(); // changement de thème animé
  return tester
          .widget<CustomPaint>(
            find.descendant(
              of: find.byType(BandeDistances),
              matching: find.byType(CustomPaint),
            ),
          )
          .painter!
      as PeintreBande;
}

void main() {
  test('échelle linéaire de 14 à 22 m, dans l’ordre du dessin', () {
    double x(double m) => PeintreBande.abscisse(m, 328);
    expect(x(18), (x(14) + x(22)) / 2);
    expect(x(16) - x(14), x(22) - x(20));
    expect(x(14), greaterThan(0));
    expect(x(22), lessThan(328));
    // Hors de l'échelle : au bord.
    expect(x(13), x(14));
    expect(x(30), x(22));
  });

  testWidgets('le cycliste est dans la zone nette quand il est net, à sa '
      'gauche sinon', (tester) async {
    for (final mode in ModeAf.values) {
      for (var i = 0; i <= 8; i++) {
        final p = await poser(tester, mode, i / 20);
        double x(double m) => PeintreBande.abscisse(m, 328);
        final net = sceneCycliste.photo(mode, i / 20).net;
        expect(x(p.sujetM) >= x(p.procheM), net, reason: '$mode, $i');
        expect(x(p.sujetM), lessThan(x(p.lointaineM)));
        // Le repère du point est dans la zone, sur le cycliste en AF continu.
        expect(x(p.pointM), inExclusiveRange(x(p.procheM), x(p.lointaineM)));
        if (mode == ModeAf.continu) expect(p.pointM, p.sujetM);
        // Rien n'est ramené au bord de l'échelle.
        for (final m in [p.sujetM, p.procheM, p.lointaineM]) {
          expect(
            m,
            inExclusiveRange(PeintreBande.minM, PeintreBande.maxM),
            reason: '$mode, $i',
          );
        }
      }
    }
  });

  for (final (largeur, echelle) in [(328.0, 1.0), (288.0, 1.0), (288.0, 2.0)]) {
    testWidgets('$largeur dp, texte ×$echelle : les textes ne se touchent pas '
        'et restent dans le dessin', (tester) async {
      for (final mode in ModeAf.values) {
        for (var i = 0; i <= 8; i++) {
          final p = await poser(
            tester,
            mode,
            i / 20,
            largeur: largeur,
            echelle: echelle,
          );
          final cadre = tester.getSize(find.byType(BandeDistances));
          final toile = Toile();
          p.paint(toile, cadre);
          // Les deux dernières places sont celles des icônes.
          final textes = toile.textes.sublist(0, toile.textes.length - 2);
          expect(textes.length, greaterThanOrEqualTo(4));
          for (final (j, a) in textes.indexed) {
            expect((Offset.zero & cadre).contains(a.topLeft), isTrue);
            expect((Offset.zero & cadre).contains(a.bottomRight), isTrue);
            for (final b in textes.skip(j + 1)) {
              expect(a.overlaps(b), isFalse, reason: '$mode, $i : $a et $b');
            }
          }
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('TalkBack : la bande est décrite par ses distances', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    final photo = sceneCycliste.photo(ModeAf.ponctuel, 0.2);
    await poser(tester, ModeAf.ponctuel, 0.2);
    expect(
      tester.getSemantics(find.byType(BandeDistances)),
      isSemantics(
        label: descriptionBande(
          textes,
          photo.zone,
          photo.pointMm,
          photo.sujetMm,
        ),
        isImage: true,
      ),
    );
    semantique.dispose();
  });

  testWidgets('redessinée quand le cycliste avance ou que le thème change', (
    tester,
  ) async {
    final a = await poser(tester, ModeAf.ponctuel, 0.2);
    expect((await poser(tester, ModeAf.ponctuel, 0.2)).shouldRepaint(a), false);
    expect((await poser(tester, ModeAf.ponctuel, 0.3)).shouldRepaint(a), true);
    expect((await poser(tester, ModeAf.continu, 0.2)).shouldRepaint(a), true);
    final nuit = await poser(
      tester,
      ModeAf.ponctuel,
      0.2,
      theme: themes['nuit'],
    );
    expect(nuit.shouldRepaint(a), true);
  });
}
