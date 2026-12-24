import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/calcul/profondeur_champ.dart';

const cercle = 0.030; // plein format, en mm

PlanScene plan(String nom, double distanceM) =>
    PlanScene(nom: nom, net: 'est net', flou: 'est flou', distanceM: distanceM);

/// Un chat derrière une branche : 400 mm à f/5.6.
SceneMiseAuPoint scene({
  List<int> planVise = const [2, 0, 1, 0, 0, 1, 2, 1, 2],
  bool vertical = false,
}) => SceneMiseAuPoint(
  id: 'branche',
  focaleMm: 400,
  ouverture: 12,
  vertical: vertical,
  plans: [plan('la branche', 12), plan('le chat', 15), plan('le fond', 40)],
  planVise: planVise,
  planSujet: 1,
);

void main() {
  group('tache de flou', () {
    /// Taches, en % de la largeur, de plans à [plansM] pour un point à [m].
    void attendreTaches(
      double m,
      List<double> plansM,
      List<double> attendus, {
      double focaleMm = 400,
      int ouverture = 12,
      double largeurCapteurMm = 36,
    }) {
      for (final (i, d) in plansM.indexed) {
        final tache = tacheRelative(
          focaleMm,
          nombreOuvertureExact(ouverture),
          m * 1000,
          d * 1000,
          largeurCapteurMm: largeurCapteurMm,
        );
        expect(tache * 100, closeTo(attendus[i], 0.02), reason: '$m m, $d m');
      }
    }

    test('point sur la branche, sur le chat, sur le fond', () {
      attendreTaches(12, [12, 15, 40], [0, 1.355, 4.741]);
      attendreTaches(15, [12, 15, 40], [1.345, 0, 3.363]);
      attendreTaches(40, [12, 15, 40], [4.629, 3.307, 0]);
    });

    test('fermer à f/22 ne suffit pas à rendre le chat net', () {
      attendreTaches(12, [15], [0.339], ouverture: 24);
      expect(
        estNet(400, nombreOuvertureExact(24), cercle, 12000, 15000),
        isFalse,
      );
    });

    test('cadre : 3:2, ou 2:3 en vertical', () {
      expect(scene().rapport, 1.5);
      expect(scene(vertical: true).rapport, closeTo(0.6667, 0.0001));
    });

    test('cadre vertical : la même tache occupe une plus grande part', () {
      attendreTaches(
        10,
        [20],
        [2.126],
        focaleMm: 200,
        ouverture: 9,
        largeurCapteurMm: scene(vertical: true).largeurCapteurMm,
      );
      attendreTaches(
        10,
        [20],
        [1.417],
        focaleMm: 200,
        ouverture: 9,
        largeurCapteurMm: scene().largeurCapteurMm,
      );
    });

    test('un plan à l\'infini garde une tache finie : f² / (N (s − f))', () {
      expect(tacheFlouMm(100, 4, 10100, double.infinity), closeTo(0.25, 1e-9));
    });

    test('arguments impossibles', () {
      void refuse(double f, double n, double point, double plan) => expect(
        () => tacheFlouMm(f, n, point, plan),
        throwsArgumentError,
        reason: '$f, $n, $point, $plan',
      );
      refuse(400, 5.6, 400, 15000);
      refuse(400, 5.6, 300, 15000);
      refuse(400, 5.6, double.infinity, 15000);
      refuse(400, 5.6, double.nan, 15000);
      refuse(400, 0, 12000, 15000);
      refuse(400, -4, 12000, 15000);
      refuse(400, 5.6, 12000, 0);
      refuse(400, 5.6, 12000, -1);
      refuse(400, 5.6, 12000, double.nan);
      refuse(0, 5.6, 12000, 15000);
    });
  });

  test('estNet : mêmes limites que la zone de netteté, à 1 mm près', () {
    final cas = [
      (400.0, 12, 15000.0),
      (200.0, 9, 20000.0),
      (85.0, 0, 2000.0),
      (50.0, 15, 3000.0),
    ];
    for (final (f, ouverture, point) in cas) {
      final n = nombreOuvertureExact(ouverture);
      final z = zoneNettete(f, n, cercle, point);
      bool net(double planMm) => estNet(f, n, cercle, point, planMm);
      expect(
        [
          net(z.procheMm - 1),
          net(z.procheMm + 1),
          net(z.lointaineMm - 1),
          net(z.lointaineMm + 1),
        ],
        [false, true, true, false],
        reason: '$f mm, index $ouverture, $point mm',
      );
    }
  });

  group('faireLePoint', () {
    void attendre(
      ChoixCollimateur choix,
      int collimateur,
      int planRetenu,
      Set<int> allumes, {
      SceneMiseAuPoint? dans,
    }) {
      final r = faireLePoint(dans ?? scene(), choix, collimateur);
      expect(r.plan, planRetenu, reason: '$choix, $collimateur');
      expect(r.allumes, allumes, reason: '$choix, $collimateur');
    }

    test('Auto : le plan le plus proche, quel que soit le collimateur', () {
      for (var i = 0; i < 9; i++) {
        attendre(ChoixCollimateur.auto, i, 0, {1, 3, 4});
      }
    });

    test('Auto réussit si aucun collimateur ne couvre le premier plan', () {
      attendre(ChoixCollimateur.auto, 4, 1, {
        2,
        5,
        7,
      }, dans: scene(planVise: [2, 2, 1, 2, 2, 1, 2, 1, 2]));
    });

    test('Point unique : le plan visé, et lui seul allumé', () {
      attendre(ChoixCollimateur.pointUnique, 5, 1, {5});
      attendre(ChoixCollimateur.pointUnique, 4, 0, {4});
      attendre(ChoixCollimateur.pointUnique, 0, 2, {0});
    });

    test('Zone : réussit à droite, prend la branche près du centre', () {
      attendre(ChoixCollimateur.zone, 5, 1, {2, 5, 7});
      attendre(ChoixCollimateur.zone, 4, 0, {1, 4});
      attendre(ChoixCollimateur.zone, 2, 0, {4});
    });
  });

  group('cycliste à 40 km/h, 200 mm à f/4, point à 20 m', () {
    const scene = SceneMouvement(
      focaleMm: 200,
      ouverture: 9,
      departM: 20,
      vitesseKmh: 40,
      fondM: 60,
    );

    test('AF ponctuel : le point et la zone nette restent sur place', () {
      for (final t in [0.0, 0.2, 0.4]) {
        final p = scene.photo(ModeAf.ponctuel, t);
        expect(p.pointMm, 20000);
        expect(p.zone.procheMm, closeTo(18879, 1));
        expect(p.zone.lointaineMm, closeTo(21263, 1));
      }
    });

    test('AF ponctuel : net jusqu’à 0,1 s, flou ensuite', () {
      double distance(double t) => scene.photo(ModeAf.ponctuel, t).sujetMm;
      expect(distance(0), 20000);
      expect(distance(0.05), closeTo(19444.4, 0.1));
      expect(distance(0.2), closeTo(17777.8, 0.1));
      expect(distance(0.4), closeTo(15555.6, 0.1));
      expect(
        [
          for (final t in [0.0, 0.05, 0.1, 0.15, 0.2, 0.4])
            scene.photo(ModeAf.ponctuel, t).net,
        ],
        [true, true, true, false, false, false],
      );
      expect(
        tacheRelative(200, nombreOuvertureExact(9), 20000, distance(0.2)) * 100,
        closeTo(0.175, 0.002),
      );
    });

    test('AF continu : le point suit, net à tous les délais', () {
      for (final t in [0.0, 0.05, 0.2, 0.4]) {
        final p = scene.photo(ModeAf.continu, t);
        expect(p.pointMm, p.sujetMm);
        expect(p.sujetMm, scene.photo(ModeAf.ponctuel, t).sujetMm);
        expect(p.net, isTrue, reason: '$t s');
        expect(
          p.sujetMm,
          inInclusiveRange(p.zone.procheMm, p.zone.lointaineMm),
        );
      }
    });
  });

  group('mémoriser puis recadrer, à 2 m', () {
    test('décalage : 5 mm pour 4,04°, 30 mm pour 10°', () {
      expect(decalageRecadrageMm(2000, 0), 0);
      expect(decalageRecadrageMm(2000, 4.04), closeTo(4.96, 0.1));
      expect(decalageRecadrageMm(2000, 10), closeTo(30.4, 0.1));
    });

    test('au 85 mm : sans effet à 4,04° ; à 10°, flou à f/1.4 seulement', () {
      /// L'œil est devant le plan de netteté, resté à 2 m.
      bool oeilNet(int ouverture, double angle) => estNet(
        85,
        nombreOuvertureExact(ouverture),
        cercle,
        2000,
        2000 - decalageRecadrageMm(2000, angle),
      );
      double devant(int ouverture) => zoneNettete(
        85,
        nombreOuvertureExact(ouverture),
        cercle,
        2000,
      ).devantMm;

      expect(devant(0), closeTo(22.2, 0.1));
      expect(devant(6), closeTo(44.0, 0.1));
      expect([oeilNet(0, 4.04), oeilNet(6, 4.04)], [true, true]);
      expect([oeilNet(0, 10), oeilNet(6, 10)], [false, true]);
    });
  });
}
