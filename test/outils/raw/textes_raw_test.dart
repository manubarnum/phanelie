import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/outils/raw/textes_raw.dart';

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
      contains('presque toutes les hautes lumières reviennent'),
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

  test('saturation et écrêtage', () {
    expect(libelleSaturation(0), 'Aucun photosite saturé');
    expect(libelleSaturation(0.004), 'Moins de 1$ins% des photosites saturés');
    expect(libelleSaturation(0.12), '12$ins% des photosites saturés');
    expect(
      libelleEcretes(0, FormatFichier.raw),
      'Aucun pixel écrêté dans le RAW',
    );
    expect(
      libelleEcretes(0.4, FormatFichier.jpeg),
      '40$ins% des pixels écrêtés dans le JPEG',
    );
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

  test('RAW contre JPEG', () {
    expect(nomFormat(FormatFichier.raw), 'RAW (14${ins}bits)');
    expect(nomCas(CasRawJpeg.hautesLumieres), 'Trop claire');
    // Les trois extraits, pas seulement le ciel ; rien de « presque » face à
    // « Aucun pixel écrêté dans le RAW » (E6).
    expect(legendeCas(CasRawJpeg.hautesLumieres), contains('zones claires'));
    expect(
      legendeCas(CasRawJpeg.hautesLumieres),
      contains('couleurs faussées'),
    );
    for (final c in CasRawJpeg.values) {
      expect(legendeCas(c), isNot(contains('ciel')), reason: c.name);
      expect(legendeCas(c), isNot(contains('presque')), reason: c.name);
    }
    // « Trop sombre » : RAW et JPEG identiques à l'écran, sans compression
    // simulée ; la légende le dit (E5).
    expect(legendeCas(CasRawJpeg.ombres), contains('se ressemblent'));
    expect(legendeCas(CasRawJpeg.ombres), contains('compression'));
    expect(
      explicationEtape(EtapeRaw.rawContreJpeg),
      contains('l’écart est plus discret'),
    );
    expect(detailPrise(4), 'Prise surexposée de 1${ins}IL${ins}1/3');
    expect(detailPrise(-6), 'Prise sous-exposée de 2${ins}IL');
    expect(detailPrise(0), 'Prise bien exposée');
  });
}
