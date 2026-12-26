import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/commun/a_savoir.dart';
import 'package:phanelie/langues/textes_calcul.dart';
import 'package:phanelie/outils/mesure_lumiere/textes_mesure_lumiere.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';
const gluon = '\u2060';

/// Le message de la mesure évaluative sans correction, sauf mention contraire.
String message({
  ModeMesure mode = ModeMesure.evaluative,
  Cible cercle = Cible.fond,
  bool memorisee = false,
  int correction = 0,
  EtatSujet statue = EtatSujet.tropSombre,
  EtatSujet neige = EtatSujet.correct,
  double brulee = 0,
}) => messageMesure(
  textes,
  mode: mode,
  cercle: cercle,
  memorisee: memorisee,
  correction: correction,
  statue: statue,
  neige: neige,
  brulee: brulee,
);

void main() {
  test('message : ce qui est mesuré', () {
    for (final (texte, attendu) in [
      (
        message(),
        'L’appareil cherche un compromis entre la neige et la statue. ',
      ),
      (
        message(mode: ModeMesure.ponderee),
        'Le grand cercle est surtout sur la neige. ',
      ),
      (
        message(mode: ModeMesure.spot),
        'Le cercle est sur la neige$ins: l’appareil la rend en gris moyen. ',
      ),
      (
        message(mode: ModeMesure.spot, cercle: Cible.sujet),
        'Le cercle est sur la statue$ins: l’appareil la rend en gris moyen. ',
      ),
      (
        message(mode: ModeMesure.spot, cercle: Cible.bord),
        'Le cercle est à cheval sur la statue et la neige$ins: la mesure '
            'mélange les deux. ',
      ),
      // La mémoire l'emporte sur ce que couvre le cercle.
      (
        message(mode: ModeMesure.spot, memorisee: true),
        'Exposition mémorisée sur la statue$ins: recadrer ne la change plus. ',
      ),
    ]) {
      expect(
        texte,
        '${attendu}Résultat$ins: la statue est trop sombre et la neige est '
        'grise.',
      );
    }
  });

  test('message : la correction, puis le résultat', () {
    String fin(String texte) => texte.substring(texte.indexOf('Résultat'));
    expect(
      message(correction: 4),
      contains('statue. La correction éclaircit ensuite de 1${ins}IL${ins}1/3'),
    );
    expect(
      message(correction: -2),
      contains('statue. La correction assombrit ensuite de 2/3${ins}IL. Rés'),
    );
    for (final (texte, attendu) in [
      (
        message(statue: EtatSujet.correct, neige: EtatSujet.tropClair),
        'bien exposée.',
      ),
      (message(neige: EtatSujet.tropClair), 'trop sombre.'),
      (
        message(neige: EtatSujet.tropSombre),
        'trop sombre et la neige est gris foncé.',
      ),
      // Quelques pixels isolés ne comptent pas.
      (
        message(
          statue: EtatSujet.correct,
          neige: EtatSujet.tropClair,
          brulee: 0.005,
        ),
        'bien exposée.',
      ),
      (
        message(statue: EtatSujet.correct, brulee: 0.14),
        'bien exposée, mais la neige est brûlée par endroits.',
      ),
      (
        message(statue: EtatSujet.correct, brulee: 0.76),
        'bien exposée, mais la neige est brûlée.',
      ),
      (
        message(statue: EtatSujet.tropClair, brulee: 0.76),
        'trop claire et la neige est brûlée.',
      ),
    ]) {
      expect(fin(texte), 'Résultat$ins: la statue est $attendu');
    }
  });

  test('aide : le geste suivant pendant la visée, sinon la netteté', () {
    String aide(Cible point, {bool vise = false, bool memorisee = false}) =>
        aideMesure(textes, point: point, vise: vise, memorisee: memorisee);
    expect(aide(Cible.fond, vise: true), startsWith('Mémorisez l’exposition'));
    expect(
      aide(Cible.fond, vise: true, memorisee: true),
      startsWith('Vous pouvez revenir au cadrage'),
    );
    for (final (point, attendu) in [
      (Cible.sujet, 'sur la statue.'),
      (Cible.bord, 'au bord de la statue$ins: il peut se faire sur la neige.'),
      (Cible.fond, 'sur la neige$ins: la statue serait floue.'),
    ]) {
      for (final memorisee in [true, false]) {
        expect(
          aide(point, memorisee: memorisee),
          'Netteté$ins: quelle que soit la mesure, le point est $attendu '
          'Touchez la photo pour le déplacer.',
        );
      }
    }
  });

  test('évaluative : dite « approximation »', () {
    expect(
      legendeMesure(textes, ModeMesure.evaluative),
      contains('Approximation$ins: chaque marque a sa méthode.'),
    );
    expect(
      aSavoirDecouverte(textes)
          .firstWhere((p) => p.titre.startsWith('Évaluative'))
          .texte,
      contains('approximation'),
    );
  });

  test('viseur, pour TalkBack', () {
    expect(
      valeurViseur(textes, 3, Cible.sujet),
      'Collimateur gauche$ins: la statue',
    );
    expect(
      valeurViseur(textes, 6, Cible.bord),
      'Collimateur ${nomCollimateur(textes, 6)}$ins: le bord de la statue',
    );
    expect(
      valeurViseur(textes, 4, Cible.fond),
      'Collimateur centre$ins: la neige',
    );
  });

  test('jauge, réglage en A / Av, parts brûlée et bouchée', () {
    expect(
      libelleCorrection(textes, 0),
      'Dans le viseur$ins: aucune correction',
    );
    expect(
      libelleCorrection(textes, -4),
      'Dans le viseur$ins: correction de −1${ins}IL${ins}1/3',
    );
    const debut =
        'En A / Av, à f/${gluon}8 et ISO${ins}100, l’appareil règle la '
        'vitesse$ins: ';
    final depart = expositionDeDepart.vitesse;
    expect(effetEnAv(textes, depart), '${debut}1/125${ins}s.');
    expect(effetEnAv(textes, depart + 3), '${debut}1/125 → 1/60${ins}s.');
    expect(
      libelleParts(textes, 0.141, 0),
      'Brûlé$ins: 14$ins% · Bouché$ins: 0$ins%',
    );
    expect(
      libelleParts(textes, 0.0001, 0.009),
      'Brûlé$ins: moins de 1$ins% · Bouché$ins: moins de 1$ins%',
    );
    expect(
      libelleParts(textes, 0.01, 1),
      'Brûlé$ins: 1$ins% · Bouché$ins: 100$ins%',
    );
  });

  test('« la mesure de l’appareil », jamais « posemètre »', () {
    final tous = [
      textes.mesIntroMiCourse,
      textes.mesIntro,
      textes.mesConsigneMemoriser,
      textes.mesLegendeParts,
      for (final m in ModeMesure.values) legendeMesure(textes, m),
      for (final p in aSavoirDecouverte(textes)) '${p.titre}${p.texte}',
      for (final l in voirAussiMesure(textes)) '${texteVoirAussi(textes, l)}.',
    ];
    for (final t in tous) {
      expect(t.toLowerCase(), isNot(contains('posem')), reason: t);
      expect(t, isNot(contains("'")), reason: t);
      expect(t, isNot(contains('  ')), reason: t);
      expect(t, endsWith('.'), reason: t);
    }
  });
}
