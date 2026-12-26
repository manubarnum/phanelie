// Textes de l'outil Capteurs et focales (fonctions pures, sans import
// Flutter, testées). Virgule décimale ; espace insécable entre le nombre et
// l'unité ; ouvertures notées « f/5.6 » comme sur les objectifs.

import '../../calcul/capteurs.dart';
import '../../calcul/exposition.dart';
import '../../calcul/objectifs.dart';
import '../../calcul/profondeur_champ.dart' show focalesMm;
import '../../commun/format_nombres.dart';
import '../../commun/typographie.dart';
import '../../langues/langues.dart';

/// Nom court d'un capteur, pour les pastilles : « Plein format »,
/// « APS-C », « Micro 4/3 »…
String libelleCapteur(Textes t, CapteurId id) => switch (id) {
  CapteurId.pleinFormat => t.capteurPleinFormat,
  CapteurId.apscNikon => t.capteurApsc,
  CapteurId.apscCanon => t.capteurApscCanon,
  CapteurId.micro43 => t.capteurMicro43,
  CapteurId.unPouce => t.capteurUnPouce,
  CapteurId.smartphone => t.capteurSmartphone,
};

/// « en plein format », « sur APS-C », « sur un téléphone »…
String surCapteur(Textes t, CapteurId id) => switch (id) {
  CapteurId.pleinFormat => t.surPleinFormat,
  CapteurId.unPouce => t.surUnPouce,
  CapteurId.smartphone => t.surTelephone,
  _ => t.surCapteur(capteur: libelleCapteur(t, id)),
};

/// Focale : « 50 mm », « 2,6 mm » ; arrondie au mm à partir de 10 mm.
String libelleFocaleMm(Textes t, double mm) => t.focaleMm(
  focale: formaterDecimal(mm, decimales: mm < 10 ? 1 : 0, langue: t.langue),
);

/// Focale équivalente : « ≈ 75 mm éq. » ; `null` en plein format, où elle
/// ne dit rien de plus.
String? libelleEquivalente(Textes t, double focaleMm, Capteur c) =>
    c.id == CapteurId.pleinFormat
    ? null
    : t.focaleEquivalente(focale: '${focaleEquivalente(focaleMm, c).round()}');

/// Angle : « 46,8° », « 114° » à partir de 100°.
String libelleAngle(Textes t, double degres) =>
    '${formaterDecimal(degres, decimales: degres < 100 ? 1 : 0, langue: t.langue)}°';

/// Le téléphone est dessiné plus grand dans le schéma de l'angle : à
/// l'échelle des boîtiers, son objectif touche presque son capteur.
const int agrandissementTelephone = 5;

/// Sous le schéma de l'angle :
/// « Capteur 23,5 × 15,6 mm · 50 mm · 26,4° en largeur ».
String legendeSchemaAngle(Textes t, double focaleMm, Capteur c) {
  final largeur = formaterDecimal(c.largeurMm, langue: t.langue);
  final hauteur = formaterDecimal(c.hauteurMm, langue: t.langue);
  final focale = libelleFocaleMm(t, focaleMm);
  final angle = libelleAngle(t, angleDeChamp(focaleMm, c).horizontalDeg);
  return c.id == CapteurId.smartphone
      ? t.capteurSchemaTelephone(
          largeur: largeur,
          hauteur: hauteur,
          focale: focale,
          angle: angle,
          fois: '$agrandissementTelephone',
        )
      : t.capteurSchema(
          largeur: largeur,
          hauteur: hauteur,
          focale: focale,
          angle: angle,
        );
}

/// « Un 50 mm sur APS-C cadre comme un 75 mm en plein format. » En plein
/// format, la comparaison avec l'APS-C.
String phraseEquivalence(Textes t, double focaleMm, Capteur c) {
  final f = libelleFocaleMm(t, focaleMm);
  if (c.id == CapteurId.pleinFormat) {
    final apsc = capteurParId(CapteurId.apscNikon);
    return t.capteurEquivalencePleinFormat(
      focale: f,
      equivalente: libelleFocaleMm(t, focaleEquivalente(focaleMm, apsc)),
    );
  }
  final eq = libelleFocaleMm(t, focaleEquivalente(focaleMm, c));
  return t.capteurEquivalence(
    focale: f,
    capteur: surCapteur(t, c.id),
    equivalente: eq,
  );
}

