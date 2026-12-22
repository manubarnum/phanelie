// Textes de l'outil Capteurs et focales (fonctions pures, sans import
// Flutter, testées). Virgule décimale ; espace insécable entre le nombre et
// l'unité ; ouvertures notées « f/5.6 » comme sur les objectifs.

import '../../calcul/capteurs.dart';
import '../../calcul/exposition.dart';
import '../../calcul/objectifs.dart';
import '../../calcul/profondeur_champ.dart' show focalesMm;
import '../../commun/format_nombres.dart';
import '../../commun/typographie.dart';

const _ins = espaceInsecable;

/// Titre des pastilles des capteurs.
const String titreCapteurs = 'Capteur';

/// Nom court d'un capteur, pour les pastilles : « Plein format »,
/// « APS-C », « Micro 4/3 »…
String libelleCapteur(CapteurId id) => switch (id) {
  CapteurId.pleinFormat => 'Plein format',
  CapteurId.apscNikon => 'APS-C',
  CapteurId.apscCanon => 'APS-C Canon',
  CapteurId.micro43 => 'Micro 4/3',
  CapteurId.unPouce => '1 pouce',
  CapteurId.smartphone => 'Smartphone',
};

/// « en plein format », « sur APS-C », « sur un téléphone »…
String surCapteur(CapteurId id) => switch (id) {
  CapteurId.pleinFormat => 'en plein format',
  CapteurId.unPouce => 'sur un capteur 1 pouce',
  CapteurId.smartphone => 'sur un téléphone',
  _ => 'sur ${libelleCapteur(id)}',
};

/// Focale : « 50 mm », « 2,6 mm » ; arrondie au mm à partir de 10 mm.
String libelleFocaleMm(double mm) =>
    '${formaterDecimal(mm, decimales: mm < 10 ? 1 : 0)}${_ins}mm';

/// Focale équivalente : « ≈ 75 mm éq. » ; `null` en plein format, où elle
/// ne dit rien de plus.
String? libelleEquivalente(double focaleMm, Capteur c) =>
    c.id == CapteurId.pleinFormat
    ? null
    : '≈$_ins${focaleEquivalente(focaleMm, c).round()}${_ins}mm éq.';

/// Angle : « 46,8° », « 114° » à partir de 100°.
String libelleAngle(double degres) =>
    '${formaterDecimal(degres, decimales: degres < 100 ? 1 : 0)}°';

/// Le téléphone est dessiné plus grand dans le schéma de l'angle : à
/// l'échelle des boîtiers, son objectif touche presque son capteur.
const int agrandissementTelephone = 5;

/// Sous le schéma de l'angle :
/// « Capteur 23,5 × 15,6 mm · 50 mm · 26,4° en largeur ».
String legendeSchemaAngle(double focaleMm, Capteur c) =>
    'Capteur ${formaterDecimal(c.largeurMm)}$_ins×$_ins'
    '${formaterDecimal(c.hauteurMm)}${_ins}mm'
    ' · ${libelleFocaleMm(focaleMm)} · '
    '${libelleAngle(angleDeChamp(focaleMm, c).horizontalDeg)} en largeur'
    '${c.id == CapteurId.smartphone ? ' (capteur et focale dessinés '
              '$agrandissementTelephone${_ins}fois plus grands)' : ''}';

/// « Un 50 mm sur APS-C cadre comme un 75 mm en plein format. » En plein
/// format, la comparaison avec l'APS-C.
String phraseEquivalence(double focaleMm, Capteur c) {
  final f = libelleFocaleMm(focaleMm);
  if (c.id == CapteurId.pleinFormat) {
    final apsc = capteurParId(CapteurId.apscNikon);
    return 'Le plein format (24$_ins×${_ins}36) sert de référence. Sur '
        'APS-C, ce $f cadrerait comme un '
        '${libelleFocaleMm(focaleEquivalente(focaleMm, apsc))}.';
  }
  final eq = libelleFocaleMm(focaleEquivalente(focaleMm, c));
  return 'Un $f ${surCapteur(c.id)} cadre comme un $eq en plein format.';
}

