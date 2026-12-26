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

const List<String> _jours = [
  'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche', //
];

const List<String> _mois = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', //
  'septembre', 'octobre', 'novembre', 'décembre',
];

/// « 7 h 05 », « 21 h 58 » (minutes arrondies).
String libelleHeure(DateTime d) {
  final arrondi = d.add(const Duration(seconds: 30));
  return '${arrondi.hour}${_ins}h$_ins'
      '${arrondi.minute.toString().padLeft(2, '0')}';
}

/// « 7 h 09 – 7 h 23 », bornes déjà converties par l'écran.
String libelleCreneau(DateTime debut, DateTime fin) =>
    '${libelleHeure(debut)} – ${libelleHeure(fin)}';

/// « 38 min », « 1 h 12 », « 2 h », « moins d'1 min ».
String libelleDuree(Duration d) {
  final minutes = (d.inSeconds / 60).round();
  if (minutes < 1) return 'moins d’1${_ins}min';
  if (minutes < 60) return '$minutes${_ins}min';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0
      ? '$h${_ins}h'
      : '$h${_ins}h$_ins${m.toString().padLeft(2, '0')}';
}

/// « 127° SE ».
String libelleCap(Textes t, double azimutDeg) =>
    '${(azimutDeg % 360).round() % 360}°$_ins${abreviationCardinale(t, pointCardinal(azimutDeg))}';

/// Date sur deux lignes, toujours : le jour de la semaine, puis la date
/// (« Samedi\n13 décembre »), avec l'année si elle diffère de celle de
/// [maintenant] ; « Aujourd'hui\nsamedi 13 décembre » pour le jour même.
String libelleDate(DateTime date, DateTime maintenant) {
  final jour = date.day == 1 ? '1er' : '${date.day}';
  final semaine = _jours[date.weekday - 1];
  var texte = '$jour ${_mois[date.month - 1]}';
  if (date.year != maintenant.year) texte += ' ${date.year}';
  final memeJour =
      date.year == maintenant.year &&
      date.month == maintenant.month &&
      date.day == maintenant.day;
  return memeJour
      ? 'Aujourd’hui\n$semaine $texte'
      : '${semaine[0].toUpperCase()}${semaine.substring(1)}\n$texte';
}

/// Nom affiché d'un lieu.
String libelleLieu(Lieu lieu, {bool web = surLeWeb}) => !lieu.estPosition
    ? lieu.nom
    : web
    ? 'Ma position'
    : 'Position du téléphone';

/// Bouton qui demande la position.
String libelleBoutonPosition({bool web = surLeWeb}) =>
    web ? 'Utiliser ma position' : 'Utiliser la position du téléphone';

/// « 76220 · Seine-Maritime » ; coordonnées pour la position du téléphone.
String detailLieu(Lieu lieu) {
  if (lieu.estPosition) return libelleCoordonnees(lieu);
  return [
    lieu.codePostal,
    lieu.departement,
  ].whereType<String>().where((t) => t.isNotEmpty).join(' · ');
}

/// « 49,48° N · 1,71° E » (deux décimales).
String libelleCoordonnees(Lieu lieu) {
  String angle(double v, String positif, String negatif) =>
      '${formaterDecimal(v.abs(), decimales: 2, fixe: true)}°$_ins'
      '${v >= 0 ? positif : negatif}';
  return '${angle(lieu.latitude, 'N', 'S')} · '
      '${angle(lieu.longitude, 'E', 'O')}';
}

/// Affiché quand le lieu est probablement dans un autre fuseau que le
/// téléphone (`autreFuseauProbable`).
String avertissementFuseau({bool web = surLeWeb}) =>
    'Heures données à l’heure ${web ? 'de votre navigateur' : 'du téléphone'}, '
    'qui n’est sans doute pas celle de ce lieu.';

/// Message quand le lever ou le coucher manque (régions polaires). Sur la
/// ligne du [lever], le dernier jour du soleil de minuit, le soleil se
/// couche ce jour-là : il était déjà levé (E13).
String soleilSansLeverNiCoucher(CreneauxLumiere c, {bool lever = false}) {
  if (lever && c.coucher != null) return 'Déjà levé$_ins: soleil de minuit.';
  return c.hauteurMidiDeg < hauteurLeverDeg
      ? 'Le soleil ne se lève pas ce jour-là.'
      : 'Le soleil ne se couche pas ce jour-là.';
}

