import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/editeur.dart';
import 'package:phanelie/langues/genere/textes.dart';
import 'package:phanelie/langues/langues_proposees.dart';

import 'chaines_dart.dart';
import 'langue_fictive.dart';

final _motLong = RegExp(r'[^\s\u00A0\u202F\-/·]+');

/// Textes coupés à l'écran : lignes retirées, mot partagé entre deux lignes,
/// texte plus grand que sa place.
List<String> textesCoupes(WidgetTester tester) {
  final r = <String>[];
  void voir(RenderObject o) {
    if (o is RenderParagraph && o.hasSize) {
      final t = o.text.toPlainText();
      void noter(String quoi) => r.add('$quoi : « $t »');
      if (o.didExceedMaxLines) noter('lignes retirées');
      if (o.textSize.width > o.size.width + 0.5 ||
          o.textSize.height > o.size.height + 0.5) {
        noter('sort de sa place');
      }
      for (final m in _motLong.allMatches(t)) {
        final lignes = {
          for (final b in o.getBoxesForSelection(
            TextSelection(baseOffset: m.start, extentOffset: m.end),
          ))
            b.top.round(),
        };
        // Deux styles dans un mot donnent des hauteurs proches.
        if (lignes.length > 1 &&
            lignes.reduce((a, b) => a > b ? a : b) -
                    lignes.reduce((a, b) => a < b ? a : b) >
                8) {
          noter('mot coupé (${m[0]})');
        }
      }
    }
    o.visitChildren(voir);
  }

  voir(tester.binding.renderViews.first);
  return r;
}

/// Textes à l'écran ou lus par TalkBack, hors des repères de la langue
/// fictive : jamais passés par les fichiers de textes.
Set<String> textesSansRepere(WidgetTester tester) {
  final r = <String>{};
  void noter(String t) {
    final reste = horsReperes(t).replaceAll('Phanélie', '');
    if (sembleAffiche(reste)) r.add(t);
  }

  void voir(RenderObject o) {
    if (o is RenderParagraph) noter(o.text.toPlainText());
    o.visitChildren(voir);
  }

  voir(tester.binding.renderViews.first);
  bool lire(SemanticsNode n) {
    final d = n.getSemanticsData();
    [
      d.label,
      d.value,
      d.increasedValue,
      d.decreasedValue,
      d.hint,
      d.tooltip,
    ].forEach(noter);
    n.visitChildren(lire);
    return true;
  }

  final racine =
      tester.binding.renderViews.first.owner?.semanticsOwner?.rootSemanticsNode;
  if (racine != null) lire(racine);
  return r;
}

/// Exécute [action] et renvoie les débordements signalés par Flutter, avec le
/// fichier du widget en cause.
Future<List<String>> debordements(Future<void> Function() action) async {
  final r = <String>[];
  final avant = FlutterError.onError;
  FlutterError.onError = (d) {
    final t = d.toString();
    if (!t.contains('overflowed')) return avant?.call(d);
    final ou = RegExp(r'(\w+):\S*/(lib/\S+?):(\d+):').firstMatch(t);
    r.add(
      '${d.exceptionAsString().split('\n').first} '
      '${ou == null ? '' : '${ou[1]} ${ou[2]}:${ou[3]}'}',
    );
  };
  try {
    await action();
  } finally {
    FlutterError.onError = avant;
  }
  return r;
}

/// Textes sans repère, et pourquoi c'est normal.
final _admis = [
  // Choix de la langue : chacune est écrite dans sa langue.
  for (final l in languesTraduites)
    RegExp('^${lookupTextes(localeDe(l)).langueNom}\$'),
  // Accueil : outil de développement, absent de l'appli publiée.
  RegExp(r'^Composants \(debug\)$'),
  // Page « Licences » : textes de Flutter, qui a ses propres traductions,
  // source des villes, et crédits, écrits dans la langue de l'appli sans `BuildContext`.
  RegExp(
    r'^(Licences|Phanélie|GeoNames|Powered by Flutter|\d+ licences?|Photos d’illustration|Image de synthèse)$',
  ),
  // Repère de la comparaison : une part et un sigle, puis le texte traduit.
  RegExp(r'^\d+ % (RAW|JPEG)$'),
  RegExp(r'^RAW / JPEG : \['),
  // Nom d'une fenêtre pour TalkBack : texte de Flutter.
  RegExp(r'^(Alerte|Benachrichtigung)$'),
  // Fin de la politique de confidentialité : un nom propre et une adresse.
  RegExp(
    '^${RegExp.escape(nomEditeur)} : ${RegExp.escape(adresseContact)}\\.\$',
  ),
  // Commune du lieu par défaut.
  RegExp(r'^(Gournay-en-Bray|76220 · Seine-Maritime)$'),
];

/// Vrai pour un texte de [_admis].
bool sansRepereAdmis(String texte) => texte
    .replaceAll(RegExp('[\u00a0\u202f]'), ' ')
    .split('\n')
    .every((ligne) => _admis.any((a) => a.hasMatch(ligne)));