/// « f/2.8 sur Micro 4/3 floute l'arrière-plan comme f/5.6 en plein
/// format, à cadrage égal. L'exposition, elle, reste celle de f/2.8. »
/// L'ouverture équivalente est arrondie à la table ; au-delà de f/22, la
/// phrase le dit. `null` en plein format. [ouverture] est un index de la
/// table des ouvertures. Typographiée : « f/2.8 » ne se coupe pas en fin
/// de ligne.
String? phraseOuvertureEquivalente(int ouverture, Capteur c) {
  if (c.id == CapteurId.pleinFormat) return null;
  final equivalente = ouvertureEquivalente(ouverture, c);
  final libelle = equivalente == null
      ? 'une ouverture plus fermée que '
            '${libelleOuverture(Reglage.ouverture.indexMax)}'
      : libelleOuverture(equivalente);
  final f = libelleOuverture(ouverture);
  return typographier(
    '$f ${surCapteur(c.id)} floute l’arrière-plan comme $libelle en '
    'plein format, à cadrage égal. L’exposition, elle, reste celle de $f.',
  );
}

/// En plein format, à la place de l'ouverture équivalente.
const String phraseFlouPleinFormat =
    'Le plein format sert de référence$_ins: à cadrage et ouverture égaux, '
    'un plus petit capteur floute moins l’arrière-plan.';

/// Bouton vers l'outil Profondeur de champ, ouvert avec le capteur choisi
/// ici, à [focaleOutil] (ses crans commencent à 14 mm) : si elle diffère
/// de [focaleMm], le libellé le dit.
String libelleLienProfondeur({
  required double focaleMm,
  required double focaleOutil,
}) {
  const lien = 'Voir la profondeur de champ';
  if ((focaleOutil - focaleMm).abs() < 0.05) return lien;
  final f = libelleFocaleMm(focaleOutil);
  return focaleMm < focaleOutil && focaleOutil == focalesMm.first
      ? '$lien (à partir de $f)'
      : '$lien (à $f)';
}

/// Sous le cadrage : ce que montre la photo, ce que sont les traits fins
/// (les autres boîtiers ; aucun pour le téléphone, qui a ses propres
/// modules), et si le champ dépasse la photo.
String legendeCadrage({required bool depasse, bool telephone = false}) =>
    'La photo entière représente le champ d’un 24${_ins}mm en plein '
    'format.'
    '${telephone ? '' : ' Traits fins$_ins: les autres capteurs, derrière le même objectif. Plus le capteur est petit, plus il recadre.'}'
    '${depasse ? ' À cette focale, le champ choisi dépasse la photo.' : ''}';

/// Nature d'un objectif du téléphone : caméra avant, principal, sinon
/// d'après sa focale équivalente.
String natureObjectif(ObjectifTelephone o) {
  if (o.sens == SensObjectif.avant) return 'Caméra avant';
  if (o.principal) return 'Principal';
  final eq = o.focaleEqMm;
  if (eq < 20) return 'Ultra grand-angle';
  if (eq < 35) return 'Grand-angle';
  if (eq < 60) return 'Standard';
  return 'Téléobjectif';
}

/// « 6,9 mm réels · capteur 9,8 × 7,4 mm · ×3,5 ».
String detailObjectif(ObjectifTelephone o) =>
    '${formaterDecimal(o.focaleMm, decimales: 2)}${_ins}mm réels · capteur '
    '${formaterDecimal(o.largeurMm)}$_ins×$_ins'
    '${formaterDecimal(o.hauteurMm)}${_ins}mm'
    ' · ×${formaterDecimal(o.coefficient)}';

/// « ≈ 24 mm éq. ».
String equivalentObjectif(ObjectifTelephone o) =>
    '≈$_ins${o.focaleEqMm.round()}${_ins}mm éq.';
