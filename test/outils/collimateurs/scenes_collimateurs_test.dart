import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/outils/collimateurs/photos_defi.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/vue_trois_plans.dart';

void main() {
  // Chaque scène, et la plus grande ouverture qu'on peut y choisir.
  for (final (s, plusOuvert) in [
    (sceneBranche, 6), // f/2.8
    for (final photo in photosDefi) (photo.scene, photo.scene.ouverture),
  ]) {
    test('${s.id} : plans du plus proche au plus loin, neuf plans visés, un '
        'collimateur au moins sur le sujet, jamais le sujet en Auto', () {
      final distances = [for (final p in s.plans) p.distanceM];
      expect(distances, hasLength(3));
      expect(distances, [...distances]..sort());
      expect(s.planVise, hasLength(collimateurs.length));
      for (final plan in s.planVise) {
        expect(plan, inInclusiveRange(0, s.plans.length - 1));
      }
      expect(s.planVise, contains(s.planSujet));
      expect(
        faireLePoint(s, ChoixCollimateur.auto, collimateurCentral).plan,
        isNot(s.planSujet),
      );
    });

    test('${s.id} : le fond perdu couvre le plus grand flou', () {
      for (final net in s.plans) {
        for (final autre in s.plans) {
          final tache = tacheRelative(
            s.focaleMm,
            nombreOuvertureExact(plusOuvert),
            net.distanceM * 1000,
            autre.distanceM * 1000,
            largeurCapteurMm: s.largeurCapteurMm,
          );
          // Près de trois écarts types (tache / 4) : au-delà, plus rien ne
          // se voit.
          expect(
            VueTroisPlans.fondPerdu,
            greaterThan(2.9 * tache / 4),
            reason: 'point à ${net.distanceM} m, ${autre.distanceM} m',
          );
        }
      }
    });
  }

  test('branche : quel que soit le plan net, les deux autres sont flous de '
      'f/2.8 à f/22', () {
    final cercle = cercleConfusionMm(1);
    for (final net in sceneBranche.plans) {
      for (final autre in sceneBranche.plans) {
        for (var i = 6; i <= 24; i++) {
          expect(
            estNet(
              sceneBranche.focaleMm,
              nombreOuvertureExact(i),
              cercle,
              net.distanceM * 1000,
              autre.distanceM * 1000,
            ),
            autre == net,
            reason:
                'point à ${net.distanceM} m, ${autre.distanceM} m, index $i',
          );
        }
      }
    }
  });
}
