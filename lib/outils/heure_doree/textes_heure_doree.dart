// Textes de l'outil Heure dorée et heure bleue (fonctions pures, sans
// import Flutter, testées). Les heures reçues sont déjà à afficher :
// l'écran convertit les instants UTC du calcul (`toLocal`).

import '../../calcul/lieux.dart';
import '../../calcul/soleil.dart';
import '../../commun/format_nombres.dart';
import '../../commun/plateforme.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';

const _ins = espaceInsecable;

/// « 7 h 05 », « 21 h 58 » (minutes arrondies).
String libelleHeure(Textes t, DateTime d) {
  final arrondi = d.add(const Duration(seconds: 30));
  return t.heureDuJour(
    heures: '${arrondi.hour}',
    minutes: arrondi.minute.toString().padLeft(2, '0'),
  );
}

/// « 7 h 09 – 7 h 23 », bornes déjà converties par l'écran.
String libelleCreneau(Textes t, DateTime debut, DateTime fin) =>
    '${libelleHeure(t, debut)} – ${libelleHeure(t, fin)}';

/// « 38 min », « 1 h 12 », « 2 h », « moins d'1 min ».
String libelleDuree(Textes t, Duration d) {
  final minutes = (d.inSeconds / 60).round();
  if (minutes < 1) return t.dureeMoinsUneMinute;
  if (minutes < 60) return t.dureeMinutes(minutes: '$minutes');
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0
      ? t.dureeHeures(heures: '$h')
      : t.dureeHeuresMinutes(
          heures: '$h',
          minutes: m.toString().padLeft(2, '0'),
        );
}

/// « 127° SE ».
String libelleCap(Textes t, double azimutDeg) =>
    '${(azimutDeg % 360).round() % 360}°$_ins${abreviationCardinale(t, pointCardinal(azimutDeg))}';

/// Date sur deux lignes, toujours : le jour de la semaine, puis la date
/// (« Samedi\n13 décembre »), avec l'année si elle diffère de celle de
/// [maintenant] ; « Aujourd'hui\nsamedi 13 décembre » pour le jour même.
String libelleDate(Textes t, DateTime date, DateTime maintenant) {
  final semaine = t.jourSemaine(jour: 'n${date.weekday}');
  var texte = t.dateJourMois(
    jour: date.day,
    mois: t.nomMois(mois: 'n${date.month}'),
  );
  if (date.year != maintenant.year) {
    texte = t.dateJourMoisAnnee(date: texte, annee: '${date.year}');
  }
  final memeJour =
      date.year == maintenant.year &&
      date.month == maintenant.month &&
      date.day == maintenant.day;
  return memeJour
      ? t.dateAujourdhui(semaine: semaine, date: texte)
      : '${semaine[0].toUpperCase()}${semaine.substring(1)}\n$texte';
}

/// Nom affiché d'un lieu.
String libelleLieu(Textes t, Lieu lieu, {bool web = surLeWeb}) =>
    !lieu.estPosition
    ? lieu.nom
    : web
    ? t.lieuMaPosition
    : t.lieuPositionTelephone;

/// Bouton qui demande la position.
String libelleBoutonPosition(Textes t, {bool web = surLeWeb}) =>
    web ? t.lieuUtiliserPosition : t.lieuUtiliserPositionTelephone;

/// « 76220 · Seine-Maritime », « Firenze · Italie » ; coordonnées pour la position du téléphone.
String detailLieu(Textes t, Lieu lieu) {
  if (lieu.estPosition) return libelleCoordonnees(t, lieu);
  return [
    lieu.codePostal,
    lieu.precision,
    if (lieu.pays case final pays?) t.nomPays(pays: pays),
  ].whereType<String>().where((x) => x.isNotEmpty).join(' · ');
}

/// « 49,48° N · 1,71° E » (deux décimales).
String libelleCoordonnees(Textes t, Lieu lieu) {
  String angle(double v, String positif, String negatif) =>
      '${formaterDecimal(v.abs(), decimales: 2, fixe: true, langue: t.langue)}°$_ins'
      '${v >= 0 ? positif : negatif}';
  return '${angle(lieu.latitude, t.cardinalNord, t.cardinalSud)} · '
      '${angle(lieu.longitude, t.cardinalEst, t.cardinalOuest)}';
}

