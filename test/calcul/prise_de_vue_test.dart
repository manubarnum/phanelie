import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/prise_de_vue.dart';

const ins = '\u00A0';
const fine = '\u202F';

void main() {
  group('index les plus proches des valeurs réelles', () {
    test('vitesse : 1/60 → 18, 1/50 → 19, 1/1000 → 6', () {
      expect(indexVitesseProche(1 / 60), 18);
      expect(indexVitesseProche(1 / 50), 19);
      expect(indexVitesseProche(1 / 1000), 6);
    });

    test('vitesse bornée : 1/10 000 → 0, 60 s → 51', () {
      expect(indexVitesseProche(1 / 10000), 0);
      expect(indexVitesseProche(60), 51);
    });

    test('ouverture : f/1.8 → 2, f/2 → 3, f/5.6 → 12, f/1.2 → 0', () {
      expect(indexOuvertureProche(1.8), 2);
      expect(indexOuvertureProche(2.0), 3);
      expect(indexOuvertureProche(5.6), 12);
      expect(indexOuvertureProche(1.2), 0);
    });

    test('ISO : 100 → 0, 320 → 5, 1 000 → 10, 50 → 0, 25 600 → 24', () {
      expect(indexIsoProche(100), 0);
      expect(indexIsoProche(320), 5);
      expect(indexIsoProche(1000), 10);
      expect(indexIsoProche(50), 0);
      expect(indexIsoProche(25600), 24);
    });

    test('valeur invalide : ArgumentError', () {
      expect(() => indexVitesseProche(0), throwsArgumentError);
      expect(() => indexIsoProche(-1), throwsArgumentError);
      expect(() => indexOuvertureProche(double.nan), throwsArgumentError);
      expect(() => indexVitesseProche(double.infinity), throwsArgumentError);
    });

    test('isoExact : 100 × 2^(index / 3)', () {
      expect(isoExact(0), closeTo(100, 1e-9));
      expect(isoExact(6), closeTo(400, 1e-9));
      expect(isoExact(24), closeTo(25600, 1e-6));
      expect(() => isoExact(25), throwsArgumentError);
    });
  });

  group('ReglagesPhoto', () {
    test('depuisValeurs : null si une valeur manque ou n\'a pas de sens', () {
      expect(ReglagesPhoto.depuisValeurs(ouverture: 1.8, dureeS: 0.01), isNull);
      expect(
        ReglagesPhoto.depuisValeurs(ouverture: 1.8, dureeS: 0, iso: 100),
        isNull,
      );
      expect(
        ReglagesPhoto.depuisValeurs(ouverture: -2, dureeS: 0.01, iso: 100),
        isNull,
      );
      expect(
        ReglagesPhoto.depuisValeurs(
          ouverture: 1.8,
          dureeS: double.nan,
          iso: 100,
        ),
        isNull,
      );
      final r = ReglagesPhoto.depuisValeurs(
        ouverture: 1.8,
        dureeS: 0.008,
        iso: 125,
      )!;
      expect(r.iso, 125.0);
    });

    test('constructeur : valeur invalide → ArgumentError', () {
      expect(
        () => ReglagesPhoto(ouverture: 0, dureeS: 0.01, iso: 100),
        throwsArgumentError,
      );
    });

    test('versExposition : index les plus proches', () {
      final r = ReglagesPhoto(ouverture: 1.8, dureeS: 1 / 15, iso: 800);
      expect(r.versExposition(), const Exposition(2, 24, 9));
    });

    test('écart nul au départ, dans les tables', () {
      final r = ReglagesPhoto(ouverture: 1.8, dureeS: 1 / 15, iso: 800);
      expect(r.ecartEnTiers(r.versExposition()), 0);
      // f/1.8 → f/2.8 : −4 tiers.
      expect(r.ecartEnTiers(const Exposition(6, 24, 9)), -4);
    });

    test('hors tables : f/1.8, 1/8000, ISO 50 → écart +6 au départ', () {
      final r = ReglagesPhoto(ouverture: 1.8, dureeS: 1 / 8000, iso: 50);
      expect(r.versExposition(), const Exposition(2, 0, 0));
      expect(r.ecartEnTiers(r.versExposition()), 6);
    });
  });

  group('departSouhaite', () {
    final reel = ReglagesPhoto(ouverture: 8, dureeS: 1 / 125, iso: 400);

    test('sans consigne : réglages de la photo', () {
      expect(departSouhaite(reel), const Exposition(15, 15, 6));
    });

    test(
      'sous ISO 100 (plein jour) : l\'ouverture rend la lumière en trop',
      () {
        // Le départ a l'exposition de la photo : rien n'est surexposé.
        for (final (dureeS, iso, ouverture) in [
          (1 / 1264, 50.0, 5), // f/2.5, 1/1250 s
          (1 / 5057, 50.0, 6), // f/2.8, 1/4000 s
          (1 / 1307, 25.0, 8), // f/3.5, 1/1250 s
        ]) {
          final photo = ReglagesPhoto(ouverture: 1.8, dureeS: dureeS, iso: iso);
          final e = departSouhaite(photo);
          expect(e.ouverture, ouverture, reason: '$photo');
          expect(e.iso, 0, reason: '$photo');
          expect(photo.ecartEnTiers(e), 0, reason: '$photo');
        }
      },
    );

    test('ouverture imposée : l\'ISO compense', () {
      final e = departSouhaite(reel, ouverture: 12);
      expect(e, const Exposition(12, 15, 3));
      expect(reel.ecartEnTiers(e), 0);
    });

    test('écart demandé : +2 tiers', () {
      final e = departSouhaite(reel, vitesse: 18, ecartEnTiers: 2);
      expect(reel.ecartEnTiers(e), 2);
    });

    test('ISO borné à sa table', () {
      final e = departSouhaite(reel, ouverture: 0);
      expect(e.iso, 0);
      expect(reel.ecartEnTiers(e), greaterThan(0));
    });

    test('filtre ND8 compensé par la vitesse : l\'ISO garde l\'exposition', () {
      // f/8, 1/15 s avec ND8 (9 tiers) = f/8, 1/125 s sans filtre.
      final e = departSouhaite(reel, ouverture: 15, vitesse: 24, filtreNd: 9);
      expect(e, const Exposition(15, 24, 6, 9));
      expect(reel.ecartEnTiers(e), 0);
      // Sans le filtre, l'ISO bute au minimum : 3 tiers de lumière en trop.
      expect(
        reel.ecartEnTiers(departSouhaite(reel, ouverture: 15, vitesse: 24)),
        3,
      );
    });

    test('index hors table : ArgumentError', () {
      expect(() => departSouhaite(reel, filtreNd: -1), throwsArgumentError);
      expect(() => departSouhaite(reel, ouverture: 25), throwsArgumentError);
      expect(() => departSouhaite(reel, vitesse: -1), throwsArgumentError);
    });
  });

  group('rafale (images du viseur à 1/30 s)', () {
    test('même vitesse : 1 image', () {
      expect(nombreImagesRafale(18, 18), 1);
    });

    test('pose plus longue : durée ÷ 1/30 s, arrondie', () {
      // 1/16 s × 30 = 1,875 → 2
      expect(nombreImagesRafale(24, 18), 2);
      // 0,0248 s × 30 = 0,74 → au moins 1
      expect(nombreImagesRafale(20, 18), 1);
      // 1/4 s × 30 = 7,5 → 8
      expect(nombreImagesRafale(30, 18), 8);
    });

    test('plafond : 16 images', () {
      expect(nombreImagesRafale(36, 18), nombreImagesMax);
      expect(nombreImagesRafale(51, 0), nombreImagesMax);
      expect(nombreImagesRafale(36, 18, plafond: 4), 4);
    });

    test('plus rapide que la réelle : 1 image, non simulable', () {
      expect(nombreImagesRafale(15, 18), 1);
      expect(estSimulable(15, 18), isFalse);
      expect(estSimulable(18, 18), isTrue);
      expect(estSimulable(24, 18), isTrue);
    });

    test('hors table : ArgumentError', () {
      expect(() => nombreImagesRafale(-1, 18), throwsArgumentError);
      expect(() => nombreImagesRafale(52, 18), throwsArgumentError);
      expect(() => estSimulable(18, 52), throwsArgumentError);
    });
  });

  group('poses courtes (E7)', () {
    test('1/8 s : 4 images ; 1/30 s : une seule, rien ne change', () {
      expect(nombreImagesRafale(27, 6), 4);
      expect(nombreImagesRafale(21, 6), 1);
    });

    test('pose simulable la plus courte : 1/15 s, 1/6 s à 0,1 s par image', () {
      expect(vitessePoseLongueMin(), 24);
      expect(vitesses[24], '1/15');
      expect(nombreImagesRafale(24, 6), 2);
      expect(vitessePoseLongueMin(dureeImageS: 0.1), 28);
      expect(vitesses[28], '1/6');
    });
  });

  group('durée mesurée des images du viseur (E5)', () {
    test('8 images à 0,1 s pour 0,8 s de pose', () {
      // 0,8 s = index 35 ; à 30 images par seconde, il en faudrait 24.
      expect(nombreImagesRafale(35, 15, plafond: 99, dureeImageS: 0.1), 8);
      expect(nombreImagesRafale(35, 15, plafond: 99), 24);
      final reel = ReglagesPhoto(ouverture: 8, dureeS: 1 / 125, iso: 100);
      final p = parametresSimulation(
        reel,
        reel.versExposition().copieAvec(vitesse: 35),
        dureeImageS: 0.1,
      );
      expect(p.images, 8);
      expect(p.dureeSimuleeS, closeTo(0.8, 1e-9));
      expect(p.rafalePlafonnee, isFalse);
    });

    test('mesure : 16 images en 1,5 s → 0,1 s ; bornée ; null sous 2', () {
      expect(
        dureeImageMesuree(const Duration(milliseconds: 1500), 16),
        closeTo(0.1, 1e-9),
      );
      expect(dureeImageMesuree(const Duration(seconds: 30), 16), 0.25);
      expect(dureeImageMesuree(Duration.zero, 16), closeTo(1 / 120, 1e-12));
      expect(dureeImageMesuree(const Duration(seconds: 1), 1), isNull);
    });
  });

  group('flou, gain et grain', () {
    test('intensité du flou : 1 à f/1.4, 0,78 à f/1.8, 0 à f/22', () {
      expect(intensiteFlouOptique(0), closeTo(1, 1e-9));
      // (0,5612 − 0,0442) / (0,7071 − 0,0442)
      expect(intensiteFlouOptique(2), closeTo(0.78, 0.005));
      expect(intensiteFlouOptique(24), closeTo(0, 1e-9));
      expect(intensiteFlouOptique(12), greaterThan(intensiteFlouOptique(15)));
    });

    test('rayon du flou : 2,5 % du grand côté à f/1.4', () {
      expect(rayonFlou(0), closeTo(rayonFlouMax, 1e-12));
      expect(rayonFlou(24), closeTo(0, 1e-12));
      expect(() => rayonFlou(25), throwsArgumentError);
    });

    test('gain d\'exposition : 2^(écart / 3)', () {
      expect(gainExposition(0), closeTo(1, 1e-9));
      expect(gainExposition(3), closeTo(2, 1e-9));
      expect(gainExposition(-3), closeTo(0.5, 1e-9));
      expect(gainExposition(9), closeTo(8, 1e-9));
      expect(gainExposition(1), closeTo(1.2599, 1e-4));
      expect(gainExposition(2), closeTo(1.5874, 1e-4));
      expect(gainExposition(-2), closeTo(0.6300, 1e-4));
    });

    test('écart puis gain : 1/60 contre 1/125 → ×2', () {
      final ecart = const Exposition(
        15,
        18,
        0,
      ).ecartEnTiers(const Exposition(15, 15, 0));
      expect(ecart, 3);
      expect(gainExposition(ecart), closeTo(2, 1e-9));
    });

    test('gain ISO : ISO exact ÷ ISO réel', () {
      expect(gainIso(6, 100), closeTo(4, 1e-9));
      expect(gainIso(0, 400), closeTo(0.25, 1e-9));
      expect(gainIso(5, isoExact(5)), closeTo(1, 1e-9));
      expect(() => gainIso(0, 0), throwsArgumentError);
    });

    test('grain : 0 à ISO 100, 0,5 à ISO 1 600, 1 à ISO 25 600', () {
      expect(intensiteGrain(0, 100), closeTo(0, 1e-9));
      expect(intensiteGrain(12, 100), closeTo(0.5, 1e-9));
      expect(intensiteGrain(24, 100), closeTo(1, 1e-9));
    });

    test('grain : rien sous l\'ISO réel, borné à 1', () {
      expect(intensiteGrain(0, 800), 0);
      expect(intensiteGrain(24, 50), 1);
    });
  });

  group('parametresSimulation', () {
    final reel = ReglagesPhoto(ouverture: 1.8, dureeS: 1 / 15, iso: 800);

    test('départ, photo à 1/15 : pas de rafale (E1)', () {
      final p = parametresSimulation(reel, reel.versExposition());
      expect(p.images, 1);
      expect(p.ecartEnTiers, 0);
      expect(p.gain, closeTo(1, 1e-9));
      expect(p.grain, 0);
      expect(p.vitesseNonSimulable, isFalse);
      expect(p.rafalePlafonnee, isFalse);
      // f/1.8 : le flou d'un reflex à cette ouverture est simulé.
      expect(p.rayonFlou, closeTo(rayonFlou(2), 1e-12));
    });

    test('même photo, pose choisie 1/8 : 0,125 s × 30 = 3,75 → 4', () {
      final p = parametresSimulation(reel, const Exposition(2, 27, 9));
      expect(p.images, 4);
      expect(p.dureeSimuleeS, closeTo(4 / 30, 1e-12));
      expect(p.ecartEnTiers, 3);
    });

    test('pose de 2 s : rafale plafonnée', () {
      final p = parametresSimulation(reel, const Exposition(2, 39, 9));
      expect(p.images, nombreImagesMax);
      expect(p.rafalePlafonnee, isTrue);
    });

    test('pose plus courte : non simulable', () {
      final p = parametresSimulation(reel, const Exposition(2, 21, 9));
      expect(p.vitesseNonSimulable, isTrue);
      expect(p.images, 1);
    });

    test('ISO 250 réel (251,98 dans la table) : aucun grain au départ', () {
      final r = ReglagesPhoto(ouverture: 8, dureeS: 1 / 125, iso: 250);
      final depart = r.versExposition();
      final p = parametresSimulation(r, depart);
      expect(p.grain, 0);
      // Sans flou (aucun sujet), rien n'est simulé.
      expect(p.effetsAppliques(flou: false, images: 1).neutre, isTrue);
      final plus = depart.copieAvec(iso: depart.iso + 1);
      expect(parametresSimulation(r, plus).grain, greaterThan(0));
    });

    test('ISO plus haut : grain ajouté', () {
      final p = parametresSimulation(reel, const Exposition(2, 24, 15));
      expect(p.grain, closeTo(grainMax * 0.25, 1e-9));
    });

    test('neutre : réglages de la photo à f/22', () {
      final r = ReglagesPhoto(ouverture: 22.6, dureeS: 1 / 125, iso: 100);
      expect(parametresSimulation(r, r.versExposition()).neutre, isTrue);
      expect(
        parametresSimulation(r, r.versExposition().copieAvec(iso: 3)).neutre,
        isFalse,
      );
    });
  });

  group('légende de partage', () {
    const signature = '\n$signatureLegende';

    test('f/8 · 1/125 · ISO 100, avec la signature', () {
      expect(
        legendePartage(const Exposition(15, 15, 0)),
        'f/8 · 1/125 · ISO${ins}100$signature',
      );
    });

    test('simulation : « (simulation) »', () {
      expect(
        legendePartage(const Exposition(15, 15, 0), simulation: true),
        'f/8 · 1/125 · ISO${ins}100 (simulation)$signature',
      );
    });

    test('milliers et notation des ouvertures', () {
      final l = legendePartage(const Exposition(6, 12, 12));
      expect(l, contains('f/2.8'));
      expect(l, contains('1/250'));
      expect(l, contains('ISO${ins}1${fine}600'));
    });

    test('poses longues : « s » dès 0,3 s', () {
      expect(legendePartage(const Exposition(15, 30, 0)), contains('· 1/4 ·'));
      expect(
        legendePartage(const Exposition(15, 31, 0)),
        contains('· 0,3${ins}s ·'),
      );
      expect(
        legendePartage(const Exposition(15, 45, 0)),
        contains('· 8${ins}s ·'),
      );
    });

    test('filtre ND : après l\'ISO, nommé comme dans le calculateur', () {
      expect(
        legendePartage(const Exposition(15, 24, 6, 9), simulation: true),
        'f/8 · 1/15 · ISO${ins}400 · ND8 (simulation)$signature',
      );
      expect(
        legendePartage(const Exposition(15, 15, 0, 15)),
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
        legendePhoto(r, choisie),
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
        legendePhoto(r, depart, effets: sansSujet),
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
        legendePhoto(r, r.versExposition()),
        'f/22 · 1/125 · ISO${ins}100$signature',
      );
      expect(
        legendePhoto(r, const Exposition(24, 18, 0)),
        'f/22 · 1/60 · ISO${ins}100 (simulation)$signature',
      );
    });
  });

  group('erreur du détourage', () {
    test('« Waiting for the subject segmentation optional module » : '
        'module attendu', () {
      expect(
        etatApresErreurDetourage(
          Exception(
            'Waiting for the subject segmentation optional module to be '
            'downloaded. Please wait.',
          ),
        ),
        EtatDetourage.indisponible,
      );
    });

    test('toute autre erreur : échec, sans parler du module', () {
      for (final erreur in [
        Exception(
          'java.lang.NoSuchMethodException: com.google.mlkit.common.'
          'internal.CommonComponentRegistrar.<init> []',
        ),
        const FormatException('JPEG illisible'),
        // Le mot « module » seul ne suffit pas.
        Exception('Failed to load module'),
      ]) {
        expect(etatApresErreurDetourage(erreur), EtatDetourage.echec);
      }
    });
  });
}