/// Aide sur l'heure dorée et l'heure bleue. Soleil couché, plus de
/// lumière rasante ; et les horaires supposent un horizon dégagé.
const String aideLumieres =
    'Heure dorée$_ins: soleil bas, de 6° au-dessus de l’horizon à 4° '
    'au-dessous. Lumière chaude et rasante tant qu’il est levé, puis douce '
    'et colorée. Heure bleue$_ins: soleil de 4° à 6° sous l’horizon, ciel '
    'bleu profond et lumières de la ville. Horaires pour un horizon '
    'dégagé$_ins: une colline ou un immeuble cache le soleil plus tôt.';

/// Consigne de la boussole d'après l'angle [relatif] (degrés, de −180 à
/// +180, positif à droite) du lever ([lever] vrai) ou du coucher.
String guideBoussole(double relatif, {required bool lever}) {
  final angle = relatif.abs().round();
  if (angle <= 5) {
    return lever
        ? 'Vous faites face au lever du soleil.'
        : 'Vous faites face au coucher du soleil.';
  }
  return 'Tournez-vous de $angle° vers la '
      '${relatif > 0 ? 'droite' : 'gauche'}.';
}

/// « Téléphone orienté à 212° SO ».
String libelleCapTelephone(Textes t, double cap) =>
    'Téléphone orienté à ${libelleCap(t, cap)}';

const String messageEtalonnage =
    'Calibrez la boussole$_ins: faites un mouvement en 8 avec le téléphone.';

const String aideBoussole =
    'Tenez le téléphone à plat, haut de l’écran vers l’horizon, ou debout, '
    'objectif vers l’horizon. Éloignez-le des objets métalliques et des '
    'aimants.';

/// Message d'une demande de position qui n'a pas abouti.
String? messagePosition(EtatPosition etat, {bool web = surLeWeb}) =>
    switch (etat) {
      EtatPosition.obtenue => null,
      EtatPosition.refusee =>
        'Sans l’accès à la position, choisissez une commune ou un lieu '
            'enregistré.',
      EtatPosition.refuseeDefinitivement when web =>
        'L’accès à la position est refusé pour ce site. Autorisez-le dans les '
            'réglages du navigateur, ou choisissez une commune.',
      EtatPosition.refuseeDefinitivement =>
        'L’accès à la position est refusé pour Phanélie. Vous pouvez '
            'l’autoriser dans les réglages, ou choisir une commune.',
      EtatPosition.desactivee => 'La localisation du téléphone est désactivée.',
      EtatPosition.indisponible =>
        'Position introuvable pour le moment. Réessayez, ou choisissez une '
            'commune.',
    };

/// Saisie de moins de 3 caractères : le service la refuse, or Eu et Ry
/// sont des communes. Il accepte le nom suivi du code postal.
const String messageNomCourt =
    'Tapez au moins 3${_ins}caractères. Pour un nom court, ajoutez le code '
    'postal$_ins: «${_ins}Eu 76260$_ins».';

/// Message d'une recherche de commune ; `null` si des communes sont
/// trouvées.
String? messageRecherche(ResultatRecherche r) => switch (r.etat) {
  EtatRecherche.trouve => r.lieux.isEmpty ? 'Aucune commune trouvée.' : null,
  EtatRecherche.horsLigne =>
    'Pas de connexion$_ins: la recherche d’une commune a besoin du réseau. '
        'Les lieux enregistrés restent disponibles.',
  EtatRecherche.erreur =>
    'La recherche n’a pas abouti. Réessayez dans un instant.',
};

/// Info-bulle de la boussole : le cap est corrigé de la déclinaison
/// magnétique du lieu choisi (modèle WMM de 2027 pour les écarts cités).
const String aideCapMagnetique =
    'Cap corrigé de la déclinaison magnétique du lieu choisi$_ins: la '
    'boussole vise le nord géographique. Sans cette correction, l’écart '
    'atteindrait 4° en France métropolitaine, et de 9 à 19° outre-mer.';

/// « Pas d'heure dorée complète ce jour-là » (régions polaires). Mais si
/// le soleil reste sous +6° à midi ([midiDeg]) sans descendre sous −4°,
/// la lumière est dorée sans interruption (Reykjavik en décembre, E13).
String creneauAbsent(String nom, double midiDeg) =>
    nom == 'heure dorée' &&
        midiDeg > hauteurDoreeBasDeg &&
        midiDeg < hauteurDoreeHautDeg
    ? 'Soleil bas toute la journée$_ins: lumière dorée sans interruption'
    : 'Pas d’$nom complète ce jour-là';
