import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/objectifs.dart';

Map<String, Object?> carte(
  String id,
  String sens,
  double focale, {
  double largeur = 6.4,
  double hauteur = 4.8,
  bool logique = false,
}) => {
  'id': id,
  'sens': sens,
  'focales': [focale],
  'largeur': largeur,
  'hauteur': hauteur,
  'logique': logique,
};

void main() {
  group('depuisCarte', () {
    test('carte complète', () {
      final o = ObjectifTelephone.depuisCarte(carte('2', 'avant', 3.1))!;
      expect(o.id, '2');
      expect(o.sens, SensObjectif.avant);
      expect(o.focaleMm, 3.1);
      expect(o.logique, isFalse);
      expect(o.principal, isFalse);
      expect(o.focaleEqMm, closeTo(3.1 * 5.408, 0.01));
    });

    test('première focale seulement ; sens inconnu → externe', () {
      final o = ObjectifTelephone.depuisCarte({
        'focales': [4.8, 6.0],
        'largeur': 6.4,
        'hauteur': 4.8,
        'sens': 'usb',
      })!;
      expect(o.focaleMm, 4.8);
      expect(o.sens, SensObjectif.externe);
      expect(o.id, '');
    });

    test('valeur manquante ou absurde : null', () {
      for (final c in <Map<Object?, Object?>>[
        {'largeur': 6.4, 'hauteur': 4.8},
        {'focales': [], 'largeur': 6.4, 'hauteur': 4.8},
        {
          'focales': ['4,8'],
          'largeur': 6.4,
          'hauteur': 4.8,
        },
        carte('0', 'arriere', 0),
        carte('0', 'arriere', 4.8, largeur: -1),
        carte('0', 'arriere', double.nan),
        {
          'focales': [4.8],
          'largeur': 6.4,
        },
      ]) {
        expect(ObjectifTelephone.depuisCarte(c), isNull, reason: '$c');
      }
    });
  });

  group('objectifsDepuisCanal', () {
    test('logique + 2 physiques arrière + avant : logique retirée (revue)', () {
      final objectifs = objectifsDepuisCanal([
        carte('0', 'arriere', 4.8, logique: true),
        carte('2', 'arriere', 4.8),
        carte('3', 'arriere', 2.6),
        carte('1', 'avant', 3.1),
      ]);
      expect(objectifs.map((o) => o.id), ['3', '2', '1']);
      // Principale : la première caméra arrière restante, ici « 2 ».
      expect(objectifs.where((o) => o.principal).map((o) => o.id), ['2']);
    });

    test('principal : la caméra physique identique à la logique, quel que '
        'soit l’ordre (E5)', () {
      final objectifs = objectifsDepuisCanal([
        carte('0', 'arriere', 4.8, logique: true),
        carte('3', 'arriere', 2.6),
        carte('2', 'arriere', 4.8),
      ]);
      expect(objectifs.where((o) => o.principal).map((o) => o.id), ['2']);
      expect(
        objectifs.singleWhere((o) => o.principal).focaleEqMm,
        closeTo(26, 0.5),
      );
    });

    test('logique seule de son côté : gardée', () {
      final objectifs = objectifsDepuisCanal([
        carte('0', 'arriere', 4.8, logique: true),
        carte('1', 'avant', 3.1),
      ]);
      expect(objectifs.map((o) => o.id), ['0', '1']);
      expect(objectifs.first.principal, isTrue);
    });

    test('doublons à 0,05 mm près retirés', () {
      final objectifs = objectifsDepuisCanal([
        carte('0', 'arriere', 4.8),
        carte('4', 'arriere', 4.82),
        carte('5', 'avant', 4.8),
      ]);
      expect(objectifs.map((o) => o.id), ['0', '5']);
    });

    test('ordre : arrière, avant, externe, par focale équivalente', () {
      final objectifs = objectifsDepuisCanal([
        carte('9', 'externe', 4.0),
        carte('1', 'avant', 3.1),
        carte('3', 'arriere', 13),
        carte('2', 'arriere', 2.6),
      ]);
      expect(objectifs.map((o) => o.id), ['2', '3', '1', '9']);
      expect(objectifs.where((o) => o.principal).single.id, '3');
    });

    test('sans caméra arrière : aucune principale ; entrées illisibles '
        'ignorées', () {
      final objectifs = objectifsDepuisCanal([
        null,
        'caméra',
        carte('1', 'avant', 3.1),
        {'focales': 'x'},
      ]);
      expect(objectifs.map((o) => o.id), ['1']);
      expect(objectifs.single.principal, isFalse);
      expect(objectifsDepuisCanal([]), isEmpty);
    });
  });
}
