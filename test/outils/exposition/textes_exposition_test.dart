import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/langues/textes_calcul.dart';
import 'package:phanelie/outils/exposition/textes_exposition.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';
const fine = '\u202F';
const moins = '\u2212';

/// Gluon après la barre de « f/8 » : pas de retour à la ligne.
const gluon = '\u2060';

void main() {
  test('noms et valeurs des réglages', () {
    expect(Reglage.values.map((r) => nomReglage(textes, r)), [
      'Ouverture',
      'Vitesse',
      'ISO',
    ]);
    expect(libelleReglage(textes, Reglage.ouverture, 12), 'f/5.6');
    expect(libelleReglage(textes, Reglage.vitesse, 15), '1/125${ins}s');
    expect(libelleReglage(textes, Reglage.iso, 12), 'ISO${ins}1${fine}600');
  });

  test('quantiteIL ignore le signe', () {
    expect(quantiteIL(textes, -4), '1${ins}IL${ins}1/3');
    expect(quantiteIL(textes, 0), '0${ins}IL');
  });

  test('ecartIL : signe typographique', () {
    expect(ecartIL(textes, 3), '+1${ins}IL');
    expect(ecartIL(textes, -2), '${moins}2/3${ins}IL');
    expect(ecartIL(textes, -4), '${moins}1${ins}IL${ins}1/3');
    expect(ecartIL(textes, 0), '0${ins}IL');
  });

  test('profondeur : faible jusqu\'à f/2.8, moyenne jusqu\'à f/8', () {
    expect(legendeProfondeur(textes, 0), 'faible');
    expect(legendeProfondeur(textes, 6), 'faible'); // f/2.8
    expect(legendeProfondeur(textes, 7), 'moyenne'); // f/3.2
    expect(legendeProfondeur(textes, 15), 'moyenne'); // f/8
    expect(legendeProfondeur(textes, 16), 'grande'); // f/9
  });

  test('mouvement : figé jusqu\'à 1/500, filé à partir de mi-traînée', () {
    expect(legendeMouvement(textes, 0), 'figé');
    expect(legendeMouvement(textes, 9), 'figé'); // 1/500
    expect(legendeMouvement(textes, 10), 'léger flou'); // 1/400
    expect(legendeMouvement(textes, 21), 'léger flou'); // 1/30 : 0,5
    expect(legendeMouvement(textes, 22), 'filé');
    expect(legendeMouvement(textes, 51), 'filé');
  });

  test('grain : faible jusqu\'à ISO 400, visible jusqu\'à ISO 3 200', () {
    expect(legendeGrain(textes, 6), 'faible'); // ISO 400
    expect(legendeGrain(textes, 7), 'visible');
    expect(legendeGrain(textes, 15), 'visible'); // ISO 3 200
    expect(legendeGrain(textes, 16), 'fort');
  });

  test('mode du reflex', () {
    expect(
      libelleModeReflex(textes, ModeReflex.prioriteOuverture),
      '≈${ins}mode A / Av (priorité ouverture)',
    );
    expect(
      libelleModeReflex(textes, ModeReflex.manuelIsoAuto),
      contains('ISO auto'),
    );
    expect(libelleModeReflex(textes, null), contains('A, S ou M'));
    for (final m in ModeExposition.values) {
      expect(aideModeReflex(textes, m), isNotEmpty);
    }
  });

  test('filtre ND : noms et pastilles', () {
    expect(libelleFiltreNd(textes, 0), 'Sans filtre');
    expect(libelleFiltreNd(textes, 9), 'ND8');
    expect(libelleFiltreNd(textes, 30), 'ND1000');
    // Espace insécable après « ND » : jamais seul en fin de ligne.
    expect(libelleFiltreNd(textes, 15), 'ND${ins}5${ins}IL');
    expect(libelleFiltreNd(textes, 10), 'ND${ins}3${ins}IL${ins}1/3');
    expect(FiltreNd.values.map((f) => nomChoixFiltreNd(textes, f)), [
      'Aucun', 'ND8', 'ND64', 'ND1000', 'Libre', //
    ]);
  });

  test('message du filtre ND (T20 : ND1000 compensé par la vitesse)', () {
    const avant = Exposition(18, 15, 0);
    final apres = compenserFiltreNd(avant, 30, Reglage.vitesse)!;
    expect(
      messageFiltreNd(textes, avant, apres),
      'Sans filtre → ND1000$ins: ${moins}10${ins}IL · donc 1/125 → 8${ins}s'
      '$ins: +10${ins}IL',
    );
    expect(
      messageFiltreNd(textes, avant, avant.copieAvec(filtreNd: 9)),
      'Sans filtre → ND8$ins: ${moins}3${ins}IL',
    );
  });

  test('référence et pas', () {
    expect(
      libelleReference(textes, expositionDeDepart),
      'Référence$ins: f/${gluon}8 · 1/125${ins}s · ISO${ins}100',
    );
    expect(
      libelleReference(textes, const Exposition(15, 15, 0, 9)),
      endsWith('· ND8'),
    );
    expect(textes.expoPasTiers, 'Pas de 1/3${ins}d’IL');
    expect(detailPas(textes, Pas.unIL), contains('IL entier'));
  });
}
