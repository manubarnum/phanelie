import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/image_lineaire.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/outils/raw/extraits_raw.dart';
import 'package:phanelie/outils/raw/traitement_raw.dart';

/// Erreur de couleur moyenne du dématriçage [m] dans le carré de 32 px
/// centré sur [centre] : écart à la scène, une fois retiré l'écart de
/// luminosité commun aux trois canaux.
double faussesCouleurs(
  ImageLineaire scene,
  Dematricage m,
  (double, double) centre,
) {
  final d = dematricer(mosaique(scene), m);
  final x0 = (centre.$1.round() - 16).clamp(0, coteExtrait - 32);
  final y0 = (centre.$2.round() - 16).clamp(0, coteExtrait - 32);
  var somme = 0.0;
  for (var y = y0; y < y0 + 32; y++) {
    for (var x = x0; x < x0 + 32; x++) {
      final i = (y * coteExtrait + x) * 3;
      final e = [
        for (var c = 0; c < 3; c++) d.donnees[i + c] - scene.donnees[i + c],
      ];
      final moyenne = (e[0] + e[1] + e[2]) / 3;
      somme += e.map((v) => (v - moyenne).abs()).reduce((a, b) => a + b);
    }
  }
  return somme / (32 * 32 * 3);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<ExtraitRaw, ImageLineaire> scenes;
  setUpAll(() async => scenes = await chargerScenes());

  group('extraits', () {
    for (final e in ExtraitRaw.values) {
      test('${e.nom} : 256 px, valeurs de 0 à 0,75', () {
        final s = scenes[e]!;
        expect(s.largeur, coteExtrait);
        expect(s.hauteur, coteExtrait);
        for (final v in s.donnees) {
          expect(v, inInclusiveRange(0, expositionExtraits));
        }
        // Bien exposé : aucun photosite saturé.
        expect(partSatureeGris(s, 0), 0);
      });

      test('${e.nom} : fausses couleurs dans la zone de détails', () {
        final s = scenes[e]!;
        final voisin = faussesCouleurs(
          s,
          Dematricage.plusProcheVoisin,
          e.zoneDetails,
        );
        final bilineaire = faussesCouleurs(
          s,
          Dematricage.bilineaire,
          e.zoneDetails,
        );
        expect(bilineaire, greaterThan(0.005));
        expect(voisin, greaterThan(bilineaire));
      });
    }

    test('paysage : des nuages récupérables en RAW seulement', () {
      final s = scenes[ExtraitRaw.paysage]!;
      final jpeg = partEcretee(
        s,
        CasRawJpeg.hautesLumieres,
        FormatFichier.jpeg,
      );
      final raw = partEcretee(s, CasRawJpeg.hautesLumieres, FormatFichier.raw);
      expect(jpeg, greaterThan(0.05));
      expect(raw, lessThan(jpeg / 2));
    });

    test('paysage à +4 tiers : ni photosite saturé ni pixel écrêté dans le '
        'RAW, comme à la page 6 (E1)', () {
      final s = scenes[ExtraitRaw.paysage]!;
      expect(tiersPrise(CasRawJpeg.hautesLumieres), 4);
      expect(partSatureeGris(s, 4), 0);
      expect(partEcretee(s, CasRawJpeg.hautesLumieres, FormatFichier.raw), 0);
      // Au-delà, la page 1 montre bien la saturation.
      expect(partSatureeGris(s, 9), greaterThan(0.3));
    });

    test('paysage : une zone d’ombre très sombre', () {
      final s = scenes[ExtraitRaw.paysage]!;
      final (x, y) = ExtraitRaw.paysage.zoneOmbres!;
      final i = (y.round() * coteExtrait + x.round()) * 3;
      expect(s.donnees[i + 1], lessThan(0.04));
    });
  });

  group('demandes de vue', () {
    test('les paramètres sans effet sur la page sont neutralisés', () {
      final a = demandeVue(
        etape: EtapeRaw.matriceBayer,
        extrait: ExtraitRaw.paysage,
        tiers: 5,
        dosage: 0.3,
        correction: -2,
      );
      final b = demandeVue(
        etape: EtapeRaw.matriceBayer,
        extrait: ExtraitRaw.paysage,
      );
      expect(a, b);
      expect(
        demandeVue(
          etape: EtapeRaw.photosites,
          extrait: ExtraitRaw.paysage,
          tiers: 5,
        ),
        isNot(
          demandeVue(etape: EtapeRaw.photosites, extrait: ExtraitRaw.paysage),
        ),
      );
    });

    test('le réglage de balance ne compte qu’appliqué', () {
      DemandeVue d({required bool balance, required double k}) => demandeVue(
        etape: EtapeRaw.balanceEtCouleurs,
        extrait: ExtraitRaw.paysage,
        balance: balance,
        reglageK: k,
      );
      expect(d(balance: false, k: 3200), d(balance: false, k: 7000));
      expect(d(balance: true, k: 3200), isNot(d(balance: true, k: 7000)));
    });
  });

  group('calcul des vues', () {
    for (final etape in EtapeRaw.values) {
      test('${etape.name} : 256 × 256 pixels RVBA', () {
        final rgba = calculerVue(
          demandeVue(etape: etape, extrait: ExtraitRaw.paysage),
          scenes[ExtraitRaw.paysage]!,
        );
        expect(rgba.length, coteExtrait * coteExtrait * 4);
      });
    }

    test('photosites saturés : hachures rouges et blanches', () {
      final rgba = calculerVue(
        demandeVue(
          etape: EtapeRaw.photosites,
          extrait: ExtraitRaw.paysage,
          tiers: 9,
        ),
        scenes[ExtraitRaw.paysage]!,
      );
      // Haut du ciel : saturé à +3 IL.
      final p0 = 0, p2 = 2 * 4;
      expect(rgba.sublist(p0, p0 + 3), [255, 0, 0]);
      expect(rgba.sublist(p2, p2 + 3), [255, 255, 255]);
    });

    test('scène d’origine (appui long) : une seule clé pour les trois '
        'méthodes (E11)', () {
      DemandeVue vue(Dematricage? m, {bool avant = true}) => demandeVue(
        etape: EtapeRaw.dematricage,
        extrait: ExtraitRaw.briques,
        methode: m,
        avant: avant,
      );
      final cles = {
        for (final m in [null, ...Dematricage.values]) vue(m),
      };
      expect(cles, hasLength(1));
      // Sans l'appui long, chaque méthode garde sa vue.
      expect({
        for (final m in [null, ...Dematricage.values]) vue(m, avant: false),
      }, hasLength(3));
    });

    test('dégradés des ombres : une ligne de 256 px', () {
      for (final codage in NiveauxOmbres.values) {
        expect(pixelsDegrade(codage).length, 256 * 4);
      }
    });
  });
}
