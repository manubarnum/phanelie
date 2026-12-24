import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/textes_collimateurs.dart';

const ins = '\u00A0';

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

  test('typographie : espaces insécables et apostrophes', () {
    for (final t in [
      introDecouverte,
      descriptionBranche,
      for (final p in aSavoirDecouverte) ...[p.titre, p.texte],
    ]) {
      expect(
        RegExp(r" [:;?!]|'|\d (?:m|mm|cm)\b").hasMatch(t),
        isFalse,
        reason: t,
      );
    }
  });
}
