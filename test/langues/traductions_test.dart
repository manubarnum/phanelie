import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/commun/lecture_donnees.dart';
import 'package:phanelie/langues/langues_proposees.dart';

import '../commun/donnees_reelles.dart';

/// Les textes d'un fichier, à plat : « fiches/portrait/titre » → « Portrait ».
Map<String, String> _aPlat(Object? o, [String ou = '']) => switch (o) {
  String() => {ou: o},
  Map() => {
    for (final MapEntry(:key, :value) in o.entries)
      if (!'$key'.startsWith('@')) ..._aPlat(value, '$ou/$key'),
  },
  List() => {for (final (i, e) in o.indexed) ..._aPlat(e, '$ou/$i')},
  _ => const {},
};

Map<String, String> _lire(String chemin) =>
    _aPlat(jsonDecode(File(chemin).readAsStringSync()));

/// Les textes de l'interface.
Map<String, String> _interface(Langue l) =>
    _lire('lib/langues/app_${l.name}.arb');

Map<String, String> _donnees(Langue l) => {
  ..._lire(cheminTextes('fiches_sujets', l)),
  ..._lire(cheminTextes('parcours', l)),
};

/// Messages à choix : leurs mots font partie de la syntaxe.
final _aChoix = RegExp(r'\{\w+, (?:plural|select),');
final _variable = RegExp(r'\{(\w+)\}');
final _mots = RegExp('[a-zà-ÿ]{2,}');
final _nombre = RegExp(r'\d+(?:\.\d+)?');

Set<String> _variables(String t) => {
  for (final m in _variable.allMatches(t)) m[1]!,
};

/// Nombres d'un texte, sans la mise en forme de leur langue.
List<String> _nombres(String t, Langue l) {
  final nu = t
      .replaceAllMapped(RegExp(r'(\d)[ \u202f](?=\d{3}(?!\d))'), (m) => m[1]!)
      .replaceAllMapped(
        RegExp('(\\d)${RegExp.escape(l.milliers)}(?=\\d{3}(?!\\d))'),
        (m) => m[1]!,
      )
      .replaceAllMapped(RegExp(r'(\d),(?=\d)'), (m) => '${m[1]}.');
  return [for (final m in _nombre.allMatches(nu)) m[0]!]..sort();
}

void main() {
  final fr = _interface(Langue.fr);
  final donneesFr = _donnees(Langue.fr);

  for (final l in languesTraduites.where((l) => l != Langue.fr)) {
    group(l.name, () {
      final textes = _interface(l);
      final donnees = _donnees(l);
      final paires = [
        for (final cle in fr.keys)
          if (textes[cle] case final t?) (cle, fr[cle]!, t),
        for (final cle in donneesFr.keys)
          if (donnees[cle] case final t?) (cle, donneesFr[cle]!, t),
      ];

      test('aucun texte manquant ni en trop', () {
        // Sans ce test, un texte manquant s'afficherait en français.
        expect(textes.keys, unorderedEquals(fr.keys));
        expect(donnees.keys, unorderedEquals(donneesFr.keys));
        // Structure et réglages : la lecture refuse ce qui diffère.
        expect(fichesReelles(langue: l), isNotEmpty);
        expect(etapesReelles(langue: l), isNotEmpty);
      });

      test('mêmes variables, mêmes nombres, mêmes marques', () {
        for (final (cle, f, t) in paires) {
          if (_aChoix.hasMatch(f)) continue;
          expect(_variables(t), _variables(f), reason: cle);
          expect(_nombres(t, l), _nombres(f, Langue.fr), reason: '$cle : $t');
          for (final marque in ['**', '→', '\n']) {
            expect(
              marque.allMatches(t).length,
              marque.allMatches(f).length,
              reason: '$cle : « $marque »',
            );
          }
          // « : texte » suit un titre en gras.
          if (f.startsWith(':')) expect(t, startsWith(':'), reason: cle);
          expect(t.isEmpty, f.isEmpty, reason: cle);
        }
      });

      test('rien n’est resté en français, ni écrit à la française', () {
        for (final (cle, f, t) in paires) {
          if (_aChoix.hasMatch(f)) continue;
          // Un ou deux mots peuvent être les mêmes : « Portrait », « Photo ».
          if (_mots.allMatches(f.replaceAll(_variable, '')).length > 3) {
            expect(t, isNot(f), reason: cle);
          }
          expect(t, isNot(contains(RegExp(r'\bIL\b'))), reason: '$cle : $t');
          if (!l.ponctuationEspacee) {
            expect(
              t,
              isNot(contains(RegExp(r'[ \u00a0\u202f][:;?!](?:\s|$)'))),
              reason: '$cle : $t',
            );
          }
        }
        for (final MapEntry(:key, :value) in textes.entries) {
          expect(value, isNot(contains("'")), reason: key);
        }
        final arb = File('lib/langues/app_${l.name}.arb').readAsStringSync();
        expect(arb, isNot(matches(RegExp('[\u00a0\u202f]'))));
      });

      test('un nom cité entre guillemets est celui de l’écran', () {
        // « Y faire le point », « Limite atteinte », « ampoule »… : si le
        // français cite un texte de l'appli, la traduction cite le sien.
        final noms = <String, Set<String>>{};
        for (final (_, f, t) in paires) {
          if (f.length < 60) {
            (noms[f.toLowerCase()] ??= {}).add(t.toLowerCase());
          }
        }
        final cite = RegExp('«[ \u00a0](.*?)[ \u00a0]»');
        for (final (cle, f, t) in paires) {
          for (final m in cite.allMatches(f)) {
            final attendus = noms[m[1]!.toLowerCase()];
            if (attendus == null) continue;
            expect(
              attendus.any(t.toLowerCase().contains),
              isTrue,
              reason: '$cle : $attendus dans « $t »',
            );
          }
        }
      });

      test('quiz : aucune proposition en double', () {
        for (final e in etapesReelles(langue: l)) {
          for (final q in e.quiz) {
            for (final choix in [
              q.choix,
              q.choixTelephone ?? const <String>[],
            ]) {
              expect(choix.toSet(), hasLength(choix.length), reason: q.enonce);
            }
          }
        }
      });
    });
  }
}