/// Affiché quand l'heure du lieu n'est pas celle du téléphone : l'[ecart]
/// s'il est connu (`ecartHeure`), sinon ce que sa longitude laisse supposer
/// ([probable], `autreFuseauProbable`). `null` si c'est la même heure.
String? avertissementFuseau(
  Textes t, {
  required Duration? ecart,
  required bool probable,
  bool web = surLeWeb,
}) {
  if (ecart == null) {
    if (!probable) return null;
    return web ? t.heureFuseauWeb : t.heureFuseau;
  }
  if (ecart == Duration.zero) return null;
  final sens = ecart.isNegative ? 'moins' : 'plus';
  final duree = libelleDuree(t, ecart.abs());
  return web
      ? t.heureEcartWeb(sens: sens, duree: duree)
      : t.heureEcart(sens: sens, duree: duree);
}

/// Message quand le lever ou le coucher manque (régions polaires). Sur la
/// ligne du [lever], le dernier jour du soleil de minuit, le soleil se
/// couche ce jour-là : il était déjà levé (E13).
String soleilSansLeverNiCoucher(
  Textes t,
  CreneauxLumiere c, {
  bool lever = false,
}) {
  if (lever && c.coucher != null) return t.soleilDejaLeve;
  return c.hauteurMidiDeg < hauteurLeverDeg
      ? t.soleilSansLever
      : t.soleilSansCoucher;
}

/// Consigne de la boussole d'après l'angle [relatif] (degrés, de −180 à
/// +180, positif à droite) du lever ([lever] vrai) ou du coucher.
String guideBoussole(Textes t, double relatif, {required bool lever}) {
  final angle = relatif.abs().round();
  if (angle <= 5) {
    return lever ? t.boussoleFaceLever : t.boussoleFaceCoucher;
  }
  return relatif > 0
      ? t.boussoleADroite(angle: '$angle')
      : t.boussoleAGauche(angle: '$angle');
}

/// « Téléphone orienté à 212° SO ».
String libelleCapTelephone(Textes t, double cap) =>
    t.boussoleCapTelephone(cap: libelleCap(t, cap));

/// Message d'une demande de position qui n'a pas abouti.
String? messagePosition(Textes t, EtatPosition etat, {bool web = surLeWeb}) =>
    switch (etat) {
      EtatPosition.obtenue => null,
      EtatPosition.refusee => t.positionRefusee,
      EtatPosition.refuseeDefinitivement when web => t.positionRefuseeSite,
      EtatPosition.refuseeDefinitivement => t.positionRefuseeDefinitivement,
      EtatPosition.desactivee => t.positionDesactivee,
      EtatPosition.indisponible => t.positionIndisponible,
    };

/// Message d'une recherche ; `null` si des communes ou des [villes] sont
/// trouvées. Un échec du réseau est toujours dit : il manque des communes.
String? messageRecherche(
  Textes t,
  ResultatRecherche r, {
  bool villes = false,
}) => switch (r.etat) {
  EtatRecherche.trouve =>
    r.lieux.isEmpty && !villes ? t.rechercheAucunLieu : null,
  EtatRecherche.horsLigne => t.rechercheHorsLigne,
  EtatRecherche.erreur => t.rechercheErreur,
};

/// « Pas d'heure dorée complète ce jour-là » (régions polaires). Mais si
/// le soleil reste sous +6° à midi ([midiDeg]) sans descendre sous −4°,
/// la lumière est dorée sans interruption (Reykjavik en décembre, E13).
String creneauAbsent(Textes t, double midiDeg, {required bool bleue}) => bleue
    ? t.heureBleueAbsente
    : midiDeg > hauteurDoreeBasDeg && midiDeg < hauteurDoreeHautDeg
    ? t.heureDoreeSansInterruption
    : t.heureDoreeAbsente;
