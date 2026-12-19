import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/boussole.dart';

void main() {
  group('angleRelatif', () {
    test('20, −20 et 180 (revue)', () {
      expect(angleRelatif(10, 350), 20);
      expect(angleRelatif(350, 10), -20);
      expect(angleRelatif(180, 0), 180);
    });

    test('cible droit devant : 0 ; dans ]−180, 180]', () {
      expect(angleRelatif(90, 90), 0);
      expect(angleRelatif(0, 180), 180);
      expect(angleRelatif(271, 90), -179);
      expect(angleRelatif(720 + 30, 0), 30);
    });
  });

  group('LectureBoussole.depuisEvenement', () {
    test('événement complet', () {
      final l = LectureBoussole.depuisEvenement({
        'disponible': true,
        'cap': 370.5,
        'precision': 3,
      });
      expect(l.disponible, isTrue);
      expect(l.cap, closeTo(10.5, 1e-9));
      expect(l.precision, 3);
      expect(l.aEtalonner, isFalse);
    });

    test('cap négatif ramené dans [0, 360[', () {
      final l = LectureBoussole.depuisEvenement({
        'disponible': true,
        'cap': -90,
        'precision': 2,
      });
      expect(l.cap, 270);
    });

    test('précision faible ou absente : à étalonner ; bornée à [0, 3]', () {
      expect(
        LectureBoussole.depuisEvenement({
          'disponible': true,
          'cap': 0,
          'precision': 1,
        }).aEtalonner,
        isTrue,
      );
      final sans = LectureBoussole.depuisEvenement({
        'disponible': true,
        'cap': 0,
      });
      expect(sans.precision, 0);
      expect(sans.aEtalonner, isTrue);
      expect(
        LectureBoussole.depuisEvenement({
          'disponible': true,
          'cap': 0,
          'precision': 7,
        }).precision,
        3,
      );
    });

    test('illisible ou sans boussole : indisponible', () {
      for (final e in [
        null,
        'texte',
        {'disponible': false, 'cap': 10},
        {'disponible': true},
        {'disponible': true, 'cap': 'nord'},
        {'disponible': true, 'cap': double.nan},
      ]) {
        final l = LectureBoussole.depuisEvenement(e);
        expect(l.disponible, isFalse, reason: '$e');
        expect(l.cap, isNull);
        expect(l.aEtalonner, isFalse);
      }
    });
  });
}
