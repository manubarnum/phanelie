// Tests de l'outil 13 — La compression JPEG. Les écarts sont mesurés sur les
// vrais fichiers intégrés à l'appli.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/compression_jpeg.dart';
import 'package:phanelie/calcul/image_lineaire.dart';
import 'package:phanelie/calcul/raw.dart';

const _base = 'assets/images/compression/outil13-faucon-wp-7416a2af01';
const _original = '$_base.png';
const _jpeg = {
  NiveauCompression.legere: '$_base-sombre-legere.jpg',
  NiveauCompression.moyenne: '$_base-sombre-moyenne.jpg',
  NiveauCompression.forte: '$_base-sombre-forte.jpg',
};

/// Fichier décodé, en linéaire.
Future<ImageLineaire> lire(String chemin) async {
  final codec = await ui.instantiateImageCodec(File(chemin).readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  final octets = await image.toByteData();
  final lineaire = lineariserRgba8(
    octets!.buffer.asUint8List(),
    image.width,
    image.height,
  );
  image.dispose();
  codec.dispose();
  return lineaire;
}

/// Écart moyen entre deux images, telles qu'affichées (0 à 1).
double ecartMoyen(ImageLineaire a, ImageLineaire b) {
  final x = versRgba8(appliquerGamma(a));
  final y = versRgba8(appliquerGamma(b));
  var somme = 0;
  for (var i = 0; i < x.length; i++) {
    somme += (x[i] - y[i]).abs(); // l'alpha est le même : écart nul
  }
  return somme / (a.donnees.length * 255);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ImageLineaire scene;
  final jpeg = <NiveauCompression, ImageLineaire>{};
  setUpAll(() async {
    scene = await lire(_original);
    for (final MapEntry(:key, :value) in _jpeg.entries) {
      jpeg[key] = await lire(value);
    }
  });

  test('images : 160 × 160 px, poids d’origine (jamais recompressées)', () {
    const poids = {
      _original: 37229,
      '$_base-sombre-legere.jpg': 5291,
      '$_base-sombre-moyenne.jpg': 2058,
      '$_base-sombre-forte.jpg': 1432,
    };
    for (final MapEntry(:key, :value) in poids.entries) {
      expect(File(key).lengthSync(), value, reason: key);
    }
    for (final image in [scene, ...jpeg.values]) {
      expect((image.largeur, image.hauteur), (160, 160));
    }
  });

  test('RAW sans correction : la scène divisée par 16', () {
    expect(tiersPriseSombre, -12);
    final vue = vueRaw(scene, 0);
    for (var i = 0; i < scene.donnees.length; i++) {
      expect(vue.donnees[i], closeTo(scene.donnees[i] / 16, 0.002 / 16));
    }
  });

  test('RAW éclairci de 4 IL : la scène d’origine', () {
    final vue = vueRaw(scene, 12);
    for (var i = 0; i < scene.donnees.length; i++) {
      expect(vue.donnees[i], closeTo(scene.donnees[i], 0.002));
    }
  });

  test('JPEG : seule la correction s’ajoute, le fichier est déjà sombre', () {
    final fichier = ImageLineaire(
      largeur: 1,
      hauteur: 1,
      donnees: Float32List.fromList([0.01, 0.02, 0.05]),
    );
    expect(vueJpeg(fichier, 0).donnees, fichier.donnees);
    final vue = vueJpeg(fichier, 12).donnees;
    expect(vue[0], closeTo(0.16, 1e-6));
    expect(vue[2], closeTo(0.8, 1e-6));
  });

  test('plus la compression est forte, plus le JPEG éclairci s’écarte du '
      'RAW', () {
    final raw = vueRaw(scene, 12);
    final ecarts = {
      for (final n in NiveauCompression.values)
        n: ecartMoyen(vueJpeg(jpeg[n]!, 12), raw),
    };
    printOnFailure('$ecarts');
    expect(ecarts[NiveauCompression.legere], greaterThan(0));
    expect(
      ecarts[NiveauCompression.moyenne],
      greaterThan(ecarts[NiveauCompression.legere]!),
    );
    expect(
      ecarts[NiveauCompression.forte],
      greaterThan(ecarts[NiveauCompression.moyenne]!),
    );
  });
}
