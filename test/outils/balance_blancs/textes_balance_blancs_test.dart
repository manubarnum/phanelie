import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/textes_balance_blancs.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';
const fine = '\u202F';

void main() {
  test('kelvins et préréglages', () {
    expect(libelleKelvin(textes, 5500), '5${fine}500${ins}K');
    expect(libelleKelvin(textes, 10000), '10${fine}000${ins}K');
    expect(libelleKelvin(textes, 950), '950${ins}K');
    expect(nomPrereglage(textes, PrereglageLumiere.neon), 'Néon');
    expect(
      semantiqueReglage(textes, 3200, PrereglageLumiere.ampoule),
      'Réglage de l’appareil$ins: 3${fine}200${ins}K, ampoule',
    );
    expect(semantiqueReglage(textes, 4300, null), endsWith('K'));
  });

  test('message : réglage ampoule en plein soleil, la photo bleuit', () {
    expect(
      messageBalance(
        textes,
        sceneK: 5500,
        scene: PrereglageLumiere.soleil,
        reglageK: 3200,
        prereglage: PrereglageLumiere.ampoule,
      ),
      'Réglage ampoule (3${fine}200${ins}K) en plein soleil '
      '(5${fine}500${ins}K)$ins: la photo bleuit.',
    );
    expect(
      messageBalance(textes, sceneK: 3200, reglageK: 5500),
      'Réglage à 5${fine}500${ins}K sous une lumière à 3${fine}200${ins}K'
      '$ins: la photo vire à l’orange.',
    );
  });

  test('E9 : scène flash nommée flash, pas « plein soleil »', () {
    final m = messageBalance(
      textes,
      sceneK: 5500,
      scene: PrereglageLumiere.flash,
      reglageK: 3200,
      prereglage: PrereglageLumiere.ampoule,
    );
    expect(m, contains('au flash (5${fine}500${ins}K)'));
    expect(m, isNot(contains('soleil')));
  });

  test('E9 : réglage libre à 4 000 K non intitulé « néon »', () {
    final m = messageBalance(
      textes,
      sceneK: 6500,
      scene: PrereglageLumiere.nuageux,
      reglageK: 4000,
    );
    expect(m, startsWith('Réglage à 4${fine}000${ins}K par temps nuageux'));
  });

  test('E9 : néon, température accordée mais teinte restante', () {
    final m = messageBalance(
      textes,
      sceneK: 4000,
      scene: PrereglageLumiere.neon,
      teinteScene: 0.5,
      reglageK: 4000,
    );
    expect(m, isNot(contains('les blancs restent blancs')));
    expect(m, contains('reste la teinte'));
    expect(messageTeinte(textes, 0.5, 0), contains('verte'));
    expect(
      messageBalance(
        textes,
        sceneK: 4000,
        teinteScene: 0.5,
        reglageK: 4000,
        teinteReglage: 0.5,
      ),
      contains('les blancs restent blancs'),
    );
  });

  test('explications et teintes', () {
    expect(explicationBalance(textes, 5500, 3200), contains('du bleu'));
    expect(explicationBalance(textes, 3200, 5500), contains('de l’orange'));
    expect(explicationBalance(textes, 5500, 5500), isNull);
    expect(messageTeinte(textes, 0.1, 0), isNull);
    expect(messageTeinte(textes, -0.4, 0), contains('magenta'));
    expect(libelleTeinte(textes, 0.02), 'Neutre');
    expect(libelleTeinte(textes, 0.5), 'Magenta 5');
    expect(libelleTeinte(textes, -0.3), 'Vert 3');
  });

  test('Défi', () {
    expect(libelleManche(textes, 2, 5), 'Manche 2 sur 5');
    expect(libelleManche(textes, 3, 3), 'Manche 3 sur 3');
    expect(libelleMireds(textes, 1), '1${ins}mired');
    expect(libelleMireds(textes, 0.2), '0${ins}mired');
    expect(libelleMireds(textes, 12.4), '12${ins}mireds');
    // 4 200 K → 238,1 mireds ; 4 600 K → 217,4 : 20,7 → 21
    expect(
      resultatManche(textes, 4200, 4600),
      'Votre réglage$ins: 4${fine}600${ins}K, lumière$ins: 4${fine}200${ins}K'
      ', 400${ins}K d’écart (21${ins}mireds).',
    );
    expect(resultatManche(textes, 5500, 5500), endsWith('dans le mille$ins!'));
    expect(nomNiveau(textes, NiveauDefi.excellent), 'Œil de lynx$ins!');
    expect(libelleScore(textes, 14), 'Écart moyen$ins: 14${ins}mireds');
  });

  test('Pipette', () {
    expect(
      messagePipette(textes, 6600),
      'Lumière estimée$ins: environ 6${fine}600${ins}K, si l’appareil était '
      'réglé sur soleil (5${fine}500${ins}K).',
    );
  });

  test('aides du réglage : boîtiers sans kelvins, balance automatique '
      '(§ 3, décision 24)', () {
    expect(textes.bbAideReglage, contains('RAW'));
    expect(
      textes.bbAideReglage,
      'Valeurs moyennes$ins: chaque marque a les siennes. Pas de réglage en '
      'kelvins sur votre appareil$ins? Photographiez en RAW$ins: la '
      'température se choisit au développement.',
    );
    expect(textes.bbAideAuto, contains('automatique'));
    expect(
      textes.bbAideAuto,
      'En automatique, l’appareil devine la lumière d’après la photo. Il se '
      'trompe surtout quand une couleur domine$ins: coucher de soleil, mur '
      'orange, forêt.',
    );
  });

  test('aide de la pipette : ni nuage ni pelage (§ 3)', () {
    expect(textes.bbAidePipette, isNot(contains('nuage')));
    expect(textes.bbAidePipette, isNot(contains('pelage')));
    expect(
      textes.bbAidePipette,
      'Touchez une zone qui devrait être blanche ou grise$ins: un mur, une '
      'marche, une pierre.',
    );
  });
}
