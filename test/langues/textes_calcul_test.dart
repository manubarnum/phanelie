import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/calcul/soleil.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/commun/typographie.dart';
import 'package:phanelie/langues/textes_calcul.dart';

import '../commun/aide_widgets.dart';

const ins = espaceInsecable, fine = espaceFine, moins = signeMoins;

/// Raccourci : (ouverture, vitesse, ISO[, filtre]) en index.
Exposition e(int o, int v, int i, [int nd = 0]) => Exposition(o, v, i, nd);

void main() {
  test('outils, rubriques, collimateurs, lumières : des noms distincts', () {
    expect({
      for (final id in OutilId.values) nomOutil(textes, id),
    }, hasLength(OutilId.values.length));
    expect({
      for (final r in RubriqueId.values) nomRubrique(textes, r),
    }, hasLength(RubriqueId.values.length));
    expect({
      for (var i = 0; i < collimateurs.length; i++) nomCollimateur(textes, i),
    }, hasLength(9));
    expect({
      for (final p in PrereglageLumiere.values) nomLumiere(textes, p),
    }, hasLength(PrereglageLumiere.values.length));
  });

  test('nom d’un collimateur : sa place dans le cadre', () {
    for (final (i, c) in collimateurs.indexed) {
      final nom = nomCollimateur(textes, i);
      expect(nom.contains('haut'), c.y < 0.5, reason: nom);
      expect(nom.contains('bas'), c.y > 0.5, reason: nom);
      expect(nom.contains('gauche'), c.x < 0.5, reason: nom);
      expect(nom.contains('droite'), c.x > 0.5, reason: nom);
    }
    expect(nomCollimateur(textes, collimateurCentral), 'centre');
  });

  test('points cardinaux', () {
    expect(
      [for (final p in PointCardinal.values) abreviationCardinale(textes, p)],
      ['N', 'NE', 'E', 'SE', 'S', 'SO', 'O', 'NO'],
    );
  });

  group('Exposition', () {
    test('T25 : libelleEcart', () {
      expect(libelleEcart(textes, 0), 'Exposition correcte');
      expect(libelleEcart(textes, -2), 'Sous-exposée de 2/3${ins}IL');
      expect(libelleEcart(textes, -1), 'Sous-exposée de 1/3${ins}IL');
      expect(libelleEcart(textes, 3), 'Surexposée de 1${ins}IL');
      expect(libelleEcart(textes, 4), 'Surexposée de 1${ins}IL${ins}1/3');
      expect(libelleEcart(textes, 11), 'Surexposée de 3${ins}IL${ins}2/3');
      expect(libelleEcart(textes, -30), 'Sous-exposée de 10${ins}IL');
    });

    test('T26 : messageCompensation', () {
      expect(
        messageCompensation(textes, e(15, 12, 0), e(18, 15, 0)),
        'f/${gluon}8 → f/${gluon}11$ins: ${moins}1${ins}IL · donc '
        '1/250 → 1/125$ins: +1${ins}IL',
      );
      expect(
        messageCompensation(textes, e(15, 12, 0), e(16, 13, 0)),
        'f/${gluon}8 → f/${gluon}9$ins: ${moins}1/3${ins}IL · donc '
        '1/250 → 1/200$ins: +1/3${ins}IL',
      );
    });

    test('messageCompensation : réglage modifié cité en premier', () {
      // Sport a : la vitesse est modifiée, l'ouverture compense.
      expect(
        messageCompensation(
          textes,
          e(15, 12, 0),
          e(9, 6, 0),
          modifie: Reglage.vitesse,
        ),
        '1/250 → 1/1000$ins: ${moins}2${ins}IL · donc '
        'f/${gluon}8 → f/${gluon}4$ins: +2${ins}IL',
      );
      // ISO qui compense.
      expect(
        messageCompensation(textes, e(15, 12, 0), e(18, 12, 3)),
        'f/${gluon}8 → f/${gluon}11$ins: ${moins}1${ins}IL · donc '
        'ISO${ins}100 → ISO${ins}200$ins: +1${ins}IL',
      );
    });

    test('messageCompensation : aucun changement → chaîne vide', () {
      expect(messageCompensation(textes, e(15, 12, 0), e(15, 12, 0)), '');
    });

    test('messageCompensation : poses en secondes', () {
      // Architecture (T9) : ISO 3 200 → 100 (−5 IL), 1/125 → 1/4 (+5 IL).
      expect(
        messageCompensation(
          textes,
          e(15, 15, 15),
          e(15, 30, 0),
          modifie: Reglage.iso,
        ),
        'ISO${ins}3${fine}200 → ISO${ins}100$ins: ${moins}5${ins}IL · donc '
        '1/125 → 1/4$ins: +5${ins}IL',
      );
      // Dès 0,3 s, le message ajoute l'unité.
      expect(
        messageCompensation(textes, e(15, 30, 0), e(15, 31, 0)),
        '1/4 → 0,3${ins}s$ins: +1/3${ins}IL',
      );
    });
  });

  group('légende de partage', () {
    const signature = '\nPhanélie – révéler l’image';

    test('f/8 · 1/125 · ISO 100, avec la signature', () {
      expect(
        legendePartage(textes, const Exposition(15, 15, 0)),
        'f/8 · 1/125 · ISO${ins}100$signature',
      );
    });

    test('simulation : « (simulation) »', () {
      expect(
        legendePartage(textes, const Exposition(15, 15, 0), simulation: true),
        'f/8 · 1/125 · ISO${ins}100 (simulation)$signature',
      );
    });

    test('milliers et notation des ouvertures', () {
      final l = legendePartage(textes, const Exposition(6, 12, 12));
      expect(l, contains('f/2.8'));
      expect(l, contains('1/250'));
      expect(l, contains('ISO${ins}1${fine}600'));
    });

    test('poses longues : « s » dès 0,3 s', () {
      expect(
        legendePartage(textes, const Exposition(15, 30, 0)),
        contains('· 1/4 ·'),
      );
      expect(
        legendePartage(textes, const Exposition(15, 31, 0)),
        contains('· 0,3${ins}s ·'),
      );
      expect(
        legendePartage(textes, const Exposition(15, 45, 0)),
        contains('· 8${ins}s ·'),
      );
    });

    test('filtre ND : après l\'ISO, nommé comme dans le calculateur', () {
      expect(
        legendePartage(
          textes,
          const Exposition(15, 24, 6, 9),
          simulation: true,
        ),
        'f/8 · 1/15 · ISO${ins}400 · ND8 (simulation)$signature',
      );
      expect(
        legendePartage(textes, const Exposition(15, 15, 0, 15)),
        'f/8 · 1/125 · ISO${ins}100 · ND${ins}5${ins}IL$signature',
      );
    });

    test('filtre ND repris du calculateur : dans la légende de la photo', () {
      final r = ReglagesPhoto(ouverture: 8, dureeS: 1 / 125, iso: 400);
      final choisie = departSouhaite(
        r,
        ouverture: 15,
        vitesse: 24,
        filtreNd: 9,
      );
      expect(
        legendePhoto(textes, r, choisie),
        'f/8 · 1/15 · ISO${ins}400 · ND8 (simulation)$signature',
      );
    });

    test('effets appliqués : sans sujet détouré, f/1.8 n’est pas simulé', () {
      final r = ReglagesPhoto(ouverture: 1.8, dureeS: 1 / 125, iso: 250);
      final depart = r.versExposition();
      final p = parametresSimulation(r, depart);
      expect(p.rayonFlou, greaterThan(0));
      expect(p.neutre, isFalse);
      final sansSujet = p.effetsAppliques(flou: false, images: 1);
      expect(sansSujet.neutre, isTrue);
      expect(
        legendePhoto(textes, r, depart, effets: sansSujet),
        'f/1.8 · 1/125 · ISO${ins}250$signature',
      );
      // Sans rafale, une pose plus longue n'est pas simulée non plus.
      final pose = parametresSimulation(r, depart.copieAvec(vitesse: 27));
      expect(pose.images, greaterThan(1));
      expect(pose.effetsAppliques(flou: false, images: 0).images, 1);
    });

    test('photo sans effet : réglages réels ; sinon réglages choisis', () {
      final r = ReglagesPhoto(ouverture: 22.6, dureeS: 1 / 125, iso: 100);
      expect(
        legendePhoto(textes, r, r.versExposition()),
        'f/22 · 1/125 · ISO${ins}100$signature',
      );
      expect(
        legendePhoto(textes, r, const Exposition(24, 18, 0)),
        'f/22 · 1/60 · ISO${ins}100 (simulation)$signature',
      );
    });
  });
}
