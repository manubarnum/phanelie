import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/image_lineaire.dart';
import 'package:phanelie/calcul/retouche.dart';

ImageLineaire creer(int largeur, int hauteur, Float32List donnees) =>
    ImageLineaire(largeur: largeur, hauteur: hauteur, donnees: donnees);

/// Image unie : même valeur sur R, V et B.
ImageLineaire imageUnie(int largeur, int hauteur, double valeur) => creer(
  largeur,
  hauteur,
  Float32List(largeur * hauteur * 3)
    ..fillRange(0, largeur * hauteur * 3, valeur),
);

/// Image 16×16 à 0,2, colonnes x ≥ 11 à 0,8 (T16 à T18).
ImageLineaire imageDeuxBandes() {
  final donnees = Float32List(16 * 16 * 3);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      for (var c = 0; c < 3; c++) {
        donnees[(y * 16 + x) * 3 + c] = x >= 11 ? 0.8 : 0.2;
      }
    }
  }
  return creer(16, 16, donnees);
}

double px(ImageLineaire image, int x, int y, [int canal = 0]) =>
    image.donnees[(y * image.largeur + x) * 3 + canal];

void fixerPixel(ImageLineaire image, int x, int y, double valeur) {
  for (var c = 0; c < 3; c++) {
    image.donnees[(y * image.largeur + x) * 3 + c] = valeur;
  }
}

Masque masqueUni(int largeur, int hauteur, double poids) => Masque(
  largeur,
  hauteur,
  Float32List(largeur * hauteur)..fillRange(0, largeur * hauteur, poids),
);

Point<double> p(num x, num y) => Point<double>(x.toDouble(), y.toDouble());

