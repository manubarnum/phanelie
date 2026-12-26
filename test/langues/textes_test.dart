import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Les textes du français, sans les notes pour le traducteur (`@…`).
Map<String, String> textesFrancais() {
  final arb = jsonDecode(File('lib/langues/app_fr.arb').readAsStringSync());
  return {
    for (final MapEntry(:key, :value) in (arb as Map<String, dynamic>).entries)
      if (!key.startsWith('@')) key: value as String,
  };
}

void main() {
  test('français : apostrophes courbes et espaces insécables', () {
    final textes = textesFrancais();
    expect(textes, isNotEmpty);
    // Une espace ordinaire, ou aucune, devant une ponctuation double ou à
    // l'intérieur des guillemets. « https:// » et « 1:10 » n'en sont pas.
    final oubli = RegExp(r'[^\u00a0\u202f?!][:;?!»](?!//|\d)|«[^\u00a0\u202f]');
    for (final MapEntry(:key, :value) in textes.entries) {
      expect(value, isNot(contains("'")), reason: key);
      expect(oubli.hasMatch(value), isFalse, reason: '$key : $value');
    }
  });

  test('espaces insécables écrites en clair dans le fichier', () {
    // Invisibles dans un éditeur, elles s'y perdraient : `\u00a0`.
    final arb = File('lib/langues/app_fr.arb').readAsStringSync();
    expect(arb, isNot(matches(RegExp('[\u00a0\u202f]'))));
  });
}
