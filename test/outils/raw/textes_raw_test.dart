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

  test('niveaux avec milliers', () {
    expect(libelleNiveaux(14), '14${ins}bits$ins: 16${fine}384 niveaux');
    expect(libelleNiveaux(8), '8${ins}bits$ins: 256 niveaux');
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
    expect(legendeCas(CasRawJpeg.hautesLumieres), contains('sans détail'));
    expect(detailPrise(4), 'Prise surexposée de 1${ins}IL${ins}1/3');
    expect(detailPrise(-6), 'Prise sous-exposée de 2${ins}IL');
    expect(detailPrise(0), 'Prise bien exposée');
  });
}
