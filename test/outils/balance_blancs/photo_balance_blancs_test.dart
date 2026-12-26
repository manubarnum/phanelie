import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/photo_balance_blancs.dart';

/// Points de la photo (de 0 à 1) : mur blanc du parapet, gazon des
/// marches, minaret en plein soleil.
const mur = (0.2, 0.75), gazon = (0.53, 0.82), minaret = (0.8, 0.45);

({MesurePipette mesure, Rvb? correction, double? kelvin}) mesurer(
  PixelsPhoto p,
  (double, double) point,
) => mesurerPipette(
  p.rgba,
  p.largeur,
  p.hauteur,
  (point.$1 * (p.largeur - 1)).round(),
  (point.$2 * (p.hauteur - 1)).round(),
);

void main() {
  test('sans dominante, les pixels ne changent pas', () {
    final rgba = Uint8List.fromList([
      for (var v = 0; v < 256; v++) ...[v, 255 - v, v ~/ 2, 255],
    ]);
    final p = pixelsSousDominante(PixelsPhoto(rgba, 256, 1), (
      r: 1,
      g: 1,
      b: 1,
    ));
    expect(p.rgba, rgba);
  });

  test('dominante : multiplie en linéaire, bornée au blanc', () {
    final p = pixelsSousDominante(
      PixelsPhoto(Uint8List.fromList([128, 128, 250, 0]), 1, 1),
      (r: 2, g: 0.5, b: 2),
    );
    // 128 → 0,2158 linéaire ; × 2 → 0,4317 → 175,6 ; × 0,5 → 0,1079 → 92,3.
    expect(p.rgba, [176, 92, 255, 255]);
  });

  testWidgets('photo réelle : la pipette retrouve la lumière', (tester) async {
    final photo = (await tester.runAsync(chargerPhotoBalanceBlancs))!;
    expect(
      (photo.largeur, photo.hauteur),
      (largeurPixelsPipette, hauteurPixelsPipette),
    );
    for (final lumiere in PhotoPipette.values) {
      final p = pixelsSousDominante(photo, lumiere.dominante);
      final m = mesurer(p, mur);
      expect(m.mesure, MesurePipette.neutralisee, reason: lumiere.name);
      // Les blancs de la photo sont un peu chauds (≈ 5 200 K) : l'estimation
      // reste proche de la lumière simulée.
      expect(m.kelvin, closeTo(lumiere.lumiereK, 500), reason: lumiere.name);
      expect(mesurer(p, gazon).mesure, MesurePipette.tropColoree);
      expect(mesurer(p, minaret).mesure, MesurePipette.brulee);
    }
  });
}