void main() {
  group('masqueCercle', () {
    Masque cercle(double douceur) =>
        masqueCercle(p(10, 10), 10, douceur, largeur: 21, hauteur: 21);

    test('T1 cœur : poids 1', () {
      final m = cercle(0.5);
      expect(m.valeur(10, 10), closeTo(1, 1e-6));
      expect(m.valeur(15, 10), closeTo(1, 1e-6)); // d = 5 = rayon·(1 − 0,5)
    });

    test('T2 transition, d = 6 : t = 0,8 → 0,64 × 1,4 = 0,896', () {
      expect(cercle(0.5).valeur(16, 10), closeTo(0.896, 1e-4));
    });

    test('T3 transition, d = 8 : t = 0,4 → 0,16 × 2,2 = 0,352', () {
      expect(cercle(0.5).valeur(10, 18), closeTo(0.352, 1e-4));
    });

    test('T4 bord et dehors : poids 0', () {
      final m = cercle(0.5);
      expect(m.valeur(20, 10), closeTo(0, 1e-6)); // d = 10
      expect(m.valeur(0, 0), closeTo(0, 1e-6)); // d ≈ 14,1
    });

    test('T5 douceur 1, d = 5 : t = 0,5 → 0,25 × 2 = 0,5', () {
      final m = cercle(1);
      expect(m.valeur(15, 10), closeTo(0.5, 1e-4));
      expect(m.valeur(10, 10), closeTo(1, 1e-6));
    });

    test('T6 douceur 0 : bord net, sans division par zéro', () {
      final m = cercle(0);
      expect(m.valeur(19, 10), closeTo(1, 1e-6));
      expect(m.valeur(20, 10), closeTo(0, 1e-6));
    });

    test('T7 erreurs', () {
      expect(
        () => masqueCercle(p(1, 1), 0, 0.5, largeur: 4, hauteur: 4),
        throwsArgumentError,
      );
      expect(
        () => masqueCercle(p(1, 1), 2, 1.2, largeur: 4, hauteur: 4),
        throwsArgumentError,
      );
      expect(
        () => masqueCercle(p(1, 1), 2, -0.1, largeur: 4, hauteur: 4),
        throwsArgumentError,
      );
      expect(
        () => masqueCercle(p(1, 1), 2, 0.5, largeur: 0, hauteur: 4),
        throwsArgumentError,
      );
      expect(
        () => masqueDegrade(p(2, 2), p(2, 2), largeur: 4, hauteur: 4),
        throwsArgumentError,
      );
    });

    test('T7 bis erreurs complémentaires', () {
      expect(() => Masque(2, 2, Float32List(3)), throwsArgumentError);
      expect(() => sourceParDefaut(p(8, 8), 0, 16, 16), throwsArgumentError);
      expect(
        () =>
            masqueCercle(p(1, 1), double.infinity, 0.5, largeur: 4, hauteur: 4),
        throwsArgumentError,
      );
    });

    test('centre hors image : masque nul, sans exception', () {
      final m = masqueCercle(p(-50, -50), 5, 0.5, largeur: 8, hauteur: 8);
      expect(m.valeurs.every((v) => v == 0), isTrue);
    });
  });

  group('masqueDegrade', () {
    test('T8 extrémités : 0 % et 100 %', () {
      final m = masqueDegrade(p(0, 0), p(10, 0), largeur: 11, hauteur: 1);
      expect(m.valeur(0, 0), closeTo(0, 1e-6));
      expect(m.valeur(2, 0), closeTo(0.2, 1e-6));
      expect(m.valeur(5, 0), closeTo(0.5, 1e-6));
      expect(m.valeur(10, 0), closeTo(1, 1e-6));
    });

    test('T9 hors segment : (x − 2) / 4 borné', () {
      final m = masqueDegrade(p(2, 0), p(6, 0), largeur: 9, hauteur: 1);
      expect(m.valeur(0, 0), closeTo(0, 1e-6));
      expect(m.valeur(3, 0), closeTo(0.25, 1e-6));
      expect(m.valeur(4, 0), closeTo(0.5, 1e-6));
      expect(m.valeur(8, 0), closeTo(1, 1e-6));
    });

    test('T10 vertical inversé : (4 − y) / 4, constant sur chaque ligne', () {
      final m = masqueDegrade(p(0, 4), p(0, 0), largeur: 4, hauteur: 5);
      for (var x = 0; x < 4; x++) {
        expect(m.valeur(x, 4), closeTo(0, 1e-6));
        expect(m.valeur(x, 1), closeTo(0.75, 1e-6));
        expect(m.valeur(x, 0), closeTo(1, 1e-6));
      }
    });
  });

  group('masqueTrace', () {
    test('T11 maximum des cercles, jamais plus de 1', () {
      final m = masqueTrace(
        [p(10, 10), p(11, 10)],
        4,
        0.5,
        largeur: 21,
        hauteur: 21,
      );
      expect(m.valeur(10, 10), closeTo(1, 1e-6));
      expect(m.valeurs.every((v) => v <= 1), isTrue);
    });

    test('liste vide : masque nul', () {
      final m = masqueTrace([], 4, 0.5, largeur: 5, hauteur: 5);
      expect(m.valeurs.every((v) => v == 0), isTrue);
    });

    test('rayon nul : erreur', () {
      expect(
        () => masqueTrace([p(1, 1)], 0, 0.5, largeur: 5, hauteur: 5),
        throwsArgumentError,
      );
    });
  });

  group('appliquerGainLocal', () {
    test('T12 masque nul : image identique', () {
      final image = imageDeuxBandes();
      final sortie = appliquerGainLocal(image, masqueUni(16, 16, 0), 2);
      expect(sortie.donnees, equals(image.donnees));
    });

    test('T13 sortie = entrée × 2^(gain × poids)', () {
      final image = imageUnie(4, 4, 0.2);
      double resultat(double gain, double poids) =>
          px(appliquerGainLocal(image, masqueUni(4, 4, poids), gain), 1, 2, 1);
      expect(resultat(1, 1), closeTo(0.4, 1e-4));
      expect(resultat(1, 0.5), closeTo(0.2828, 1e-4)); // 0,2 × √2
      expect(resultat(-1, 1), closeTo(0.1, 1e-4));
      expect(resultat(-2, 0.5), closeTo(0.1, 1e-4)); // 0,2 × 2^−1
      expect(resultat(0, 1), closeTo(0.2, 1e-4));
    });

    test('T14 tailles différentes : erreur', () {
      expect(
        () => appliquerGainLocal(imageUnie(4, 4, 0.2), masqueUni(5, 4, 1), 1),
        throwsArgumentError,
      );
    });

    test('l\'image d\'entrée n\'est pas modifiée', () {
      final image = imageUnie(4, 4, 0.2);
      appliquerGainLocal(image, masqueUni(4, 4, 1), 1);
      expect(px(image, 0, 0), closeTo(0.2, 1e-6));
    });
  });

  group('corrigerTache', () {
    test('T15 tache sur fond uniforme → fond uniforme', () {
      final image = imageUnie(16, 16, 0.5);
      fixerPixel(image, 8, 8, 0.1);
      final sortie = corrigerTache(image, p(8, 8), 3, p(13, 8));
      for (final v in sortie.donnees) {
        expect(v, closeTo(0.5, 1e-6));
      }
      expect(px(image, 8, 8), closeTo(0.1, 1e-6)); // entrée intacte
    });

    test('T15 bis tache étendue dans le cœur (d ≤ 1,5) → fond uniforme', () {
      final image = imageUnie(16, 16, 0.5);
      for (var y = 7; y <= 9; y++) {
        for (var x = 7; x <= 9; x++) {
          fixerPixel(image, x, y, 0.1); // d ≤ √2 ≈ 1,41 ≤ 3 × 0,5
        }
      }
      final sortie = corrigerTache(image, p(8, 8), 3, p(13, 8));
      for (final v in sortie.donnees) {
        expect(v, closeTo(0.5, 1e-6));
      }
    });

    test('T15 ter tache dans la zone de fondu : seulement atténuée', () {
      final image = imageUnie(16, 16, 0.5);
      fixerPixel(image, 10, 8, 0.1); // d = 2 : t = 2/3, w = 20/27
      final sortie = corrigerTache(image, p(8, 8), 3, p(13, 8));
      expect(px(sortie, 10, 8), closeTo(0.3963, 1e-4));
    });

    test('T16 fondu : d = 3, w = 0,5 → 0,5 × 0,2 + 0,5 × 0,8 = 0,5', () {
      final sortie = corrigerTache(imageDeuxBandes(), p(8, 8), 4, p(13, 8));
      expect(px(sortie, 8, 5), closeTo(0.5, 1e-4));
    });

    test('T17 cœur (w = 1) et extérieur (w = 0)', () {
      final sortie = corrigerTache(imageDeuxBandes(), p(8, 8), 4, p(13, 8));
      expect(px(sortie, 8, 8), closeTo(0.8, 1e-6)); // lit x = 13
      expect(px(sortie, 6, 8), closeTo(0.8, 1e-6)); // d = 2, lit x = 11
      expect(px(sortie, 8, 12), closeTo(0.2, 1e-6)); // d = 4
    });

    test('T18 lecture hors image bornée au bord', () {
      final sortie = corrigerTache(imageDeuxBandes(), p(8, 8), 4, p(13, 8));
      expect(px(sortie, 11, 8), closeTo(0.8, 1e-6)); // lit x = 16 → 15
    });

    test('T19 source = centre : identique ; rayon 0 : erreur', () {
      final image = imageDeuxBandes();
      final sortie = corrigerTache(image, p(8, 8), 4, p(8, 8));
      expect(sortie.donnees, equals(image.donnees));
      expect(
        () => corrigerTache(image, p(8, 8), 0, p(13, 8)),
        throwsArgumentError,
      );
    });

    test('T20 source par défaut : à droite, sinon à gauche', () {
      // 8 + 3,5 × 2 = 15 ≤ 15 → droite ; 12 + 7 = 19 > 15 → gauche.
      final droite = sourceParDefaut(p(8, 8), 2, 16, 16);
      expect(droite.x, closeTo(13, 1e-9));
      expect(droite.y, closeTo(8, 1e-9));
      final gauche = sourceParDefaut(p(12, 8), 2, 16, 16);
      expect(gauche.x, closeTo(7, 1e-9));
      expect(gauche.y, closeTo(8, 1e-9));
    });
  });

  group('HistoriqueRetouches', () {
    final a = RetoucheDegrade(depart: p(0, 0), arrivee: p(1, 0), gainIL: -1);
    final b = RetoucheTache(centre: p(2, 2), rayon: 1, source: p(4, 2));

    test('T21 faire, annuler, refaire', () {
      final h = HistoriqueRetouches()
        ..faire(a)
        ..faire(b)
        ..annuler();
      expect(h.operations, [a]);
      expect(h.peutRefaire, isTrue);
      h.refaire();
      expect(h.operations, [a, b]);
      expect(h.peutRefaire, isFalse);
      expect(h.peutAnnuler, isTrue);
    });

    test('T22 une nouvelle opération efface « refaire »', () {
      final h = HistoriqueRetouches()
        ..faire(a)
        ..annuler()
        ..faire(b);
      expect(h.operations, [b]);
      expect(h.peutRefaire, isFalse);
    });

    test('T23 butées sans effet ni exception', () {
      final h = HistoriqueRetouches();
      h.annuler();
      h.refaire();
      expect(h.operations, isEmpty);
      expect(h.peutAnnuler, isFalse);
      expect(h.peutRefaire, isFalse);
      h.faire(a);
      h.refaire();
      expect(h.operations, [a]);
    });
  });

  group('appliquerRetouches', () {
    test('T24 liste vide : image identique', () {
      final image = imageDeuxBandes();
      expect(appliquerRetouches(image, []).donnees, equals(image.donnees));
    });

    test('T24 deux dégradés de −1 IL (poids 1 partout) : 0,4 → 0,1', () {
      final origine = imageUnie(4, 4, 0.4);
      // Tous les pixels sont au-delà de « arrivee » : poids 1 partout.
      final degrade = RetoucheDegrade(
        depart: p(-2, 0),
        arrivee: p(-1, 0),
        gainIL: -1,
      );
      final sortie = appliquerRetouches(origine, [degrade, degrade]);
      for (final v in sortie.donnees) {
        expect(v, closeTo(0.1, 1e-6));
      }
      expect(px(origine, 0, 0), closeTo(0.4, 1e-6)); // origine non modifiée
    });

    test('tache puis pinceau, dans l\'ordre', () {
      final origine = imageUnie(16, 16, 0.5);
      fixerPixel(origine, 8, 8, 0.1);
      final sortie = appliquerRetouches(origine, [
        RetoucheTache(centre: p(8, 8), rayon: 3, source: p(13, 8)),
        RetouchePinceau(points: [p(8, 8)], rayon: 2, douceur: 0, gainIL: 1),
      ]);
      expect(px(sortie, 8, 8), closeTo(1.0, 1e-6)); // 0,5 corrigé, puis +1 IL
      expect(px(sortie, 0, 0), closeTo(0.5, 1e-6)); // hors du trait
    });
  });
}
