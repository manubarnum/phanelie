import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/logo_phanelie.dart';

import 'aide_widgets.dart';

/// Largeur et hauteur lues dans l'en-tête IHDR d'un PNG.
(int, int) taillePng(String chemin) {
  final octets = File(chemin).readAsBytesSync();
  final d = ByteData.sublistView(octets);
  expect(octets.sublist(1, 4), 'PNG'.codeUnits, reason: chemin);
  return (d.getUint32(16), d.getUint32(20));
}

String variante(String chemin, int k) {
  if (k == 1) return chemin;
  final i = chemin.lastIndexOf('/');
  return '${chemin.substring(0, i)}/$k.0x${chemin.substring(i)}';
}

void main() {
  test('logo et icône existent en 1x à 4x, aux bonnes dimensions', () {
    for (var k = 1; k <= 4; k++) {
      expect(taillePng(variante(cheminLogoPhanelie, k)), (244 * k, 64 * k));
      expect(taillePng(variante(cheminIconePhanelie, k)), (72 * k, 64 * k));
    }
  });

  test('icône Android : adaptative, monochrome et classique par densité', () {
    const res = 'android/app/src/main/res';
    const densites = {
      'mdpi': 1.0,
      'hdpi': 1.5,
      'xhdpi': 2.0,
      'xxhdpi': 3.0,
      'xxxhdpi': 4.0,
    };
    densites.forEach((nom, k) {
      final a = (108 * k).toInt(), c = (48 * k).toInt();
      expect(taillePng('$res/drawable-$nom/ic_launcher_avant_plan.png'), (
        a,
        a,
      ));
      expect(taillePng('$res/drawable-$nom/ic_launcher_monochrome.png'), (
        a,
        a,
      ));
      expect(taillePng('$res/mipmap-$nom/ic_launcher.png'), (c, c));
    });
    final xml = File('$res/mipmap-anydpi-v26/ic_launcher.xml')
        .readAsStringSync();
    expect(xml, contains('@drawable/ic_launcher_monochrome'));
  });

  testWidgets('le logo est lu « Phanélie » par TalkBack', (tester) async {
    await tester.pumpWidget(enveloppe(const LogoPhanelie()));
    expect(find.bySemanticsLabel('Phanélie'), findsOneWidget);
    expect(tester.getSize(find.byType(LogoPhanelie)).height, 64);
  });

  testWidgets('sur un écran étroit, le logo se réduit sans déborder', (
    tester,
  ) async {
    await tester.pumpWidget(
      enveloppe(const SizedBox(width: 150, child: LogoPhanelie())),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(Image)).width, lessThanOrEqualTo(150));
  });
}