/// « f/2.8 sur Micro 4/3 floute l'arrière-plan comme f/5.6 en plein
/// format, à cadrage égal. L'exposition, elle, reste celle de f/2.8. »
/// L'ouverture équivalente est arrondie à la table ; au-delà de f/22, la
/// phrase le dit. `null` en plein format. [ouverture] est un index de la
/// table des ouvertures. Typographiée : « f/2.8 » ne se coupe pas en fin
/// de ligne.
String? phraseOuvertureEquivalente(Textes t, int ouverture, Capteur c) {
  if (c.id == CapteurId.pleinFormat) return null;
  final equivalente = ouvertureEquivalente(ouverture, c);
  final f = libelleOuverture(ouverture);
  final sur = surCapteur(t, c.id);
  return typographier(
    equivalente == null
        ? t.capteurFlouAuDela(
            ouverture: f,
            capteur: sur,
            limite: libelleOuverture(Reglage.ouverture.indexMax),
          )
        : t.capteurFlou(
            ouverture: f,
            capteur: sur,
            equivalente: libelleOuverture(equivalente),
          ),
    langue: t.langue,
  );
}

/// Bouton vers l'outil Profondeur de champ, ouvert avec le capteur choisi
/// ici, à [focaleOutil] (ses crans commencent à 14 mm) : si elle diffère
/// de [focaleMm], le libellé le dit.
String libelleLienProfondeur(
  Textes t, {
  required double focaleMm,
  required double focaleOutil,
}) {
  if ((focaleOutil - focaleMm).abs() < 0.05) return t.capteurLienProfondeur;
  final f = libelleFocaleMm(t, focaleOutil);
  return focaleMm < focaleOutil && focaleOutil == focalesMm.first
      ? t.capteurLienProfondeurDes(focale: f)
      : t.capteurLienProfondeurA(focale: f);
}

/// Sous le cadrage : ce que montre la photo, ce que sont les traits fins
/// (les autres boîtiers ; aucun pour le téléphone, qui a ses propres
/// modules), et si le champ dépasse la photo.
String legendeCadrage(
  Textes t, {
  required bool depasse,
  bool telephone = false,
}) => [
  t.capteurCadragePhoto,
  if (!telephone) t.capteurCadrageTraits,
  if (depasse) t.capteurCadrageDepasse,
].join(' ');

/// Nature d'un objectif du téléphone : caméra avant, principal, sinon
/// d'après sa focale équivalente.
String natureObjectif(Textes t, ObjectifTelephone o) {
  if (o.sens == SensObjectif.avant) return t.objectifAvant;
  if (o.principal) return t.objectifPrincipal;
  final eq = o.focaleEqMm;
  if (eq < 20) return t.objectifUltraGrandAngle;
  if (eq < 35) return t.objectifGrandAngle;
  if (eq < 60) return t.objectifStandard;
  return t.objectifTele;
}

/// « 6,9 mm réels · capteur 9,8 × 7,4 mm · ×3,5 ».
String detailObjectif(Textes t, ObjectifTelephone o) => t.objectifDetail(
  focale: formaterDecimal(o.focaleMm, decimales: 2, langue: t.langue),
  largeur: formaterDecimal(o.largeurMm, langue: t.langue),
  hauteur: formaterDecimal(o.hauteurMm, langue: t.langue),
  coefficient: formaterDecimal(o.coefficient, langue: t.langue),
);

/// « ≈ 24 mm éq. ».
String equivalentObjectif(Textes t, ObjectifTelephone o) =>
    t.focaleEquivalente(focale: '${o.focaleEqMm.round()}');
