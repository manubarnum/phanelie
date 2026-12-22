import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/calcul/traitement_image.dart';
import 'package:phanelie/outils/prise_de_vue/atelier_simulation.dart';
import 'package:phanelie/outils/prise_de_vue/detourage.dart';
import 'package:phanelie/outils/prise_de_vue/service_prise_de_vue.dart';

/// Photo grise 40 × 30.
Uint8List photo() => img.encodeJpg(
  img.Image(width: 40, height: 30)..clear(img.ColorRgb8(128, 128, 128)),
);

/// Image du viseur grise.
ImageFlux flux(int l, int h) {
  final lc = (l + 1) >> 1, hc = (h + 1) >> 1;
  return ImageFlux(
    largeur: l,
    hauteur: h,
    y: Uint8List(l * h)..fillRange(0, l * h, 128),
    u: Uint8List(lc * hc)..fillRange(0, lc * hc, 128),
    v: Uint8List(lc * hc)..fillRange(0, lc * hc, 128),
    ligneY: l,
    ligneUV: lc,
    pasUV: 1,
  );
}

ParametresSimulation parametres({int images = 1, double rayon = 0}) =>
    ParametresSimulation(
      ecartEnTiers: 0,
      images: images,
      rafalePlafonnee: false,
      vitesseNonSimulable: false,
      rayonFlou: rayon,
      grain: 0,
    );

void main() {
  late int detourages;

  Future<Detourage> detourer(ImageRgb image) async {
    detourages++;
    final masque = MasqueSujet(
      image.largeur,
      image.hauteur,
      Float32List(image.largeur * image.hauteur)..fillRange(0, 100, 1),
    );
    return Detourage(EtatDetourage.sujet, masque);
  }

  setUp(() => detourages = 0);

  AtelierSimulation atelier(List<ImageFlux> rafale) =>
      AtelierSimulation(jpeg: photo(), rafale: rafale, detourer: detourer);

  test(
    'simulation enregistrée : 3 000 px de grand côté au plus (E11)',
    () async {
      final grande = img.encodeJpg(
        img.Image(width: 3200, height: 100)..clear(img.ColorRgb8(90, 90, 90)),
      );
      final a = AtelierSimulation(
        jpeg: grande,
        rafale: const [],
        detourer: detourer,
      );
      final sortie = img.decodeJpg(
        await a.pleineDefinition(parametres(rayon: 0.02)),
      )!;
      expect(sortie.width, AtelierSimulation.coteExport);
      expect(sortie.width, 3000);
      // Une photo plus petite garde sa taille.
      final petite = img.decodeJpg(
        await atelier(const []).pleineDefinition(parametres()),
      )!;
      expect(petite.width, 40);
    },
  );

  test('aperçu sans rafale : la photo réduite, en BMP', () async {
    final a = atelier(const []);
    final bmp = img.decodeBmp(await a.apercu(parametres()))!;
    expect((bmp.width, bmp.height), (40, 30));
    expect(detourages, 0);
  });

  test('images utilisables bornées par la rafale', () {
    final a = atelier([flux(40, 30), flux(40, 30)]);
    expect(a.imagesUtilisables(parametres(images: 8)), 2);
    expect(a.imagesUtilisables(parametres()), 1);
  });

  test('sans rafale : la photo compte pour une image', () {
    final a = atelier(const []);
    expect(a.imagesUtilisables(parametres()), 1);
    expect(a.imagesUtilisables(parametres(images: 8)), 1);
  });

  test('flou demandé : un seul détourage', () async {
    final a = atelier(const []);
    await a.apercu(parametres(rayon: 0.025));
    await a.apercu(parametres(rayon: 0.01));
    expect(detourages, 1);
    expect((await a.detourage()).etat, EtatDetourage.sujet);
  });

  group('cadre de la rafale (E12)', () {
    test('même cadre : masque appliqué en pose longue', () async {
      final a = atelier([flux(40, 30), flux(40, 30)]);
      expect(await a.cadreRafaleDifferent(), isFalse);
      await a.apercu(parametres(images: 2, rayon: 0.025));
      expect(detourages, 1);
    });

    test('16:9 contre 4:3 : pas de masque en pose longue', () async {
      final a = atelier([flux(64, 36), flux(64, 36)]);
      expect(await a.cadreRafaleDifferent(), isTrue);
      await a.apercu(parametres(images: 2, rayon: 0.025));
      expect(detourages, 0);
      // Sans pose longue, la photo garde son flou.
      await a.apercu(parametres(rayon: 0.025));
      expect(detourages, 1);
    });

    test('sans rafale : pas de différence', () async {
      expect(await atelier(const []).cadreRafaleDifferent(), isFalse);
    });
  });

  test('pleine définition : photo, ou moyenne de la rafale', () async {
    final a = atelier([flux(40, 30), flux(40, 30)]);
    final seule = img.decodeJpg(await a.pleineDefinition(parametres()))!;
    expect((seule.width, seule.height), (40, 30));
    final pose = img.decodeJpg(
      await a.pleineDefinition(parametres(images: 2)),
    )!;
    expect(pose.width * pose.height, 40 * 30);
  });

  test('codes d’erreur du paquet camera', () {
    for (final code in [
      'CameraAccessDenied',
      'CameraAccessDeniedWithoutPrompt',
      'CameraAccessRestricted',
    ]) {
      expect(PriseDeVueCamera.etatPourErreur(code), EtatPriseDeVue.refusee);
    }
    expect(PriseDeVueCamera.etatPourErreur('autre'), EtatPriseDeVue.erreur);
  });
}
