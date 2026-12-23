import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/outils/prise_de_vue/ecran_prise_de_vue.dart'
    as android;
import 'package:phanelie/outils/prise_de_vue/ecran_prise_de_vue_web.dart';

import '../../commun/aide_widgets.dart';

void main() {
  test('même constructeur que la version Android', () {
    // Réglages passés par l'outil Exposition, qui les donne tous.
    final versionAndroid = android.EcranPriseDeVue(
      origine: OrigineReglages.calculateur,
      ouverture: 15,
      vitesse: 12,
      ecartEnTiers: -3,
      filtreNd: 9,
    );
    const versionWeb = EcranPriseDeVue(
      origine: OrigineReglages.calculateur,
      ouverture: 15,
      vitesse: 12,
      ecartEnTiers: -3,
      filtreNd: 9,
    );
    expect(versionWeb.origine, versionAndroid.origine);
    expect(versionWeb.ouverture, versionAndroid.ouverture);
    expect(versionWeb.vitesse, versionAndroid.vitesse);
    expect(versionWeb.ecartEnTiers, versionAndroid.ecartEnTiers);
    expect(versionWeb.filtreNd, versionAndroid.filtreNd);
    expect(
      const EcranPriseDeVue().ecartEnTiers,
      android.EcranPriseDeVue().ecartEnTiers,
    );
    expect(
      const EcranPriseDeVue().filtreNd,
      android.EcranPriseDeVue().filtreNd,
    );
  });

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : renvoie à l’appli Android, texte ×2 compris', (
      tester,
    ) async {
      petitEcran(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: 2,
            maxScaleFactor: 2,
            child: const EcranPriseDeVue(),
          ),
        ),
      );
      expect(find.text('Prise de vue'), findsOneWidget);
      expect(find.text('Disponible dans l’appli Android'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
