import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/licences.dart';
import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/commun/photo_illustration.dart';
import 'package:phanelie/fiches/ecran_fiche_sujet.dart';
import 'package:phanelie/fiches/photos_fiches.dart';
import 'package:phanelie/outils/raw/extraits_raw.dart';

import '../commun/aide_widgets.dart';

final fiches = fichesDepuisJson(
  File('assets/donnees/fiches_sujets.json').readAsStringSync(),
);

/// Dimensions lues dans le marqueur SOF d'un JPEG, et présence d'EXIF.
({int largeur, int hauteur, bool exif}) lireJpeg(String chemin) {
  final o = File(chemin).readAsBytesSync();
  final d = ByteData.sublistView(o);
  expect(d.getUint16(0), 0xFFD8, reason: '$chemin n’est pas un JPEG');
  var exif = false;
  var i = 2;
  while (i < o.length) {
    final marqueur = o[i + 1];
    final longueur = d.getUint16(i + 2);
    if (marqueur == 0xE1) exif = true;
    if (marqueur >= 0xC0 && marqueur <= 0xC3) {
      return (
        largeur: d.getUint16(i + 7),
        hauteur: d.getUint16(i + 5),
        exif: exif,
      );
    }
    i += 2 + longueur;
  }
  fail('$chemin : marqueur SOF introuvable');
}

/// Début de la page d'origine d'une photo, selon sa licence. Une photo prêtée
/// n'en a pas.
const origines = {
  LicencePhoto.cc0: 'https://wordpress.org/photos/photo/',
  LicencePhoto.unsplash: 'https://unsplash.com/photos/',
};

void main() {
  // Fiches et outils : toutes les photos intégrées.
  final toutes = photosIntegrees;

  test('chaque fiche a sa photo', () {
    for (final id in FicheSujetId.values) {
      expect(photosFiches[id] ?? const [], isNotEmpty, reason: id.name);
    }
    // Le filé d'abord, puis la pose longue.
    final file = photosFiches[FicheSujetId.filePoseLongue]!;
    expect(file, hasLength(2));
    expect(file.first.fichier, startsWith('fiche-file-'));
  });

  test('fichiers : dimensions déclarées, ≤ 1 440 px, sans EXIF, légers', () {
    // Les extraits de l'outil 5 sont de petits carrés, montrés agrandis.
    final extraits = {for (final e in ExtraitRaw.values) e.photo};
    for (final p in toutes) {
      final j = lireJpeg(p.chemin);
      expect((j.largeur, j.hauteur), (p.largeur, p.hauteur), reason: p.chemin);
      expect(
        j.largeur > j.hauteur ? j.largeur : j.hauteur,
        extraits.contains(p) ? coteExtrait : 1440,
        reason: p.chemin,
      );
      expect(j.exif, isFalse, reason: '${p.chemin} contient des EXIF');
      expect(File(p.chemin).lengthSync(), lessThan(600 * 1024));
    }
  });

  test('aucune photo du dossier sans crédit, et crédits dans LICENCE.md', () {
    final fichiers = Directory(dossierPhotos)
        .listSync()
        .map((f) => f.uri.pathSegments.last)
        .toSet();
    expect(fichiers, {for (final p in toutes) p.fichier});
    final licence = File('assets/images/LICENCE.md').readAsStringSync();
    for (final p in toutes) {
      expect(
        licence,
        contains('| ${p.fichier} | ${p.auteur} | ${p.page ?? 'non publiée'} |'),
      );
      final origine = origines[p.licence];
      expect(
        p.page,
        origine == null ? isNull : startsWith(origine),
        reason: p.fichier,
      );
      expect(p.description(textes), isNot(contains('  ')));
    }
  });

  test('crédit : auteur, et licence du site d’origine', () {
    for (final p in toutes) {
      final licence = switch (p.page) {
        null => 'tous droits réservés',
        final page when page.startsWith('https://unsplash.com/') =>
          'licence Unsplash',
        _ => 'CC0',
      };
      expect(p.credit(textes), 'Photo\u00A0: ${p.auteur} ($licence)');
    }
  });

  testWidgets('les crédits des photos sont dans la page « Licences »', (
    tester,
  ) async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    declarerLicencesPhotos();
    final licences = await tester.runAsync(LicenseRegistry.licenses.toList);
    final texte = licences!
        .expand((l) => l.paragraphs)
        .map((p) => p.text)
        .join('\n');
    // Chaque photo est citée sous l'introduction de sa licence.
    final parties = texte.split(
      RegExp('Photos publiées sur Unsplash|Photos prêtées par leur auteur'),
    );
    expect(parties, hasLength(3));
    expect(parties[0], contains('CC0'));
    expect(parties[1], contains('licence Unsplash'));
    expect(parties[2], contains('tous droits réservés'));
    for (final p in toutes) {
      final citation =
          '${p.auteur} — ${p.page ?? 'fiche «\u00A0Portrait\u00A0»'}';
      for (final licence in LicencePhoto.values) {
        expect(
          parties[licence.index].contains(citation),
          licence == p.licence,
          reason: '$citation, ${licence.name}',
        );
      }
    }
  });

  testWidgets('la fiche montre ses photos : description puis crédit', (
    tester,
  ) async {
    final f = fiches.firstWhere((f) => f.id == FicheSujetId.filePoseLongue);
    await tester.pumpWidget(
      AppliTest(
        theme: themes['jour'],
        home: EcranFicheSujet(fiche: f, fiches: fiches),
      ),
    );
    for (final p in photosFiches[f.id]!) {
      expect(
        find.bySemanticsLabel('${p.description(textes)}\n${p.credit(textes)}'),
        findsOneWidget,
      );
      expect(find.text(p.credit(textes)), findsOneWidget);
    }
  });

  testWidgets('photo en hauteur : bornée à 320 dp, proportions gardées', (
    tester,
  ) async {
    final p = photosFiches[FicheSujetId.photoDeRue]!.single;
    await tester.pumpWidget(enveloppe(VuePhotoIllustration(p)));
    final taille = tester.getSize(find.byType(Image));
    expect(taille.height, 320);
    expect(taille.width, closeTo(320 * p.rapport, 0.01));
  });

  testWidgets('largeur nulle (premier layout, animation) : sans exception', (
    tester,
  ) async {
    final p = photosFiches[FicheSujetId.photoDeRue]!.single;
    await tester.pumpWidget(
      enveloppe(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 0, child: VuePhotoIllustration(p)),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(Image)).width, 0);
  });

  testWidgets('petit écran, texte ×2 : aucun débordement', (tester) async {
    petitEcran(tester);
    for (final id in photosFiches.keys) {
      final f = fiches.firstWhere((f) => f.id == id);
      await tester.pumpWidget(
        AppliTest(
          theme: themes['nuit'],
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2),
            ),
            child: EcranFicheSujet(fiche: f, fiches: fiches),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: id.name);
    }
  });
}
