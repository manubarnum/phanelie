import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/fiches/mise_en_valeur.dart';

String texteSeul(List<InlineSpan> s) => TextSpan(children: s).toPlainText();

void main() {
  test('« **gras** » : astérisques retirés, mot en gras', () {
    final s = misEnValeur('capteur **vertical**');
    expect(texteSeul(s), 'capteur vertical');
    expect(s, hasLength(2));
    expect((s[1] as TextSpan).style?.fontWeight, FontWeight.w600);
  });

  test('« *italique* », deux fois dans la phrase', () {
    final s = misEnValeur(
      'évite le flou de *bougé du photographe*, pas le flou du *sujet*.',
    );
    expect(
      texteSeul(s),
      'évite le flou de bougé du photographe, pas le flou du sujet.',
    );
    final italiques = s
        .whereType<TextSpan>()
        .where((t) => t.style?.fontStyle == FontStyle.italic)
        .map((t) => t.text);
    expect(italiques, ['bougé du photographe', 'sujet']);
  });

  test('texte sans marque : inchangé', () {
    expect(texteSeul(misEnValeur('f/8 à 2 m')), 'f/8 à 2 m');
    expect(misEnValeur(''), isEmpty);
  });
}
