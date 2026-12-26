import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/commun/a_savoir.dart';
import 'package:phanelie/langues/textes_calcul.dart';
import 'package:phanelie/outils/collimateurs/photos_defi.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/textes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/vue_mouvement.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';
const gluon = '\u2060';

const auto = ChoixCollimateur.auto;
const unique = ChoixCollimateur.pointUnique;
const zone = ChoixCollimateur.zone;

const surLaBranche =
    'Le point est sur la branche, à 12${ins}m$ins: le chat et le muret, à '
    '15${ins}m, sont flous.';
const surLeChat =
    'Le point est sur le chat et le muret, à 15${ins}m$ins: c’est le bon '
    'plan. La branche, à 12${ins}m, est floue.';

void main() {
  test('messages de la mise au point', () {
    for (final (choix, collimateur, attendu) in const [
      (auto, 4, 'L’appareil a pris le plan le plus proche. $surLaBranche'),
      (unique, 4, surLaBranche),
      (unique, 2, surLeChat),
      (
        unique,
        5,
        'Le point est sur le fond, à 40${ins}m$ins: le chat et le muret, à '
            '15${ins}m, sont flous.',
      ),
      // Le collimateur choisi est sur le fond, ses voisins plus près.
      (zone, 5, surLeChat),
      (zone, 4, 'La zone couvre aussi la branche. $surLaBranche'),
      // Le collimateur choisi est sur le chat, un voisin sur la branche.
      (zone, 2, 'La zone couvre aussi la branche. $surLaBranche'),
    ]) {
      expect(
        messageMiseAuPoint(textes, photoBranche, choix, collimateur),
        attendu,
        reason: '${choix.name}, ${nomCollimateur(textes, collimateur)}',
      );
    }
    // La zone ne touche pas le sujet : « couvre aussi » serait faux.
    expect(
      messageMiseAuPoint(textes, photosDefi[1], zone, 0),
      'Pas tout à fait$ins: le point est sur l’arrière-plan, à 5${ins}km.',
    );
  });

  test('état du viseur, pour TalkBack', () {
    for (final (choix, collimateur, attendu) in const [
      (auto, 4, 'Auto$ins: la branche'),
      (unique, 2, 'Collimateur haut droite$ins: le chat et le muret'),
      (unique, 5, 'Collimateur droite$ins: le fond'),
      (zone, 5, 'Zone autour du collimateur droite$ins: le chat et le muret'),
    ]) {
      expect(valeurViseur(textes, photoBranche, choix, collimateur), attendu);
    }
  });

  test('légende : focale simulée et appui long', () {
    expect(
      legendeVue(textes, sceneBranche),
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
      expect(messageMouvement(textes, sceneCycliste, mode, temps), attendu);
    }
    for (var i = 0; i <= 8; i++) {
      expect(
        messageMouvement(textes, sceneCycliste, ModeAf.continu, i / 20),
        'AF continu$ins: le point suit le cycliste, il reste net.',
      );
    }
  });

  test('scène du cycliste : les valeurs citées sont celles du calcul', () {
    expect(
      introMouvement(textes, sceneCycliste),
      'Un cycliste approche à 40${ins}km/${gluon}h. Vous faites le point sur '
      'lui, à 20${ins}m, puis la photo part un peu plus tard.',
    );
    expect(
      legendeMouvement(textes, sceneCycliste),
      'Flou simulé, comme au 200${ins}mm, à f/${gluon}4. La loupe grossit le '
      'visage six fois.',
    );
    expect(VueMouvement.grossissement, 6);
    final photo = sceneCycliste.photo(ModeAf.ponctuel, 0.2);
    expect(
      descriptionBande(textes, photo.zone, photo.pointMm, photo.sujetMm),
      'Vue de profil$ins: zone nette de 18,88${ins}m à 21,26${ins}m, point à '
      '20${ins}m, cycliste à 17,78${ins}m.',
    );
    expect(
      descriptionMouvement(textes, net: true),
      endsWith('son visage est net.'),
    );
    expect(
      descriptionMouvement(textes, net: false),
      endsWith('son visage est flou.'),
    );
  });

  test('Défi : consignes et légende', () {
    expect(
      [for (final p in photosDefi) p.consigne(textes)],
      [
        'En Auto, la clôture est nette. Touchez un collimateur qui rend les '
            'bâtiments nets.',
        'En Auto, le bananier est net. Touchez un collimateur qui rend la '
            'rizière nette.',
        // Un seul collimateur vise l'animal : « le ».
        'En Auto, les drapeaux sont nets. Touchez le collimateur qui rend '
            'l’animal net.',
      ],
    );
    expect(
      legendeDefi(textes, photosDefi.first.scene),
      'Flou simulé, comme au 200${ins}mm, à f/${gluon}4. Appui long sur '
      'l’image$ins: tout est net.',
    );
    expect(numeroPhoto(textes, 2, 3), 'Photo 3 sur 3');
  });

  test('Défi : retours', () {
    for (final (photo, collimateur, montre, attendu) in const [
      (
        0,
        8,
        false,
        'Pas tout à fait$ins: le point est sur la clôture, à '
            '10${ins}m.',
      ),
      (
        0,
        0,
        false,
        'Pas tout à fait$ins: le point est sur les collines, à '
            '500${ins}m.',
      ),
      (
        0,
        4,
        false,
        'Bien vu$ins! Le point est sur les bâtiments, à '
            '40${ins}m.',
      ),
      (
        0,
        1,
        true,
        'Réponse$ins: collimateur haut gauche, par exemple. Le '
            'point est sur les bâtiments, à 40${ins}m.',
      ),
      (
        1,
        3,
        false,
        'Pas tout à fait$ins: le point est sur l’arrière-plan, '
            'à 5${ins}km.',
      ),
      (
        2,
        0,
        true,
        'Réponse$ins: collimateur haut. Le point est sur '
            'l’animal, à 60${ins}m.',
      ),
    ]) {
      expect(
        retourDefi(textes, photosDefi[photo], collimateur, montre: montre),
        attendu,
      );
    }
  });

  test('typographie : espaces insécables et apostrophes', () {
    for (final t in [
      textes.mapIntro,
      photoBranche.description(textes),
      introMouvement(textes, sceneCycliste),
      legendeMouvement(textes, sceneCycliste),
      textes.mapAideSuivi,
      descriptionMouvement(textes, net: true),
      for (final mode in ModeAf.values)
        for (var i = 0; i <= 8; i++) ...[
          libelleDelai(textes, i / 20),
          messageMouvement(textes, sceneCycliste, mode, i / 20),
        ],
      for (final p in photosDefi) ...[
        p.description(textes),
        p.explication(textes),
        p.consigne(textes),
        legendeDefi(textes, p.scene),
        for (var i = 0; i < collimateurs.length; i++)
          for (final montre in [
            false,
            if (p.scene.planVise[i] == p.scene.planSujet) true,
          ])
            retourDefi(textes, p, i, montre: montre),
      ],
      for (final p in [
        ...aSavoirDecouverte(textes),
        ...aSavoirMouvement(textes),
      ]) ...[p.titre, p.texte],
      for (final l in voirAussiCollimateurs(textes)) texteVoirAussi(textes, l),
    ]) {
      expect(
        RegExp(r" [:;?!]|'|\d (?:m|mm|cm|s|km/h)\b").hasMatch(t),
        isFalse,
        reason: t,
      );
    }
  });
}
