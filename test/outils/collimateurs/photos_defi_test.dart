import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/licences.dart';
import 'package:phanelie/app/textes_accueil.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/langues/textes_calcul.dart';
import 'package:phanelie/outils/collimateurs/photo_plans.dart';
import 'package:phanelie/outils/collimateurs/photos_defi.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/vue_trois_plans.dart';

import '../../commun/aide_widgets.dart';

/// Un calque décodé : ses dimensions et ses pixels RVBA.
typedef Calque = ({int largeur, int hauteur, ByteData pixels});

Future<Calque> lire(String chemin) async {
  final codec = await ui.instantiateImageCodec(File(chemin).readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  final calque = (
    largeur: image.width,
    hauteur: image.height,
    pixels: (await image.toByteData())!,
  );
  image.dispose();
  return calque;
}

/// Opacité (0 à 255) au point ([x], [y]), en px du calque.
int opacite(Calque c, num x, num y) =>
    c.pixels.getUint8((y.round() * c.largeur + x.round()) * 4 + 3);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('trois photos ; au 200 mm et à f/4', () {
    expect(
      [for (final p in photosDefi) p.scene.id],
      ['cloture', 'riziere', 'drapeaux'],
    );
    for (final p in photosDefi) {
      expect((p.scene.focaleMm, p.scene.ouverture), (200, 9));
    }
  });

  for (final photo in [photoBranche, ...photosDefi]) {
    final s = photo.scene;

    test('${s.id} : trois calques de la taille du cadre et de son fond perdu, '
        'légers, sans métadonnées', () async {
      expect(photo.calques, hasLength(s.plans.length));
      for (final chemin in photo.calques) {
        final c = await lire(chemin);
        final cadre = c.largeur / (1 + 2 * VueTroisPlans.fondPerdu);
        expect(
          c.hauteur,
          closeTo(cadre / s.rapport + 2 * VueTroisPlans.fondPerdu * cadre, 0.6),
          reason: chemin,
        );
        final octets = File(chemin).readAsBytesSync();
        expect(octets.length, lessThan(200 * 1024), reason: chemin);
        final texte = String.fromCharCodes(octets);
        for (final bloc in ['EXIF', 'XMP ', 'ICCP']) {
          expect(texte.contains(bloc), isFalse, reason: '$chemin, $bloc');
        }
      }
    });

    test('${s.id} : fond opaque ; chaque collimateur posé sur le plan '
        'annoncé', () async {
      final calques = [for (final c in photo.calques) await lire(c)];
      final fond = calques.last;
      for (var i = 3; i < fond.pixels.lengthInBytes; i += 4) {
        if (fond.pixels.getUint8(i) != 255) fail('fond transparent en $i');
      }
      final cadre = fond.largeur / (1 + 2 * VueTroisPlans.fondPerdu);
      final marge = VueTroisPlans.fondPerdu * cadre;
      for (final (i, c) in collimateurs.indexed) {
        // La branche du chat est plus fine que le petit carré.
        final e = photo == photoBranche && s.planVise[i] == 0 ? 2 : 5;
        for (final (dx, dy) in [(0, 0), (-e, -e), (e, -e), (-e, e), (e, e)]) {
          final vu = calques.indexWhere(
            (calque) =>
                opacite(
                  calque,
                  marge + c.x * cadre + dx,
                  marge + c.y * cadre / s.rapport + dy,
                ) >
                127,
          );
          expect(
            vu,
            s.planVise[i],
            reason: '${nomCollimateur(textes, i)} ($dx, $dy)',
          );
        }
      }
    });

    test('${s.id} : l’Auto prend le premier plan, jamais le sujet', () {
      final auto = faireLePoint(s, ChoixCollimateur.auto, collimateurCentral);
      expect(auto.plan, 0);
      expect(s.planSujet, isNot(0));
      expect(s.planVise, contains(s.planSujet));
    });
  }

  test('les explications disent ce que visent les collimateurs', () {
    Set<String> noms(int photo, int plan) {
      final s = photosDefi[photo].scene;
      return {
        for (var i = 0; i < collimateurs.length; i++)
          if (s.planVise[i] == plan) nomCollimateur(textes, i),
      };
    }

    // « Un seul, celui du bas, est sur la clôture » ; « sept autres visent
    // les bâtiments ».
    expect(noms(0, 0), {'bas'});
    expect(noms(0, 1), hasLength(7));
    // « Celui de droite » ; « les trois du bas visent la rizière » ; « celui
    // du centre, déjà l'arrière-plan ».
    expect(noms(1, 0), {'droite'});
    expect(noms(1, 1), {'bas', 'bas gauche', 'bas droite'});
    expect(noms(1, 2), contains('centre'));
    // « Un seul collimateur, celui du haut, est dessus. »
    expect(noms(2, 2), {'haut'});
  });

  test('chaque fichier du dossier est utilisé ; crédits dans LICENCE.md', () {
    expect(
      Directory(dossierPlans).listSync().map((f) => f.path),
      unorderedEquals([
        for (final p in [photoBranche, ...photosDefi]) ...p.calques,
      ]),
    );
    final licence = File('assets/images/LICENCE.md').readAsStringSync();
    for (final p in photosDefi) {
      expect(
        licence,
        contains('| `${p.scene.id}-*.webp` | ${p.auteur} | ${p.page} |'),
      );
      expect(p.page, startsWith('https://wordpress.org/photos/photo/'));
      expect(p.credit, 'Photo\u00A0: ${p.auteur} (CC0)');
    }
    // Le chat : une photo prêtée, jamais présentée comme libre.
    expect(
      licence,
      contains('| `branche-*.webp` | Emmanuel Enkirche | non publiée |'),
    );
    expect(photoBranche.page, isNull);
    expect(
      photoBranche.credit,
      'Photo\u00A0: Emmanuel Enkirche (tous droits réservés)',
    );
  });

  testWidgets('les photos sont créditées dans la page « Licences »', (
    tester,
  ) async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    declarerLicencesPhotos();
    final licences = await tester.runAsync(LicenseRegistry.licenses.toList);
    final lignes = licences!.expand((l) => l.paragraphs).map((p) => p.text);
    for (final p in photosDefi) {
      expect(lignes, contains('${p.auteur} — ${p.page}'));
    }
    // Le portrait et le chat suivent l'introduction des photos prêtées.
    final credits = lignes.toList();
    final intro = credits.indexOf(introPhotosReservees);
    expect(intro, isNonNegative);
    expect(credits.sublist(intro + 1, intro + 3), [
      'Emmanuel Enkirche — fiche «\u00A0Portrait\u00A0»',
      'Emmanuel Enkirche — outil «\u00A0Collimateurs et mise au '
          'point\u00A0»',
    ]);
  });
}
