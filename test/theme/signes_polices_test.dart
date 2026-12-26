import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Signes d'un fichier de police (table `cmap`, format 4 : U+0000 à U+FFFF).
Set<int> signesDe(String fichier) {
  final d = ByteData.sublistView(File(fichier).readAsBytesSync());
  int u16(int i) => d.getUint16(i);
  final cmap = [
    for (var i = 0; i < u16(4); i++)
      if (d.getUint32(12 + 16 * i) == 0x636D6170) d.getUint32(12 + 16 * i + 8),
  ].single;
  final signes = <int>{};
  for (var i = 0; i < u16(cmap + 2); i++) {
    final t = cmap + d.getUint32(cmap + 4 + 8 * i + 4);
    if (u16(t) != 4) continue;
    final n = u16(t + 6) ~/ 2;
    for (var s = 0; s < n; s++) {
      final fin = u16(t + 14 + 2 * s);
      final debut = u16(t + 16 + 2 * n + 2 * s);
      for (var c = debut; c <= fin && c != 0xFFFF; c++) {
        signes.add(c);
      }
    }
  }
  return signes;
}

/// Signes hors ASCII des textes de l'appli : code Dart sans ses commentaires,
/// et données JSON.
Map<int, String> signesEmployes() {
  final commentaire = RegExp(r'^\s*//.*$|\s// .*$', multiLine: true);
  final echappe = RegExp(r'\\u\{?([0-9A-Fa-f]{4})\}?');
  final signes = <int, String>{};
  for (final f in [
    ...Directory('lib').listSync(recursive: true),
    ...Directory('assets/donnees').listSync(),
  ].whereType<File>()) {
    // Lettres tapées dans une recherche, jamais affichées par l'appli.
    if (f.path == 'lib/calcul/plier.dart') continue;
    final texte = f
        .readAsStringSync()
        .replaceAll(f.path.endsWith('.dart') ? commentaire : '\u0000', '')
        .replaceAllMapped(
          echappe,
          (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)),
        );
    for (final c in texte.runes) {
      if (c > 0x7E) signes.putIfAbsent(c, () => f.path);
    }
  }
  return signes;
}

void main() {
  // Un signe absent s'afficherait en carré dans la version web, et y ferait
  // chercher une police sur le réseau.
  test('chaque signe des textes est dans la police des textes ou dans celle '
      'des symboles', () {
    final textes = signesDe('assets/fonts/AtkinsonHyperlegibleNext.ttf');
    final symboles = signesDe('assets/fonts/PhanelieSymboles.ttf');
    expect(textes, containsAll('aé’«'.runes));
    expect(symboles, {0x202F, 0x2033, 0x2060, 0x2192, 0x2194});
    final employes = signesEmployes();
    expect(employes.keys, containsAll(symboles));
    final absents = {
      for (final MapEntry(key: c, value: fichier) in employes.entries)
        if (!textes.contains(c) && !symboles.contains(c))
          'U+${c.toRadixString(16).toUpperCase()}': fichier,
    };
    expect(absents, isEmpty, reason: 'Voir design/polices/symboles.py');
  });
}
