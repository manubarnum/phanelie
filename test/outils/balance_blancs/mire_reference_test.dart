import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/mire_reference.dart';

void main() {
  test('pixels au rapport 3:2, opaques', () {
    final p = rasteriserMire(largeur: 60);
    expect(p.largeur, 60);
    expect(p.hauteur, 40);
    expect(p.rgba.length, 60 * 40 * 4);
    for (var i = 3; i < p.rgba.length; i += 4) {
      expect(p.rgba[i], 255);
    }
  });

  test('sans dominante, le gris moyen reste gris', () {
    final c = couleurMire(0.39, 0.42);
    expect(c.r, closeTo(0.46, 1e-9));
    expect(c.g, closeTo(c.r, 1e-9));
    expect(c.b, closeTo(c.r, 1e-9));
  });

  for (final photo in PhotoPipette.values) {
    test('pipette sur le gris moyen : ${photo.nom}', () {
      final p = rasteriserMire(dominante: photo.dominante);
      final x = (0.39 * (p.largeur - 1)).round();
      final y = (0.42 * (p.hauteur - 1)).round();
      final m = mesurerPipette(p.rgba, p.largeur, p.hauteur, x, y);
      expect(m.mesure, MesurePipette.neutralisee);
      expect(m.kelvin, closeTo(photo.lumiereK, 100));
      // La zone, corrigée, devient grise.
      final zone = versLineaire(
        moyenneZone(p.rgba, p.largeur, p.hauteur, x, y),
      );
      final c = m.correction!;
      expect(zone.r * c.r, closeTo(zone.g * c.g, 1e-9));
      expect(zone.b * c.b, closeTo(zone.g * c.g, 1e-9));
    });
  }

  test('pipette sur la tomate : trop colorée', () {
    final p = rasteriserMire(dominante: PhotoPipette.interieur.dominante);
    final m = mesurerPipette(
      p.rgba,
      p.largeur,
      p.hauteur,
      (0.58 * (p.largeur - 1)).round(),
      (0.6 * (p.hauteur - 1)).round(),
    );
    expect(m.mesure, MesurePipette.tropColoree);
  });
}
