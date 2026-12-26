import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/outils/raw/textes_raw.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';
const fine = '\u202F';

void main() {
  test('une page par étape, dans l\'ordre', () {
    expect(EtapeRaw.values.map(titreEtape).toSet(), hasLength(6));
    expect(titreEtape(EtapeRaw.values.first), 'Les photosites');
    for (final e in EtapeRaw.values) {
      expect(explicationEtape(e), isNotEmpty);
    }
    expect(
      explicationEtape(EtapeRaw.rawContreJpeg),
      contains('perdu dès l’enregistrement'),
    );
    expect(
      explicationEtape(EtapeRaw.rawContreJpeg),
      endsWith('Sur une photo trop sombre, il garde aussi plus de détails.'),
    );
  });

  test('matrice de Bayer : presque tous les appareils (décision 20)', () {
    // La plupart des hybrides Fujifilm ont un autre motif (X-Trans).
    expect(
      explicationEtape(EtapeRaw.matriceBayer),
      contains('sur presque tous les appareils, c’est la matrice de Bayer'),
    );
  });

  test('niveaux dans les ombres, JPEG compris (§ 3)', () {
    expect(
      libelleNiveaux(NiveauxOmbres.sansCourbe8),
      '8${ins}bits sans courbe$ins: 4 niveaux',
    );
    expect(
      libelleNiveaux(NiveauxOmbres.jpeg),
      'JPEG, 8${ins}bits avec courbe$ins: 34 niveaux',
    );
    expect(
      libelleNiveaux(NiveauxOmbres.raw12),
      'RAW 12${ins}bits$ins: 64 niveaux',
    );
    expect(
      libelleNiveaux(NiveauxOmbres.raw14),
      'RAW 14${ins}bits$ins: 256 niveaux',
    );
    expect(legendeNiveaux, contains('sa courbe (page 5)'));
  });

  test('saturation', () {
    expect(libelleSaturation(0), 'Aucun photosite saturé');
    expect(libelleSaturation(0.004), 'Moins de 1$ins% des photosites saturés');
    expect(libelleSaturation(0.12), '12$ins% des photosites saturés');
  });

  test('dématriçage : mosaïque puis les deux méthodes', () {
    expect(nomMethode(null), 'Mosaïque');
    expect(nomMethode(Dematricage.plusProcheVoisin), 'Plus proche voisin');
    expect(legendeMethode(Dematricage.bilineaire), contains('moyenne'));
    // Le vert change d'une ligne à l'autre : pas « une seule couleur ».
    final voisin = legendeMethode(Dematricage.plusProcheVoisin);
    expect(voisin, contains('le rouge et le bleu sont les mêmes partout'));
    expect(voisin, isNot(contains('une seule couleur')));
  });

  test('page 1 : « (hachurés) » seulement s’il y en a', () {
    expect(legendePhotosites(0), 'Aucun photosite saturé. $aideZoom');
    expect(
      legendePhotosites(0.12),
      '12$ins% des photosites saturés (hachurés). $aideZoom',
    );
  });

  test('TalkBack : l’extrait nommé', () {
    expect(
      semantiqueExtrait(EtapeRaw.dematricage, 'Briques'),
      'Le dématriçage$ins: extrait «${ins}Briques$ins» agrandi.',
    );
  });

  test('page 5 : lecture du graphique', () {
    expect(lectureCourbe, contains('En bas$ins: la lumière reçue'));
    expect(lectureCourbe, contains('À gauche$ins: la valeur affichée'));
    expect(lectureCourbe, contains('Le point$ins: le gris moyen'));
  });

  test('courbe tonale', () {
    expect(libelleCourbe(0), 'Aucune (linéaire)');
    expect(libelleCourbe(0.5), '50$ins%');
    expect(libelleCourbe(1), 'Complète (sRGB)');
    expect(libelleGrisMoyen(1), 'Gris moyen (18$ins%) affiché à 118 sur 255');
    expect(libelleGrisMoyen(0), endsWith('à 46 sur 255'));
  });

  test('RAW contre JPEG : la légende guide pas à pas', () {
    const raw = FormatFichier.raw;
    const jpeg = FormatFichier.jpeg;
    expect(nomFormat(raw), 'RAW');
    expect(detailCorrection(textes), 'Jusqu’au bout$ins: −1${ins}IL${ins}1/3');
    expect(legendeRawJpeg(0), contains('trop de lumière'));
    expect(legendeRawJpeg(0), contains('changé de couleur'));
    expect(legendeRawJpeg(-2), contains('Continuez'));
    expect(legendeRawJpeg(-4), contains('Comparez'));
    expect(resultatRawJpeg(jpeg, 0, 0.4), contains('d’abord'));
    expect(resultatRawJpeg(raw, -4, 0.4), contains('sont revenus'));
    expect(
      resultatRawJpeg(jpeg, -4, 0.4),
      'JPEG$ins: les zones claires restent ternes ou de la mauvaise couleur. '
      '40$ins% de la photo a débordé$ins: ces détails n’ont pas été '
      'enregistrés en entier.',
    );
    expect(resultatRawJpeg(jpeg, -4, 0), contains('. Ces détails'));
    // Les trois extraits, pas seulement le ciel ; aucun mot technique. Sur
    // « Briques », rien ne devient blanc ni gris : la couleur est faussée.
    for (final f in FormatFichier.values) {
      for (final n in [0, -1, -tiersPrise]) {
        final t = '${legendeRawJpeg(n)} ${resultatRawJpeg(f, n, 0.4)}';
        expect(t, isNot(contains('ciel')));
        expect(t, isNot(contains('écrêt')));
        expect(t, isNot(contains('blanches')));
        expect(t, isNot(contains('grises')));
      }
    }
  });
}
