import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/cles_preferences.dart';

void main() {
  test('clés distinctes, au format domaine.champ', () {
    expect(ClesPreferences.toutes.toSet(), hasLength(10));
    for (final cle in ClesPreferences.toutes) {
      expect(cle, matches(RegExp(r'^[a-z][A-Za-z]*\.[a-z][A-Za-z]*$')));
    }
  });

  test('valeurs publiées inchangées', () {
    expect(ClesPreferences.expositionPas, 'exposition.pas');
    expect(ClesPreferences.profondeurChampCapteur, 'profondeurChamp.capteur');
    expect(ClesPreferences.themeChoix, 'theme.choix');
    expect(ClesPreferences.langueChoix, 'langue.choix');
    expect(ClesPreferences.langueMentionsFermees, 'langue.mentionsFermees');
    expect(ClesPreferences.parcoursProgression, 'parcours.progression');
  });
}
