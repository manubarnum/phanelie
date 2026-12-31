import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/scenes_3d.dart';
import 'package:phanelie/outils/scenes_3d/textes_scenes_3d.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';
const gluon = '\u2060';

void main() {
  test('un texte par retour, tous différents', () {
    final retours = {for (final r in RetourDefi.values) texteRetour(textes, r)};
    expect(retours, hasLength(RetourDefi.values.length));
    for (final r in RetourDefi.values) {
      expect(
        texteRetour(textes, r).startsWith('Réussi$ins!'),
        r.reussi,
        reason: r.name,
      );
    }
    expect(
      texteRetour(textes, RetourDefi.deuxNetsReussi),
      contains('1/30${ins}s$ins:'),
    );
    expect(
      texteRetour(textes, RetourDefi.deuxNetsEntreReussi),
      endsWith('f/${gluon}8 suffit, à 1/125${ins}s.'),
    );
    expect(aideDiffraction(textes), startsWith('À f/${gluon}16, '));
  });

  test('image décrite à TalkBack : d’accord avec le calcul', () {
    // Ce que dit chaque texte : citron, tasse, jardin nets ou non.
    final dits = {
      textes.sceneEtatCitron: (true, false, false),
      textes.sceneEtatEntre: (false, false, false),
      textes.sceneEtatTasse: (false, true, false),
      textes.sceneEtatJardin: (false, false, true),
      textes.sceneEtatCitronTasse: (true, true, false),
    };
    for (final point in PointScene.values) {
      for (final o in ouverturesScene) {
        expect(dits[etatScene(textes, point, o)], (
          netScene(point, o, SujetScene.citron),
          netScene(point, o, SujetScene.tasse),
          netScene(point, o, SujetScene.jardin),
        ), reason: '${point.name}, index $o');
      }
    }
  });
}
