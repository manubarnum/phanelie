import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/textes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/vue_mouvement.dart';

const ins = '\u00A0';
const gluon = '\u2060';

const auto = ChoixCollimateur.auto;
const unique = ChoixCollimateur.pointUnique;
const zone = ChoixCollimateur.zone;

const surLaBranche =
    'Le point est sur la branche, à 12${ins}m$ins: le chat, à 15${ins}m, est '
    'flou.';
const surLeChat =
    'Le point est sur le chat, à 15${ins}m$ins: c’est le bon plan. La '
    'branche, à 12${ins}m, est floue.';

void main() {
  test('messages de la mise au point', () {
    for (final (choix, collimateur, attendu) in const [
      (auto, 4, 'L’appareil a pris le plan le plus proche. $surLaBranche'),
      (unique, 4, surLaBranche),
      (unique, 5, surLeChat),
      (
        unique,
        0,
        'Le point est sur le fond, à 40${ins}m$ins: le chat, à 15${ins}m, est '
            'flou.',
      ),
      (zone, 5, surLeChat),
      (zone, 4, 'La zone couvre aussi la branche. $surLaBranche'),
      // Le collimateur choisi est sur le chat, un voisin sur la branche.
      (zone, 2, 'La zone couvre aussi la branche. $surLaBranche'),
      // La zone ne touche pas le chat : « aussi » serait faux.
      (zone, 3, surLaBranche),
    ]) {
      expect(
        messageMiseAuPoint(sceneBranche, choix, collimateur),
        attendu,
        reason: '${choix.name}, ${collimateurs[collimateur].nom}',
      );
    }
  });

  test('état du viseur, pour TalkBack', () {
    for (final (choix, collimateur, attendu) in const [
      (auto, 4, 'Auto$ins: la branche'),
      (unique, 5, 'Collimateur droite$ins: le chat'),
      (unique, 0, 'Collimateur haut$ins: le fond'),
      (zone, 5, 'Zone autour du collimateur droite$ins: le chat'),
    ]) {
      expect(valeurViseur(sceneBranche, choix, collimateur), attendu);
    }
  });

  test('légende : focale simulée et appui long', () {
    expect(
      legendeVue(sceneBranche),
      'Flou simulé, comme au 400${ins}mm. Appui long sur l’image$ins: tout '
      'est net.',
    );
  });

  test('messages du cycliste', () {
    const point = 'AF ponctuel$ins: le point est';
    for (final (mode, temps, attendu) in const [
      (
        ModeAf.ponctuel,
        0.0,
        '$point à 20${ins}m. La photo part aussitôt, le cycliste n’a pas le '
            'temps d’avancer$ins: il est net.',
      ),
      (
        ModeAf.ponctuel,
        0.05,
        '$point resté à 20${ins}m. En 0,05${ins}s, le cycliste a avancé de '
            '0,6${ins}m$ins: il est encore dans la zone nette.',
      ),
      (
        ModeAf.ponctuel,
        0.1,
        '$point resté à 20${ins}m. En 0,1${ins}s, le cycliste a avancé de '
            '1,1${ins}m$ins: il est encore dans la zone nette.',
      ),
      (
        ModeAf.ponctuel,
        0.15,
        '$point resté à 20${ins}m. En 0,15${ins}s, le cycliste a avancé de '
            '1,7${ins}m$ins: il est sorti de la zone nette.',
      ),
      (
        ModeAf.ponctuel,
        0.4,
        '$point resté à 20${ins}m. En 0,4${ins}s, le cycliste a avancé de '
            '4,4${ins}m$ins: il est sorti de la zone nette.',
      ),
    ]) {
      expect(messageMouvement(sceneCycliste, mode, temps), attendu);
    }
    for (var i = 0; i <= 8; i++) {
      expect(
        messageMouvement(sceneCycliste, ModeAf.continu, i / 20),
        'AF continu$ins: le point suit le cycliste, il reste net.',
      );
    }
  });

  test('scène du cycliste : les valeurs citées sont celles du calcul', () {
    expect(
      introMouvement(sceneCycliste),
      'Un cycliste approche à 40${ins}km/${gluon}h. Vous faites le point sur '
      'lui, à 20${ins}m, puis la photo part un peu plus tard.',
    );
    expect(
      legendeMouvement(sceneCycliste),
      'Flou simulé, comme au 200${ins}mm, à f/${gluon}4. La loupe grossit le '
      'visage six fois.',
    );
    expect(VueMouvement.grossissement, 6);
    final photo = sceneCycliste.photo(ModeAf.ponctuel, 0.2);
    expect(
      descriptionBande(photo.zone, photo.pointMm, photo.sujetMm),
      'Vue de profil$ins: zone nette de 18,88${ins}m à 21,26${ins}m, point à '
      '20${ins}m, cycliste à 17,78${ins}m.',
    );
    expect(descriptionMouvement(net: true), endsWith('son visage est net.'));
    expect(descriptionMouvement(net: false), endsWith('son visage est flou.'));
  });

  test('typographie : espaces insécables et apostrophes', () {
    for (final t in [
      introDecouverte,
      descriptionBranche,
      introMouvement(sceneCycliste),
      legendeMouvement(sceneCycliste),
      aideSuivi,
      descriptionMouvement(net: true),
      for (final mode in ModeAf.values)
        for (var i = 0; i <= 8; i++) ...[
          libelleDelai(i / 20),
          messageMouvement(sceneCycliste, mode, i / 20),
        ],
      for (final p in [...aSavoirDecouverte, ...aSavoirMouvement]) ...[
        p.titre,
        p.texte,
      ],
    ]) {
      expect(
        RegExp(r" [:;?!]|'|\d (?:m|mm|cm|s|km/h)\b").hasMatch(t),
        isFalse,
        reason: t,
      );
    }
  });
}
