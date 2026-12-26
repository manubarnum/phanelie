import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/exposition.dart' show Reglage;
import 'package:phanelie/calcul/objectifs.dart';
import 'package:phanelie/outils/capteurs/textes_capteurs.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

/// Gluon après la barre de « f/8 » : pas de retour à la ligne.
const gluon = '\u2060';

void main() {
  final pleinFormat = capteurParId(CapteurId.pleinFormat);
  final apsc = capteurParId(CapteurId.apscNikon);
  final micro43 = capteurParId(CapteurId.micro43);

  test('noms courts et « sur … »', () {
    expect(libelleCapteur(textes, CapteurId.apscNikon), 'APS-C');
    expect(
      CapteurId.values.map((c) => libelleCapteur(textes, c)).toSet(),
      hasLength(6),
    );
    expect(surCapteur(textes, CapteurId.pleinFormat), 'en plein format');
    expect(surCapteur(textes, CapteurId.micro43), 'sur Micro 4/3');
    expect(surCapteur(textes, CapteurId.smartphone), 'sur un téléphone');
  });

  test('focales, équivalences et angles', () {
    expect(libelleFocaleMm(textes, 50), '50${ins}mm');
    expect(libelleFocaleMm(textes, 2.6), '2,6${ins}mm');
    expect(libelleFocaleMm(textes, 13.4), '13${ins}mm');
    expect(libelleEquivalente(textes, 50, apsc), '≈${ins}75${ins}mm éq.');
    expect(libelleEquivalente(textes, 50, pleinFormat), isNull);
    expect(libelleAngle(textes, 46.83), '46,8°');
    expect(libelleAngle(textes, 114.2), '114°');
  });

  test('légende du schéma de l\'angle', () {
    expect(
      legendeSchemaAngle(textes, 50, apsc),
      'Capteur 23,5$ins×${ins}15,6${ins}mm · 50${ins}mm · 26,4° en largeur',
    );
    // Le téléphone, dessiné 5 fois plus grand, et la légende le dit (E4).
    final telephone = capteurParId(CapteurId.smartphone);
    expect(
      legendeSchemaAngle(textes, 4.8, telephone),
      endsWith(' (capteur et focale dessinés 5${ins}fois plus grands)'),
    );
  });

  test('phrase d\'équivalence', () {
    expect(
      phraseEquivalence(textes, 50, apsc),
      'Un 50${ins}mm sur APS-C cadre comme un 75${ins}mm en plein format.',
    );
    expect(
      phraseEquivalence(textes, 50, pleinFormat),
      'Le plein format (24$ins×${ins}36) sert de référence. Sur APS-C, ce '
      '50${ins}mm cadrerait comme un 75${ins}mm.',
    );
  });

  test('ouverture équivalente arrondie à la table', () {
    // Le flou change, pas l'exposition (§ 3) : la confusion la plus
    // courante sur ce sujet.
    expect(
      phraseOuvertureEquivalente(textes, 6, micro43),
      'f/${gluon}2.8 sur Micro 4/3 floute l’arrière-plan comme f/${gluon}5.6 '
      'en plein format, à cadrage égal. L’exposition, elle, reste celle de '
      'f/${gluon}2.8.',
    );
    // f/2.8 × 1,5 = 4,2 → f/4
    expect(
      phraseOuvertureEquivalente(textes, 6, apsc),
      contains('comme f/${gluon}4 en'),
    );
    // f/16 × 2 = 32 : au-delà de la table
    expect(
      phraseOuvertureEquivalente(textes, 21, micro43),
      contains('comme une ouverture plus fermée que f/${gluon}22 en'),
    );
    expect(phraseOuvertureEquivalente(textes, 6, pleinFormat), isNull);
    expect(
      textes.capteurFlouPleinFormat,
      contains('à cadrage et ouverture égaux'),
    );
  });

  test('ouverture équivalente : aucune ouverture coupée en fin de ligne '
      '(gluon après chaque « f/ »)', () {
    final sansGluon = RegExp('f/(?!$gluon)');
    var phrases = 0;
    for (final c in capteurs) {
      for (var o = 0; o <= Reglage.ouverture.indexMax; o++) {
        final phrase = phraseOuvertureEquivalente(textes, o, c);
        if (phrase == null) continue;
        phrases++;
        expect(phrase, isNot(matches(sansGluon)), reason: '${c.id.name}, $o');
      }
    }
    expect(phrases, greaterThan(0));
  });

  test('lien vers la profondeur de champ : la focale où il ouvre, si elle '
      'change (E6)', () {
    expect(
      libelleLienProfondeur(textes, focaleMm: 50, focaleOutil: 50),
      'Voir la profondeur de champ',
    );
    expect(
      libelleLienProfondeur(textes, focaleMm: 8, focaleOutil: 14),
      'Voir la profondeur de champ (à partir de 14${ins}mm)',
    );
    // 250 mm : l'outil 2 n'a que 200 et 300 mm.
    expect(
      libelleLienProfondeur(textes, focaleMm: 250, focaleOutil: 300),
      'Voir la profondeur de champ (à 300${ins}mm)',
    );
  });

  test('légende du cadrage', () {
    expect(legendeCadrage(textes, depasse: false), isNot(contains('dépasse')));
    expect(legendeCadrage(textes, depasse: true), contains('dépasse la photo'));
    // Les traits fins expliqués, sauf pour le téléphone, qui n'en a pas
    // (E3).
    expect(
      legendeCadrage(textes, depasse: false),
      'La photo entière représente le champ d’un 24${ins}mm en plein '
      'format. Traits fins$ins: les autres capteurs, derrière le même '
      'objectif. Plus le capteur est petit, plus il recadre.',
    );
    expect(
      legendeCadrage(textes, depasse: false, telephone: true),
      isNot(contains('Traits fins')),
    );
  });

  test('objectifs du téléphone', () {
    const o = ObjectifTelephone(focaleMm: 6.9, largeurMm: 9.8, hauteurMm: 7.4);
    expect(
      detailObjectif(textes, o),
      '6,9${ins}mm réels · capteur 9,8$ins×${ins}7,4'
      '${ins}mm · ×3,5',
    );
    expect(equivalentObjectif(textes, o), '≈${ins}24${ins}mm éq.');
    expect(natureObjectif(textes, o), 'Grand-angle');
    ObjectifTelephone de(
      double mm, {
      SensObjectif sens = SensObjectif.arriere,
      bool principal = false,
    }) => ObjectifTelephone(
      focaleMm: mm,
      largeurMm: 6.4,
      hauteurMm: 4.8,
      sens: sens,
      principal: principal,
    );
    expect(natureObjectif(textes, de(2.6)), 'Ultra grand-angle'); // ≈ 14 mm
    expect(natureObjectif(textes, de(8)), 'Standard'); // ≈ 43 mm
    expect(natureObjectif(textes, de(13)), 'Téléobjectif'); // ≈ 70 mm
    expect(natureObjectif(textes, de(4.8, principal: true)), 'Principal');
    expect(
      natureObjectif(textes, de(3, sens: SensObjectif.avant)),
      'Caméra avant',
    );
  });
}
