import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/scenes_3d.dart';

const citron = PointScene.citron;
const entre = PointScene.entre;
const tasse = PointScene.tasse;
const jardin = PointScene.jardin;

/// Les 32 photos possibles.
final photos = [
  for (final point in PointScene.values)
    for (final o in ouverturesScene) (point, o),
];

/// Les photos qui donnent ce retour.
Set<(PointScene, int)> photosPour(DefiScene defi, RetourDefi retour) => {
  for (final (point, o) in photos)
    if (juger(defi, point, o) == retour) (point, o),
};

void main() {
  test('réglages : f/1.4 à f/16 par IL entier, vitesse à ISO 100', () {
    expect(
      [for (final o in ouverturesScene) ouvertures[o]],
      [1.4, 2.0, 2.8, 4.0, 5.6, 8.0, 11.0, 16.0],
    );
    expect(
      [for (final o in ouverturesScene) vitesses[vitessePour(o)]],
      [
        '1/4000', '1/2000', '1/1000', '1/500', '1/250', '1/125', '1/60', //
        '1/30',
      ],
    );
    // Même lumière partout : la photo ne change pas de luminosité.
    const reference = Exposition(15, 15, 0);
    for (final o in ouverturesScene) {
      expect(Exposition(o, vitessePour(o), 0).ecartEnTiers(reference), 0);
    }
  });

  group('tache de flou', () {
    // Point, index d'ouverture, puis taches du citron, de la tasse et du
    // jardin, en % de la largeur.
    const attendus = [
      (citron, 0, [0.0, 0.884, 8.285]),
      (citron, 6, [0.0, 0.442, 4.142]),
      (citron, 9, [0.0, 0.313, 2.929]),
      (citron, 21, [0.0, 0.078, 0.732]),
      (entre, 0, [0.440, 0.440, 7.807]),
      (entre, 12, [0.110, 0.110, 1.952]),
      (entre, 15, [0.078, 0.078, 1.380]),
      (tasse, 18, [0.110, 0.0, 0.917]),
      (tasse, 21, [0.077, 0.0, 0.648]),
      (jardin, 0, [7.640, 6.825, 0.0]),
      (jardin, 21, [0.675, 0.603, 0.0]),
    ];

    for (final (point, o, taches) in attendus) {
      test('point sur ${point.name}, f/${ouvertures[o]}', () {
        for (final (i, plan) in SujetScene.values.indexed) {
          expect(
            tacheScene(point, o, plan) * 100,
            closeTo(taches[i], 0.002),
            reason: plan.name,
          );
        }
      });
    }

    test('point à l’infini : limite du calcul pour un point très éloigné', () {
      // Le jardin à 10 km au lieu de l'infini : mêmes taches.
      for (final plan in [SujetScene.citron, SujetScene.tasse]) {
        final d = distanceMm(plan);
        const loin = 1e7;
        final n = nombreOuvertureExact(12);
        final tache =
            focaleSceneMm *
            focaleSceneMm /
            (n * (loin - focaleSceneMm)) *
            (loin / d - 1) /
            36;
        expect(tacheScene(jardin, 12, plan), closeTo(tache, 1e-5));
      }
    });

    test('point entre les deux : même flou sur le citron et la tasse', () {
      expect(distancePointMm(entre), closeTo(678.9, 0.05));
      for (final o in ouverturesScene) {
        expect(
          tacheScene(entre, o, SujetScene.citron),
          closeTo(tacheScene(entre, o, SujetScene.tasse), 1e-9),
        );
      }
    });

    test('ce qui est net : le sujet visé, et son voisin à f/16 seulement ; '
        'point entre les deux, l’un et l’autre dès f/8', () {
      for (final (point, o) in photos) {
        for (final plan in SujetScene.values) {
          final proche = plan != SujetScene.jardin;
          expect(netScene(point, o, plan), switch (point) {
            PointScene.entre => proche && o >= 15,
            PointScene.jardin => !proche,
            _ => plan.name == point.name || proche && o == 21,
          }, reason: '${point.name}, index $o, ${plan.name}');
        }
      }
    });
  });

  group('défis', () {
    test('détacher le citron : point sur lui, de f/1.4 à f/2.8', () {
      expect(photosPour(DefiScene.detacher, RetourDefi.detacherReussi), {
        (citron, 0),
        (citron, 3),
        (citron, 6),
      });
    });

    test('citron et tasse nets : point sur l’un ou l’autre, à f/16', () {
      expect(photosPour(DefiScene.deuxNets, RetourDefi.deuxNetsReussi), {
        (citron, 21),
        (tasse, 21),
      });
    });

    test('citron et tasse nets : point entre les deux, dès f/8', () {
      expect(ouvertures[15], 8.0);
      expect(photosPour(DefiScene.deuxNets, RetourDefi.deuxNetsEntreReussi), {
        (entre, 15),
        (entre, 18),
        (entre, 21),
      });
    });

    test('retours du premier défi', () {
      const defi = DefiScene.detacher;
      expect(photosPour(defi, RetourDefi.detacherPointAuLoin), {
        for (final o in ouverturesScene) (jardin, o),
      });
      expect(photosPour(defi, RetourDefi.detacherPointEntre), {
        for (final o in ouverturesScene)
          if (o < 15) (entre, o),
      });
      expect(photosPour(defi, RetourDefi.detacherEntreCitronNet), {
        for (final o in ouverturesScene)
          if (o >= 15) (entre, o),
      });
      expect(photosPour(defi, RetourDefi.detacherPointSurTasse), {
        for (final o in ouverturesScene)
          if (o != 21) (tasse, o),
      });
      expect(photosPour(defi, RetourDefi.detacherTasseEtCitronNets), {
        (tasse, 21),
      });
      expect(photosPour(defi, RetourDefi.detacherFondTropNet), {
        for (final o in ouverturesScene)
          if (o > 6) (citron, o),
      });
    });

    test('retours du second défi', () {
      const defi = DefiScene.deuxNets;
      expect(photosPour(defi, RetourDefi.deuxNetsPointAuLoin), {
        for (final o in ouverturesScene) (jardin, o),
      });
      expect(photosPour(defi, RetourDefi.deuxNetsEntreTropOuvert), {
        for (final o in ouverturesScene)
          if (o < 15) (entre, o),
      });
      expect(photosPour(defi, RetourDefi.deuxNetsUnSeul), {
        for (final point in [citron, tasse])
          for (final o in ouverturesScene)
            if (o != 21) (point, o),
      });
    });

    test('chaque retour est atteint, et par un seul défi', () {
      final parDefi = [
        for (final defi in DefiScene.values)
          {for (final (point, o) in photos) juger(defi, point, o)},
      ];
      expect(parDefi[0].intersection(parDefi[1]), isEmpty);
      expect(parDefi[0].union(parDefi[1]), RetourDefi.values.toSet());
      // Le second défi se réussit de deux façons.
      expect(
        [for (final r in parDefi) r.where((r) => r.reussi).length],
        [1, 2],
      );
    });

    test('au départ, aucun défi n’est réussi', () {
      expect(ouverturesScene, contains(ouvertureDepartScene));
      expect(ouvertures[ouvertureDepartScene], 5.6);
      for (final defi in DefiScene.values) {
        final r = juger(defi, pointDepartScene, ouvertureDepartScene);
        expect(r.reussi, isFalse, reason: defi.name);
      }
    });
  });

  test('images : un nom par photo, aucun pour une ouverture absente', () {
    expect(fichierScene(citron, 6), 'citron-06.webp');
    expect(fichierScene(entre, 15), 'entre-15.webp');
    expect(fichierScene(jardin, 21), 'jardin-21.webp');
    expect({for (final (p, o) in photos) fichierScene(p, o)}, hasLength(32));
    expect(() => fichierScene(citron, 7), throwsArgumentError);
  });
}
