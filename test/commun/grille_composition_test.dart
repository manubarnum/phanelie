import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/grille_composition.dart';

void main() {
  testWidgets('tiers en pointillés : traits courts, sans exception', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Center(
        child: SizedBox(width: 300, height: 200, child: GrilleComposition()),
      ),
    );
    expect(tester.takeException(), isNull);
    final segments = <(Offset, Offset)>[];
    expect(
      find.byType(CustomPaint),
      paints..everything((methode, args) {
        if (methode == #drawLine) {
          segments.add((args[0] as Offset, args[1] as Offset));
        }
        return true;
      }),
    );
    // Lignes pleines : 8 traits (2 tiers × 2 sens × trait et ombre).
    expect(segments.length, greaterThan(8));
    for (final (a, b) in segments) {
      expect((b - a).distance, lessThanOrEqualTo(longueurTiret + 1e-9));
      // Chaque tiret est sur une ligne des tiers.
      final surTiers =
          [100.0, 200.0].contains(a.dx) && a.dx == b.dx ||
          [200 / 3, 400 / 3].any((y) => (a.dy - y).abs() < 1e-9) &&
              a.dy == b.dy;
      expect(surTiers, isTrue, reason: '$a → $b');
    }
  });

  testWidgets('dans une zone décalée (cadre du recadreur) : sur ses tiers', (
    tester,
  ) async {
    const zone = Rect.fromLTWH(50, 20, 300, 150);
    await tester.pumpWidget(
      Center(
        child: SizedBox(
          width: 400,
          height: 200,
          child: CustomPaint(painter: _PeintreZone(zone)),
        ),
      ),
    );
    final segments = <(Offset, Offset)>[];
    expect(
      find.byType(CustomPaint),
      paints..everything((methode, args) {
        if (methode == #drawLine) {
          segments.add((args[0] as Offset, args[1] as Offset));
        }
        return true;
      }),
    );
    expect(segments, isNotEmpty);
    for (final (a, b) in segments) {
      final surTiers =
          [150.0, 250.0].contains(a.dx) && a.dx == b.dx ||
          [70.0, 120.0].contains(a.dy) && a.dy == b.dy;
      expect(surTiers, isTrue, reason: '$a → $b');
      for (final o in [a, b]) {
        expect(zone.inflate(1e-9).contains(o), isTrue, reason: '$o');
      }
    }
  });

  test('dessin fixe : jamais repeint', () {
    expect(const PeintreGrille().shouldRepaint(const PeintreGrille()), isFalse);
  });
}

/// Peintre de test : la grille dans une zone donnée.
class _PeintreZone extends CustomPainter {
  const _PeintreZone(this.zone);

  final Rect zone;

  @override
  void paint(Canvas canvas, Size size) => dessinerGrille(canvas, zone);

  @override
  bool shouldRepaint(_PeintreZone ancien) => ancien.zone != zone;
}
