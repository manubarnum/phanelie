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

void main() {
  // Fiches et outils : toutes les photos intégrées.
  final toutes = photosIntegrees;

  test('chaque fiche a sa photo, sauf le portrait (à venir)', () {
    for (final id in FicheSujetId.values) {
      expect(
        photosFiches[id] ?? const [],
        id == FicheSujetId.portrait ? isEmpty : isNotEmpty,
        reason: id.name,
      );
    }
    expect(photosFiches[FicheSujetId.filePoseLongue], hasLength(1));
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
      expect(licence, contains('| ${p.fichier} | ${p.auteur} | ${p.page} |'));
      expect(p.page, startsWith('https://wordpress.org/photos/photo/'));
      expect(p.description, isNot(contains('  ')));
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
    expect(texte, contains('CC0'));
    for (final p in toutes) {
      expect(texte, contains('${p.auteur} — ${p.page}'));
    }
  });

  testWidgets('la fiche montre ses photos : description puis crédit', (
    tester,
  ) async {
    final f = fiches.firstWhere((f) => f.id == FicheSujetId.filePoseLongue);
    await tester.pumpWidget(
      MaterialApp(
        theme: themes['jour'],
        home: EcranFicheSujet(fiche: f, fiches: fiches),
      ),
    );
    for (final p in photosFiches[f.id]!) {
      expect(
        find.bySemanticsLabel('${p.description}\n${p.credit}'),
        findsOneWidget,
      );
      expect(find.text(p.credit), findsOneWidget);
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
        MaterialApp(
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
