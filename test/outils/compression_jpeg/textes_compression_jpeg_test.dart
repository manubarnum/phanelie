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
    expect(legendeCompression(textes, 0), contains('beaucoup trop sombre'));
    expect(
      legendeCompression(textes, 1),
      'Continuez jusqu’au bout du curseur.',
    );
    expect(legendeCompression(textes, 11), legendeCompression(textes, 1));
    expect(
      legendeCompression(textes, 12),
      contains('Comparez RAW et JPEG (2)'),
    );
  });

  test('résultat : éclaircir d’abord, puis un texte par compression', () {
    for (final n in NiveauCompression.values) {
      expect(
        resultatCompression(textes, n, 11),
        'Éclaircissez d’abord la photo (1).',
      );
    }
    expect(
      resultatCompression(textes, NiveauCompression.legere, 12),
      startsWith('Presque comme le RAW.'),
    );
    expect(
      resultatCompression(textes, NiveauCompression.moyenne, 12),
      contains('fausses couleurs'),
    );
    expect(
      resultatCompression(textes, NiveauCompression.forte, 12),
      contains('L’œil a perdu ses couleurs'),
    );
  });

  test('poids annoncés : ceux des fichiers', () {
    for (final n in NiveauCompression.values) {
      final ko = File(cheminJpeg(n)).lengthSync() / 1000;
      expect(
        textes.jpegPoids,
        contains(
          '${formaterDecimal(ko, decimales: 1)}${ins}Ko '
          '(${nomNiveau(textes, n).toLowerCase()})',
        ),
      );
    }
  });

  test('typographie : espaces insécables et apostrophes', () {
    for (final t in [
      textes.jpegTitrePourquoi,
      detailCorrection(textes),
      textes.jpegConsigneComparer,
      textes.jpegPoids,
      textes.jpegExplication,
      textes.jpegDescription,
      for (final c in [0, 1, 12]) ...[
        legendeCompression(textes, c),
        for (final n in NiveauCompression.values)
          resultatCompression(textes, n, c),
      ],
    ]) {
      expect(t, isNot(matches(RegExp(" [:;?!]|'"))), reason: t);
    }
  });
}
