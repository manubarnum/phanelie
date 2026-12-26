import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/commun/typographie.dart';

const ins = espaceInsecable, fine = espaceFine;

void main() {
  test('milliers, unités, « ISO » et « f/8 »', () {
    expect(
      typographier('ISO 3 200, f/8 à 2 m'),
      'ISO${ins}3${fine}200, f/${gluon}8 à 2${ins}m',
    );
    expect(typographier('f/8'), 'f/${gluon}8');
    expect(typographier('plafonné à 6 400'), 'plafonné à 6${fine}400');
    expect(
      typographier('20 s, 24 mm, 2 IL'),
      '20${ins}s, 24${ins}mm, 2${ins}IL',
    );
    expect(typographier('≈ 4 000 K'), '≈${ins}4${fine}000${ins}K');
    expect(typographier('+1 1/3 IL'), '+1${ins}1/3${ins}IL');
  });

  test('ponctuation haute, guillemets, apostrophes', () {
    expect(
      typographier('« Essayer » : d\'abord ; pourquoi ? oui !'),
      '«${ins}Essayer$ins»$ins: d’abord$ins; pourquoi$ins? oui$ins!',
    );
  });

  test('barres : « A/Av », « 1/focale », « km/h »', () {
    expect(typographier('A/Av'), 'A/${gluon}Av');
    expect(typographier('1/focale'), '1/${gluon}focale');
    expect(typographier('40 km/h'), '40${ins}km/${gluon}h');
  });

  test('« 1/125 » et « 1/1000 » restent intacts', () {
    expect(typographier('1/125'), '1/125');
    expect(typographier('à 1/1000'), 'à 1/1000');
  });

  test('un second passage ne change rien', () {
    for (final t in [
      'ISO 3 200, f/8 à 2 m',
      '« Essayer » : d\'abord ; pourquoi ?',
      'A/Av, 1/focale, 40 km/h, ≈ 4 000 K, +1 1/3 IL',
    ]) {
      final une = typographier(t);
      expect(typographier(une), une, reason: t);
    }
  });

  test('texte sans rien à changer : identique', () {
    const t = 'Vitesse rapide, sujet figé.';
    expect(typographier(t), t);
  });

  test('hors du français : ni espace avant « : », ni dans les guillemets', () {
    for (final l in Langue.values.where((l) => l != Langue.fr)) {
      expect(
        typographier("f/8: ISO 1600, 2 EV, 1 LW, it's «here»?", langue: l),
        'f/${gluon}8: ISO${ins}1600, 2${ins}EV, 1${ins}LW, it’s «here»?',
        reason: l.name,
      );
      // Une espace de trop n'est pas cachée : un contrôle la signalera.
      expect(typographier('oui !', langue: l), 'oui !', reason: l.name);
    }
  });
}
