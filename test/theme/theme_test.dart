import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart' show EtatExposition;
import 'package:phanelie/theme/couleurs.dart';
import 'package:phanelie/theme/styles.dart';
import 'package:phanelie/theme/theme.dart';

/// Rapport de contraste WCAG entre deux couleurs opaques.
double contraste(Color a, Color b) {
  final la = a.computeLuminance() + 0.05;
  final lb = b.computeLuminance() + 0.05;
  return max(la, lb) / min(la, lb);
}

void main() {
  const palettes = {
    'jour': CouleursPhanelie.jour,
    'nuit': CouleursPhanelie.nuit,
  };

  for (final MapEntry(key: nom, value: c) in palettes.entries) {
    group('Contrastes, thème $nom', () {
      test('textes ≥ 4,5:1 sur le fond et sur les cartes', () {
        final textes = {
          'textePrincipal': c.textePrincipal,
          'texteSecondaire': c.texteSecondaire,
          'accentTexte': c.accentTexte,
          'etatCorrecte': c.etatCorrecte,
          'etatSousExposee': c.etatSousExposee,
          'etatSurexposee': c.etatSurexposee,
          'etatLimite': c.etatLimite,
        };
        for (final MapEntry(key: role, value: couleur) in textes.entries) {
          expect(
            contraste(couleur, c.fond),
            greaterThanOrEqualTo(4.5),
            reason: '$role sur fond',
          );
          expect(
            contraste(couleur, c.surface),
            greaterThanOrEqualTo(4.5),
            reason: '$role sur surface',
          );
        }
        expect(contraste(c.boutonTexte, c.boutonFond), greaterThan(4.5));
      });

      test('colorScheme.primary ≥ 4,5:1 sur le fond et sur les cartes', () {
        // Material l'emploie pour les icônes, champs, interrupteurs, sabliers.
        final primary =
            (nom == 'jour' ? themeJour : themeNuit).colorScheme.primary;
        expect(contraste(primary, c.fond), greaterThanOrEqualTo(4.5));
        expect(contraste(primary, c.surface), greaterThanOrEqualTo(4.5));
      });

      test('graphismes ≥ 3:1 sur le fond et sur les cartes', () {
        for (final couleur in [c.trait, c.accent, c.graphisme]) {
          expect(contraste(couleur, c.fond), greaterThanOrEqualTo(3));
          expect(contraste(couleur, c.surface), greaterThanOrEqualTo(3));
        }
      });
    });
  }

  test('cerne d’un tracé sur une photo : blanc le jour, noir la nuit', () {
    expect(cerneContraste(CouleursPhanelie.jour.accent), Colors.white);
    expect(cerneContraste(CouleursPhanelie.nuit.accent), Colors.black);
  });

  test('contrastes annoncés par la charte', () {
    const j = CouleursPhanelie.jour;
    const n = CouleursPhanelie.nuit;
    expect(contraste(j.textePrincipal, j.fond), closeTo(15.3, 0.06));
    expect(contraste(j.texteSecondaire, j.fond), closeTo(9.6, 0.06));
    expect(contraste(j.trait, j.fond), closeTo(4.1, 0.06));
    expect(contraste(j.accent, j.fond), closeTo(5.6, 0.06));
    expect(contraste(n.textePrincipal, n.fond), closeTo(16.9, 0.06));
    expect(contraste(n.texteSecondaire, n.fond), closeTo(6.9, 0.06));
    expect(contraste(n.trait, n.fond), closeTo(4.4, 0.06));
    expect(contraste(n.accent, n.fond), closeTo(6.6, 0.06));
    expect(contraste(n.graphisme, n.fond), closeTo(4.3, 0.06));
  });

  test('polices et tailles de la charte', () {
    final s = themeJour.extension<StylesPhanelie>()!;
    final attendus = {
      s.titreEcran: (policeTitres, 24.0),
      s.sousTitre: (policeTitres, 18.0),
      s.corps: (policeTextes, 16.0),
      s.legende: (policeTextes, 13.0),
      s.valeurReglage: (policeValeurs, 28.0),
      s.valeurReglageGrande: (policeValeurs, 32.0),
      s.annotation: (policeAnnotations, 24.0),
    };
    for (final MapEntry(key: style, value: attendu) in attendus.entries) {
      expect((style.fontFamily, style.fontSize), attendu);
      // Sans graisse explicite, Mono s'afficherait en 200 et Fraunces en 900.
      expect(
        style.fontVariations!.map((v) => v.axis),
        contains('wght'),
        reason: '$attendu',
      );
    }
  });

  test('boutons (labelLarge) : graisse 600 fixée sur l’axe wght', () {
    for (final theme in [themeJour, themeNuit]) {
      final style = theme.textTheme.labelLarge!;
      expect(style.fontFamily, policeTextes);
      expect(style.fontWeight, FontWeight.w600);
      expect(
        style.fontVariations!.map((v) => (v.axis, v.value)),
        contains(('wght', 600.0)),
      );
    }
  });

  test('olive réservé aux boutons pleins, curseurs réglés en glissant', () {
    for (final theme in [themeJour, themeNuit]) {
      final c = theme.extension<CouleursPhanelie>()!;
      final bouton = theme.filledButtonTheme.style!;
      expect(bouton.backgroundColor!.resolve({}), c.boutonFond);
      expect(bouton.foregroundColor!.resolve({}), c.boutonTexte);
      expect(theme.colorScheme.primary, c.accentTexte);
      expect(theme.progressIndicatorTheme.color, c.accentTexte);
      expect(theme.sliderTheme.allowedInteraction, SliderInteraction.slideOnly);
      expect(theme.sliderTheme.inactiveTrackColor, c.trait);
    }
  });

  test('passage du jour à la nuit : interpolation aux bornes', () {
    const j = CouleursPhanelie.jour;
    const n = CouleursPhanelie.nuit;
    expect(j.lerp(n, 0).fond, j.fond);
    expect(j.lerp(n, 1).fond, n.fond);
    expect(j.lerp(n, 1).heureBleue, n.heureBleue);
  });

  test('couleur de chaque état d\'exposition', () {
    for (final c in [CouleursPhanelie.jour, CouleursPhanelie.nuit]) {
      expect(c.couleurEtat(EtatExposition.correcte), c.etatCorrecte);
      expect(c.couleurEtat(EtatExposition.sousExposee), c.etatSousExposee);
      expect(c.couleurEtat(EtatExposition.surexposee), c.etatSurexposee);
    }
  });

  testWidgets('accès au thème et animations réduites', (tester) async {
    late CouleursPhanelie couleurs;
    late StylesPhanelie styles;
    late Duration normale, reduite;
    Widget sonde({required bool reduire}) => MaterialApp(
      theme: themeNuit,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduire),
        child: Builder(
          builder: (context) {
            couleurs = context.couleurs;
            styles = context.styles;
            if (reduire) {
              reduite = context.dureeAnimation(dureeAnimationJauge);
            } else {
              normale = context.dureeAnimation(dureeAnimationJauge);
            }
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(sonde(reduire: false));
    expect(couleurs, CouleursPhanelie.nuit);
    expect(styles.valeurReglage.fontFamily, policeValeurs);
    expect(normale, const Duration(milliseconds: 200));
    await tester.pumpWidget(sonde(reduire: true));
    expect(reduite, Duration.zero);
  });

  test('même densité sur ordinateur (version web) que sous Android', () {
    for (final t in [themeJour, themeNuit]) {
      expect(t.visualDensity, VisualDensity.standard);
      expect(t.materialTapTargetSize, MaterialTapTargetSize.padded);
    }
  });
}
