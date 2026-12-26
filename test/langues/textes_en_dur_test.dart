// Aucun texte à l'écran ne doit rester dans le code : il ne serait pas
// traduit. Les textes vont dans `lib/langues/app_fr.arb`, ceux des fiches et du
// parcours dans `assets/donnees/*_fr.json`.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'chaines_dart.dart';

/// Appels dont le texte s'adresse au développeur, jamais à l'utilisateur.
const _pourLeDeveloppeur = {
  'assert',
  'debugPrint',
  'erreurs.add',
  'controler',
  'ArgumentError',
  'ArgumentError.value',
  'Exception',
  'FormatException',
  'RangeError.range',
  'RangeError.value',
  'StateError',
  'UnsupportedError',
};

/// Fichiers sans texte affiché, malgré les apparences.
const _exclus = {
  // Page de démonstration, en mode debug seulement.
  'lib/app/demo_composants.dart',
  // Règles de typographie : apostrophe, guillemets.
  'lib/commun/typographie.dart',
  // Noms des polices.
  'lib/theme/styles.dart',
};

/// Textes à ne pas traduire.
const _invariables = {
  'Phanélie',
  // Bouton du mode debug.
  'Composants (debug)',
  // Nom d'une police, dans la page « Licences ».
  '… (Noto Sans Math)',
  // Message de ML Kit, à reconnaître tel quel.
  'Waiting for the subject segmentation optional module',
  // `ObjectifTelephone.toString`, pour le débogage.
  'ObjectifTelephone(…, …, … mm, ',
  '… × … mm ≈ … mm éq.)',
};

/// Unités, écrites de la même façon dans toutes les langues.
final _unites = RegExp(r'(?<=^|[…\d\s])(?:mm|cm|km|s|K|px|ISO|ND)(?=$|[\s…])');

final _accent = RegExp('[À-ÖØ-öø-ÿŒœ’«»]');
final _motAvecEspace = RegExp(r'[A-Za-z]{2,}\s|\s[A-Za-z]{2,}');
final _motSeul = RegExp(r'^[A-Z][a-z]+[\s.:!?…]*$');

/// Vrai si [texte] ressemble à un texte affiché : un accent, un mot et une
/// espace, ou un seul mot avec une capitale (« Annuler »).
bool sembleAffiche(String texte) {
  final t = texte.replaceAll(_unites, '');
  return _accent.hasMatch(t) ||
      _motAvecEspace.hasMatch(t) ||
      _motSeul.hasMatch(t);
}

/// Textes affichés trouvés dans [source].
List<ChaineDart> textesEnDur(String source) => [
  for (final c in chainesDart(source))
    if (sembleAffiche(c.texte) &&
        !_invariables.contains(c.texte) &&
        !c.autour.any(_pourLeDeveloppeur.contains) &&
        c.autour.lastOrNull != 'auteur')
      c,
];

void main() {
  test('le contrôle repère un texte affiché, et lui seul', () {
    List<String> trouves(String code) => [
      for (final c in textesEnDur(code)) c.texte,
    ];
    expect(trouves("Text('Annuler')"), ['Annuler']);
    expect(trouves("Text('Voir la fiche')"), ['Voir la fiche']);
    expect(trouves("Text(ok ? t.annuler : 'à venir')"), ['à venir']);
    expect(trouves(r"Text('$n sur ${f('au bord')}')"), ['au bord', '… sur …']);
    expect(trouves(r"Text('$n\u00A0minutes')"), ['…\u00A0minutes']);
    expect(trouves("throw FormatException('Texte attendu')"), isEmpty);
    expect(trouves("assert(a > 0, 'doit être > 0')"), isEmpty);
    expect(trouves("Photo(auteur: 'Jean Dupont')"), isEmpty);
    expect(trouves("// Text('Annuler')\nimport 'Annuler';"), isEmpty);
    expect(trouves(r"Text('$n\u00A0mm · ISO $i')"), isEmpty);
    expect(trouves("j['ouverture']"), isEmpty);
  });

  test('aucun texte affiché dans le code', () {
    final fautes = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !f.path.contains('genere') &&
            !_exclus.contains(f.path.replaceAll(r'\', '/')))
          for (final c in textesEnDur(f.readAsStringSync()))
            '${f.path}:${c.ligne} « ${c.texte} » ${c.autour}',
    ];
    expect(fautes, isEmpty, reason: fautes.join('\n'));
  });
}
