import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/compression_jpeg.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/outils/compression_jpeg/images_compression_jpeg.dart';
import 'package:phanelie/outils/compression_jpeg/textes_compression_jpeg.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

void main() {
  test('la légende guide pas à pas', () {
    expect(correctionMax, 12);
    expect(detailCorrection(textes), 'Jusqu’au bout$ins: +4${ins}IL');
    expect(legendeCompression(0), contains('beaucoup trop sombre'));
    expect(legendeCompression(1), 'Continuez jusqu’au bout du curseur.');
    expect(legendeCompression(11), legendeCompression(1));
    expect(legendeCompression(12), contains('Comparez RAW et JPEG (2)'));
  });

  test('résultat : éclaircir d’abord, puis un texte par compression', () {
    for (final n in NiveauCompression.values) {
      expect(resultatCompression(n, 11), 'Éclaircissez d’abord la photo (1).');
    }
    expect(
      resultatCompression(NiveauCompression.legere, 12),
      startsWith('Presque comme le RAW.'),
    );
    expect(
      resultatCompression(NiveauCompression.moyenne, 12),
      contains('fausses couleurs'),
    );
    expect(
      resultatCompression(NiveauCompression.forte, 12),
      contains('L’œil a perdu ses couleurs'),
    );
  });

  test('poids annoncés : ceux des fichiers', () {
    for (final n in NiveauCompression.values) {
      final ko = File(cheminJpeg(n)).lengthSync() / 1000;
      expect(
        poidsExtrait,
        contains(
          '${formaterDecimal(ko, decimales: 1)}${ins}Ko '
          '(${nomNiveau(n).toLowerCase()})',
        ),
      );
    }
  });

  test('typographie : espaces insécables et apostrophes', () {
    for (final t in [
      titrePourquoi,
      detailCorrection(textes),
      consigneComparer,
      poidsExtrait,
      explicationCompression,
      descriptionExtrait,
      for (final c in [0, 1, 12]) ...[
        legendeCompression(c),
        for (final n in NiveauCompression.values) resultatCompression(n, c),
      ],
    ]) {
      expect(t, isNot(matches(RegExp(" [:;?!]|'"))), reason: t);
    }
  });
}
