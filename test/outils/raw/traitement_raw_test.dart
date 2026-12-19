import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/outils/raw/extraits_raw.dart';
import 'package:phanelie/outils/raw/traitement_raw.dart';

void main() {
  group('extraits', () {
    for (final e in ExtraitRaw.values) {
      test('${e.nom} : 256 px, valeurs de 0 à 1 exclu', () {
        final s = e.scene();
        expect(s.largeur, coteExtrait);
        expect(s.hauteur, coteExtrait);
        for (final v in s.donnees) {
          expect(v, inInclusiveRange(0, 0.96));
        }
        // Bien exposé : aucun photosite saturé.
        expect(partSatureeGris(s, 0), 0);
      });
    }

    test('paysage : des nuages récupérables en RAW seulement', () {
      final s = ExtraitRaw.paysage.scene();
      final jpeg = partEcretee(
        s,
        CasRawJpeg.hautesLumieres,
        FormatFichier.jpeg,
      );
      final raw = partEcretee(s, CasRawJpeg.hautesLumieres, FormatFichier.raw);
      expect(jpeg, greaterThan(0.05));
      expect(raw, lessThan(jpeg / 2));
    });

    test('paysage : une zone d’ombre très sombre', () {
      final s = ExtraitRaw.paysage.scene();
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
      );
      // Haut du ciel : saturé à +3 IL.
      final p0 = 0, p2 = 2 * 4;
      expect(rgba.sublist(p0, p0 + 3), [255, 0, 0]);
      expect(rgba.sublist(p2, p2 + 3), [255, 255, 255]);
    });

    test('dégradés des ombres : une ligne de 256 px', () {
      expect(pixelsDegrade(8).length, 256 * 4);
    });
  });
}
