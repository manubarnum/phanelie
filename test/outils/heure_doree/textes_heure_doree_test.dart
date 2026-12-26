import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/lieux.dart';
import 'package:phanelie/calcul/soleil.dart';
import 'package:phanelie/outils/heure_doree/textes_heure_doree.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

void main() {
  test('heures et créneaux', () {
    expect(
      libelleHeure(textes, DateTime(2026, 12, 19, 7, 4, 40)),
      '7${ins}h${ins}05',
    );
    expect(
      libelleHeure(textes, DateTime(2026, 12, 19, 21, 58, 10)),
      '21${ins}h${ins}58',
    );
    expect(
      libelleCreneau(
        textes,
        DateTime(2026, 1, 1, 7, 9),
        DateTime(2026, 1, 1, 7, 23),
      ),
      '7${ins}h${ins}09 – 7${ins}h${ins}23',
    );
  });

  test('durées', () {
    expect(
      libelleDuree(textes, const Duration(seconds: 20)),
      'moins d’1${ins}min',
    );
    expect(libelleDuree(textes, const Duration(minutes: 38)), '38${ins}min');
    expect(
      libelleDuree(textes, const Duration(minutes: 72)),
      '1${ins}h${ins}12',
    );
    expect(libelleDuree(textes, const Duration(hours: 2)), '2${ins}h');
  });

  test('caps : huit points cardinaux', () {
    expect(libelleCap(textes, 127), '127°${ins}SE');
    expect(libelleCap(textes, 359.7), '0°${ins}N');
    expect(
      libelleCapTelephone(textes, 212),
      'Téléphone orienté à 212°${ins}SO',
    );
  });

  test('dates', () {
    final maintenant = DateTime(2026, 12, 19, 10);
    expect(
      libelleDate(textes, DateTime(2026, 12, 19), maintenant),
      'Aujourd’hui\nsamedi 19 décembre',
    );
    expect(
      libelleDate(textes, DateTime(2026, 12, 20), maintenant),
      'Dimanche\n20 décembre',
    );
    expect(
      libelleDate(textes, DateTime(2026, 12, 18), maintenant),
      'Vendredi\n18 décembre',
    );
    expect(
      libelleDate(textes, DateTime(2027, 1, 1), maintenant),
      'Vendredi\n1er janvier 2027',
    );
  });

  test('lieux', () {
    expect(libelleLieu(textes, lieuParDefaut), 'Gournay-en-Bray');
    expect(detailLieu(textes, lieuParDefaut), '76220 · Seine-Maritime');
    final ici = Lieu.position(49.4827, -1.7141);
    expect(libelleLieu(textes, ici), 'Position du téléphone');
    expect(detailLieu(textes, ici), '49,48°${ins}N · 1,71°${ins}O');
  });

  test('régions polaires', () {
    CreneauxLumiere jour(double hauteur) => CreneauxLumiere(
      midiSolaire: DateTime.utc(2026, 12, 19, 12),
      hauteurMidiDeg: hauteur,
    );
    expect(
      soleilSansLeverNiCoucher(textes, jour(-5)),
      contains('ne se lève pas'),
    );
    expect(
      soleilSansLeverNiCoucher(textes, jour(20)),
      contains('ne se couche pas'),
    );
    // Dernier jour du soleil de minuit : pas de lever, mais un coucher
    // (E13).
    final dernierJour = CreneauxLumiere(
      midiSolaire: DateTime.utc(2026, 7, 25, 10, 45),
      hauteurMidiDeg: 39.9,
      coucher: DateTime.utc(2026, 7, 25, 22, 38),
    );
    expect(
      soleilSansLeverNiCoucher(textes, dernierJour, lever: true),
      'Déjà levé$ins: soleil de minuit.',
    );
    expect(
      soleilSansLeverNiCoucher(textes, jour(20), lever: true),
      contains('ne se couche pas'),
    );
  });

  test('boussole', () {
    expect(
      guideBoussole(textes, 4, lever: true),
      'Vous faites face au lever du soleil.',
    );
    expect(guideBoussole(textes, -5, lever: false), contains('coucher'));
    expect(
      guideBoussole(textes, 32.4, lever: true),
      'Tournez-vous de 32° vers la droite.',
    );
    expect(
      guideBoussole(textes, -90, lever: true),
      'Tournez-vous de 90° vers la gauche.',
    );
  });

  test('aide de la boussole : nord géographique, écarts en métropole et '
      'outre-mer (§ 3)', () {
    expect(textes.boussoleAideCap, contains('nord géographique'));
    expect(textes.boussoleAideCap, contains('métropolitaine'));
    expect(textes.boussoleAideCap, contains('outre-mer'));
    // L'ancien texte annonçait « moins de 2° » en France : faux à
    // Strasbourg (3,5°) et outre-mer (jusqu'à 19°).
    expect(textes.boussoleAideCap, isNot(contains('moins de 2°')));
  });

  test('aide : bornes du calcul (−4° et +6°)', () {
    expect(textes.heureAideLumieres, contains('de 6° au-dessus'));
    expect(textes.heureAideLumieres, contains('4° au-dessous'));
  });

  test('aide : lumière rasante tant que le soleil est levé, horizon '
      'dégagé (§ 3)', () {
    expect(textes.heureAideLumieres, contains('rasante tant qu’il est levé'));
    expect(textes.heureAideLumieres, contains('horizon dégagé'));
  });

  test('messages de position : Phanélie, réglages', () {
    expect(messagePosition(textes, EtatPosition.obtenue), isNull);
    expect(
      messagePosition(textes, EtatPosition.refuseeDefinitivement),
      contains('refusé pour Phanélie'),
    );
    for (final e in EtatPosition.values.skip(1)) {
      expect(messagePosition(textes, e), isNotEmpty);
    }
  });

  test('version web : textes sans « téléphone »', () {
    final ici = Lieu.position(49.48, 1.71);
    expect(libelleLieu(textes, ici, web: true), 'Ma position');
    expect(libelleLieu(textes, lieuParDefaut, web: true), 'Gournay-en-Bray');
    expect(libelleBoutonPosition(textes, web: true), 'Utiliser ma position');
    expect(
      libelleBoutonPosition(textes, web: false),
      'Utiliser la position du téléphone',
    );
    expect(
      avertissementFuseau(textes, ecart: null, probable: true, web: false),
      'Heures données à l’heure du téléphone, qui n’est sans doute pas celle '
      'de ce lieu.',
    );
    expect(
      avertissementFuseau(textes, ecart: null, probable: true, web: true),
      'Heures données à l’heure de votre navigateur, qui n’est sans doute pas '
      'celle de ce lieu.',
    );
    expect(
      messagePosition(textes, EtatPosition.refuseeDefinitivement, web: true),
      'L’accès à la position est refusé pour ce site. Autorisez-le dans les '
      'réglages du navigateur, ou choisissez une commune.',
    );
    expect(
      messagePosition(textes, EtatPosition.indisponible, web: true),
      messagePosition(textes, EtatPosition.indisponible, web: false),
    );
  });

  test('écart d’heure : ajouter, retirer, ou rien à dire', () {
    String? message(Duration? ecart, {bool probable = false}) =>
        avertissementFuseau(
          textes,
          ecart: ecart,
          probable: probable,
          web: false,
        );
    expect(
      message(const Duration(hours: 1)),
      'Heures données à l’heure du téléphone. Pour l’heure de ce lieu, '
      'ajoutez 1${ins}h.',
    );
    expect(message(const Duration(hours: -2)), endsWith('retirez 2${ins}h.'));
    // L'écart connu l'emporte sur la longitude.
    expect(message(Duration.zero, probable: true), isNull);
    expect(message(null), isNull);
  });

  test('messages de recherche', () {
    expect(
      messageRecherche(textes, (
        etat: EtatRecherche.trouve,
        lieux: [lieuParDefaut],
      )),
      isNull,
    );
    expect(
      messageRecherche(textes, (etat: EtatRecherche.trouve, lieux: const [])),
      startsWith('Aucun lieu trouvé.'),
    );
    expect(
      messageRecherche(textes, (
        etat: EtatRecherche.horsLigne,
        lieux: const [],
      )),
      startsWith('Pas de connexion$ins:'),
    );
  });

  test('créneau absent', () {
    expect(
      creneauAbsent(textes, 40, bleue: false),
      'Pas d’heure dorée complète ce jour-là',
    );
    // Soleil à 2,4° à midi (Reykjavik, 21/12) : dorée du lever au coucher
    // (E13).
    expect(
      creneauAbsent(textes, 2.4, bleue: false),
      'Soleil bas toute la journée$ins: lumière dorée sans interruption',
    );
    expect(
      creneauAbsent(textes, 2.4, bleue: true),
      'Pas d’heure bleue complète ce jour-là',
    );
  });
}
