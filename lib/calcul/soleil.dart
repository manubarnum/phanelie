// Outil 6 — Heure dorée et heure bleue : position du soleil (algorithme NOAA)
// et créneaux de lumière. Dart pur, aucun import Flutter.
//
// Conventions :
// - latitude en degrés, positive au nord ; longitude en degrés, positive à l'est ;
// - azimut en degrés, 0 = nord, sens horaire (90 = est, 180 = sud, 270 = ouest) ;
// - hauteur en degrés au-dessus de l'horizon, GÉOMÉTRIQUE (sans réfraction :
//   le seuil de lever/coucher −0,833° la contient déjà) ;
// - tous les instants renvoyés sont en UTC ; la conversion est faite par l'écran.

import 'fuseaux.dart';

import 'dart:math';

/// Haut de l'heure dorée : soleil à +6° (degrés).
const double hauteurDoreeHautDeg = 6.0;

/// Bas de l'heure dorée, haut de l'heure bleue : soleil à −4° (degrés).
const double hauteurDoreeBasDeg = -4.0;

/// Bas de l'heure bleue : soleil à −6° (degrés).
const double hauteurBleueBasDeg = -6.0;

/// Lever et coucher : centre du soleil à −0,833° (réfraction et demi-diamètre).
const double hauteurLeverDeg = -0.833;

const int _msParJour = 86400000;
const int _msParMinute = 60000;
const int _douzeHeuresMs = 12 * 60 * _msParMinute;

double _rad(double degres) => degres * pi / 180;
double _deg(double radians) => radians * 180 / pi;

/// Position du soleil à un instant donné.
class PositionSoleil {
  /// Crée une position ([hauteurDeg] et [azimutDeg] en degrés).
  const PositionSoleil(this.hauteurDeg, this.azimutDeg);

  /// Hauteur géométrique au-dessus de l'horizon, en degrés (négative sous l'horizon).
  final double hauteurDeg;

  /// Azimut en degrés dans [0, 360[ : 0 = nord, sens horaire.
  final double azimutDeg;
}

/// Déclinaison (radians) et équation du temps (minutes) à un instant.
class _Ephemeride {
  const _Ephemeride(this.declinaisonRad, this.equationTempsMin);
  final double declinaisonRad;
  final double equationTempsMin;
}

/// Formules NOAA ; [ms] = millisecondes depuis l'époque Unix (UTC).
_Ephemeride _ephemeride(int ms) {
  // Siècles juliens depuis J2000.
  final t = (ms / _msParJour + 2440587.5 - 2451545.0) / 36525.0;
  final l0Deg = (280.46646 + 36000.76983 * t) % 360;
  final l0 = _rad(l0Deg);
  final m = _rad((357.52911 + 35999.05029 * t) % 360);
  final e = 0.016708634 - 0.000042037 * t;
  // Équation du centre, en degrés.
  final c =
      (1.914602 - 0.004817 * t) * sin(m) +
      (0.019993 - 0.000101 * t) * sin(2 * m) +
      0.000289 * sin(3 * m);
  final omega = _rad(125.04 - 1934.136 * t);
  final lambda = _rad(l0Deg + c - 0.00569 - 0.00478 * sin(omega));
  final epsilon = _rad(23.43929 - 0.013004 * t + 0.00256 * cos(omega));
  final delta = asin(sin(epsilon) * sin(lambda));
  final tanDemi = tan(epsilon / 2);
  final y = tanDemi * tanDemi;
  final equation =
      4 *
      _deg(
        y * sin(2 * l0) -
            2 * e * sin(m) +
            4 * e * y * sin(m) * cos(2 * l0) -
            0.5 * y * y * sin(4 * l0) -
            1.25 * e * e * sin(2 * m),
      );
  return _Ephemeride(delta, equation);
}

PositionSoleil _position(int ms, double latitude, double longitude) {
  final eph = _ephemeride(ms);
  final minutesUtc = (ms % _msParJour) / _msParMinute;
  // Temps solaire vrai (minutes), ramené dans [0, 1440[.
  final tempsSolaire =
      (minutesUtc + eph.equationTempsMin + 4 * longitude) % 1440;
  // Angle horaire : négatif le matin, nul au midi solaire, positif le soir.
  final ah = _rad(tempsSolaire / 4 - 180);
  final phi = _rad(latitude);
  final delta = eph.declinaisonRad;
  final sinH = sin(phi) * sin(delta) + cos(phi) * cos(delta) * cos(ah);
  final hauteur = _deg(asin(sinH.clamp(-1.0, 1.0)));
  final azimut =
      (_deg(atan2(sin(ah), cos(ah) * sin(phi) - tan(delta) * cos(phi))) + 180) %
      360;
  return PositionSoleil(hauteur, azimut);
}

/// Midi solaire (ms depuis l'époque Unix) du jour UTC [jour] :
/// 720 − 4·longitude − équation du temps, en minutes. Deux passes, pour
/// évaluer l'équation du temps à l'instant trouvé.
int _midiSolaire(DateTime jour, double longitude) {
  final minuit = jour.millisecondsSinceEpoch;
  var midi = minuit + _douzeHeuresMs;
  for (var i = 0; i < 2; i++) {
    final equation = _ephemeride(midi).equationTempsMin;
    midi = minuit + ((720 - 4 * longitude - equation) * _msParMinute).round();
  }
  return midi;
}

/// Hauteur géométrique (sans réfraction) et azimut du soleil à [instant]
/// (ramené en UTC), pour un lieu donné ([latitude] nord positive,
/// [longitude] est positive, en degrés).
PositionSoleil positionSoleil(
  DateTime instant,
  double latitude,
  double longitude,
) => _position(instant.millisecondsSinceEpoch, latitude, longitude);

/// Un créneau de lumière, bornes en UTC.
class Creneau {
  /// Crée un créneau de [debut] à [fin] (UTC).
  const Creneau(this.debut, this.fin);

  /// Début du créneau (UTC).
  final DateTime debut;

  /// Fin du créneau (UTC).
  final DateTime fin;

  /// Durée en minutes, arrondie à la minute la plus proche.
  int get dureeMinutes => (fin.difference(debut).inSeconds / 60).round();
}

/// Créneaux de lumière d'une journée. Chaque champ peut être `null`,
/// séparément (hautes latitudes : passage absent ce jour-là).
class CreneauxLumiere {
  /// Crée le résultat d'une journée.
  const CreneauxLumiere({
    this.heureBleueMatin,
    this.heureDoreeMatin,
    this.heureDoreeSoir,
    this.heureBleueSoir,
    this.lever,
    this.coucher,
    this.azimutLeverDeg,
    this.azimutCoucherDeg,
    required this.midiSolaire,
    required this.hauteurMidiDeg,
  });

  /// Heure bleue du matin : soleil de −6° à −4°.
  final Creneau? heureBleueMatin;

  /// Heure dorée du matin : soleil de −4° à +6°.
  final Creneau? heureDoreeMatin;

  /// Heure dorée du soir : soleil de +6° à −4°.
  final Creneau? heureDoreeSoir;

  /// Heure bleue du soir : soleil de −4° à −6°.
  final Creneau? heureBleueSoir;

  /// Lever du soleil (−0,833°), en UTC.
  final DateTime? lever;

  /// Coucher du soleil (−0,833°), en UTC.
  final DateTime? coucher;

  /// Azimut du soleil au lever, en degrés (0 = nord, sens horaire).
  final double? azimutLeverDeg;

  /// Azimut du soleil au coucher, en degrés (0 = nord, sens horaire).
  final double? azimutCoucherDeg;

  /// Midi solaire (soleil plein sud dans l'hémisphère nord), en UTC.
  /// Toujours défini, même en région polaire.
  final DateTime midiSolaire;

  /// Hauteur du soleil au midi solaire, en degrés ; négative en nuit
  /// polaire (le soleil ne se lève pas).
  final double hauteurMidiDeg;
}

/// Créneaux du jour civil (année, mois, jour de [date]) au lieu donné.
///
/// La recherche est centrée sur le midi solaire du lieu (±12 h), et non sur
/// le jour UTC : pour une longitude éloignée, le coucher peut tomber le
/// lendemain en UTC.
///
/// Lève une [ArgumentError] si |latitude| > 90 ou |longitude| > 180.
///
/// Seuls l'année, le mois et le jour de [date] comptent : c'est le jour civil
/// du lieu. [decalageLieu] est le décalage UTC du lieu ce jour-là ; sans lui,
/// le résultat peut être décalé d'un jour près de la ligne de changement de
/// date (Wallis : longitude −176°, mais UTC+12).
///
/// Un créneau dont une seule borne existe vaut `null` (soleil bas toute la
/// journée, aux hautes latitudes).
CreneauxLumiere creneaux(
  DateTime date,
  double latitude,
  double longitude, {
  Duration? decalageLieu,
}) {
  if (!(latitude.abs() <= 90)) {
    throw ArgumentError.value(
      latitude,
      'latitude',
      'doit être entre −90 et 90',
    );
  }
  if (!(longitude.abs() <= 180)) {
    throw ArgumentError.value(
      longitude,
      'longitude',
      'doit être entre −180 et 180',
    );
  }

  final jour = DateTime.utc(date.year, date.month, date.day);
  var midi = _midiSolaire(jour, longitude);
  if (decalageLieu != null) {
    final local = DateTime.fromMillisecondsSinceEpoch(
      midi,
      isUtc: true,
    ).add(decalageLieu);
    final ecartJours = DateTime.utc(
      local.year,
      local.month,
      local.day,
    ).difference(jour).inDays;
    if (ecartJours != 0) {
      midi = _midiSolaire(jour.subtract(Duration(days: ecartJours)), longitude);
    }
  }

  // Bissection de (hauteur − seuil), précision 1 s. `null` si le seuil
  // n'est pas encadré par les hauteurs aux deux bornes.
  DateTime? passage(double seuilDeg, {required bool matin}) {
    var a = matin ? midi - _douzeHeuresMs : midi;
    var b = matin ? midi : midi + _douzeHeuresMs;
    double ecart(int ms) =>
        _position(ms, latitude, longitude).hauteurDeg - seuilDeg;
    final negatifEnA = ecart(a) < 0;
    if (negatifEnA == (ecart(b) < 0)) return null;
    while (b - a > 1000) {
      final milieu = (a + b) ~/ 2;
      if ((ecart(milieu) < 0) == negatifEnA) {
        a = milieu;
      } else {
        b = milieu;
      }
    }
    return DateTime.fromMillisecondsSinceEpoch((a + b) ~/ 2, isUtc: true);
  }

  Creneau? creneau(DateTime? debut, DateTime? fin) =>
      (debut == null || fin == null) ? null : Creneau(debut, fin);

  final bleuMatin = passage(hauteurBleueBasDeg, matin: true);
  final basMatin = passage(hauteurDoreeBasDeg, matin: true);
  final lever = passage(hauteurLeverDeg, matin: true);
  final hautMatin = passage(hauteurDoreeHautDeg, matin: true);
  final hautSoir = passage(hauteurDoreeHautDeg, matin: false);
  final coucher = passage(hauteurLeverDeg, matin: false);
  final basSoir = passage(hauteurDoreeBasDeg, matin: false);
  final bleuSoir = passage(hauteurBleueBasDeg, matin: false);

  final midiSolaire = DateTime.fromMillisecondsSinceEpoch(midi, isUtc: true);
  return CreneauxLumiere(
    midiSolaire: midiSolaire,
    hauteurMidiDeg: _position(midi, latitude, longitude).hauteurDeg,
    heureBleueMatin: creneau(bleuMatin, basMatin),
    heureDoreeMatin: creneau(basMatin, hautMatin),
    heureDoreeSoir: creneau(hautSoir, basSoir),
    heureBleueSoir: creneau(basSoir, bleuSoir),
    lever: lever,
    coucher: coucher,
    azimutLeverDeg: lever == null
        ? null
        : positionSoleil(lever, latitude, longitude).azimutDeg,
    azimutCoucherDeg: coucher == null
        ? null
        : positionSoleil(coucher, latitude, longitude).azimutDeg,
  );
}

/// Les huit directions, dans le sens horaire à partir du nord.
enum PointCardinal {
  nord,
  nordEst,
  est,
  sudEst,
  sud,
  sudOuest,
  ouest,
  nordOuest,
}

/// Direction d'un azimut en degrés (0 = nord, sens horaire).
/// Indice = ⌊(azimut + 22,5) ÷ 45⌋ modulo 8.
PointCardinal pointCardinal(double azimutDeg) {
  final azimut = azimutDeg % 360;
  return PointCardinal.values[((azimut + 22.5) / 45).floor() % 8];
}

/// Vrai si le lieu est probablement dans un autre fuseau que le téléphone :
/// |longitude ÷ 15 − décalage UTC en heures| > 1,75 h. Avec 1,5 h, la
/// Galice (1,57 h) déclenchait l'avertissement à tort ; à 1,75 h, aucune
/// commune française ne tombe entre les deux seuils pour un téléphone à
/// l'heure de Paris (Mayotte, la plus proche : 2,02 h).
///
/// [decalageUtc] doit être le décalage **hors heure d'été** du téléphone (le
/// plus petit des décalages du 1er janvier et du 1er juillet), sinon la
/// règle se déclenche à tort en France l'été.
bool autreFuseauProbable(double longitude, Duration decalageUtc) =>
    (longitude / 15 - decalageUtc.inMinutes / 60).abs() > 1.75;

/// Écart entre l'heure de [lieu] et celle du téléphone le jour affiché :
/// positif s'il est plus tard dans ce lieu. `null` si son fuseau n'est pas
/// connu (voir [autreFuseauProbable]). [midi] est midi ce jour-là, à l'heure
/// du téléphone : loin d'un changement d'heure, qui a lieu la nuit.
Duration? ecartHeure(Lieu lieu, DateTime midi, {Duration? decalageTelephone}) {
  final fuseau = lieu.fuseauConnu;
  if (fuseau == null) return null;
  return fuseau.decalage(midi) - (decalageTelephone ?? midi.timeZoneOffset);
}

/// Lieu choisi ou enregistré (coordonnées en degrés, nord et est positifs) :
/// une commune ou une ville trouvée par la recherche, ou la position du téléphone
/// ([estPosition], sans nom : l'écran l'intitule).
class Lieu {
  /// Crée un lieu.
  const Lieu(
    this.nom,
    this.latitude,
    this.longitude, {
    this.codePostal,
    this.precision,
    this.pays,
    this.fuseau,
    this.estPosition = false,
  });

  /// Position du téléphone, arrondie au centième de degré (environ 1 km) :
  /// assez pour le soleil (quelques secondes d'écart), sans garder la
  /// position exacte.
  factory Lieu.position(double latitude, double longitude) => Lieu(
    '',
    (latitude * 100).round() / 100,
    (longitude * 100).round() / 100,
    estPosition: true,
  );

  /// Relit un lieu produit par [versJson].
  /// Lève une [FormatException] si un champ obligatoire manque ou a un
  /// mauvais type, ou si les coordonnées sortent des bornes (un lieu
  /// corrompu mettrait l'écran en erreur à chaque ouverture) ; un champ
  /// facultatif de mauvais type est ignoré.
  factory Lieu.depuisJson(Map<String, dynamic> json) {
    final nom = json['nom'];
    final latitude = json['latitude'];
    final longitude = json['longitude'];
    if (nom is! String ||
        latitude is! num ||
        longitude is! num ||
        !(latitude.abs() <= 90) ||
        !(longitude.abs() <= 180)) {
      throw const FormatException('Lieu : JSON invalide');
    }
    final codePostal = json['codePostal'];
    // « departement » : lieux enregistrés jusqu'à la version 1.1.3.
    final precision = json['precision'] ?? json['departement'];
    final pays = json['pays'];
    final fuseau = json['fuseau'];
    return Lieu(
      nom,
      latitude.toDouble(),
      longitude.toDouble(),
      codePostal: codePostal is String ? codePostal : null,
      precision: precision is String ? precision : null,
      pays: pays is String ? pays : null,
      fuseau: fuseau is String ? fuseau : null,
      estPosition: json['estPosition'] == true,
    );
  }

  /// Nom affiché (commune) ; vide pour la position du téléphone.
  final String nom;

  /// Latitude en degrés, positive au nord.
  final double latitude;

  /// Longitude en degrés, positive à l'est.
  final double longitude;

  /// Code postal de la commune, s'il est connu.
  final String? codePostal;

  /// Ce qui distingue le lieu d'un autre : le département d'une commune
  /// (« Seine-Maritime »), la région ou l'autre nom d'une ville
  /// (« Firenze »).
  final String? precision;

  /// Pays d'une ville de la liste (« IT ») ; null pour une commune française.
  final String? pays;

  /// Fuseau d'une ville de la liste (« Europe/Rome »).
  final String? fuseau;

  /// Fuseau connu avec certitude : celui de la ville, ou l'heure de Paris
  /// pour une commune de métropole (outre-mer : codes postaux 97 et 98).
  Fuseau? get fuseauConnu {
    final code = codePostal;
    if (fuseau != null) return fuseaux[fuseau];
    if (code == null || code.startsWith(RegExp('9[78]'))) return null;
    return fuseaux['Europe/Paris'];
  }

  /// Vrai pour la position du téléphone.
  final bool estPosition;

  /// Forme JSON : `{ nom, latitude, longitude }`, plus `codePostal`,
  /// `precision`, `pays`, `fuseau` et `estPosition` quand ils sont renseignés.
  Map<String, dynamic> versJson() => {
    'nom': nom,
    'latitude': latitude,
    'longitude': longitude,
    'codePostal': ?codePostal,
    'precision': ?precision,
    'pays': ?pays,
    'fuseau': ?fuseau,
    if (estPosition) 'estPosition': true,
  };

  /// Même lieu : mêmes nom, code postal, pays et nature, coordonnées à
  /// 0,001° près (environ 100 m).
  @override
  bool operator ==(Object other) =>
      other is Lieu &&
      other.nom == nom &&
      other.codePostal == codePostal &&
      other.pays == pays &&
      other.estPosition == estPosition &&
      (other.latitude - latitude).abs() < 0.001 &&
      (other.longitude - longitude).abs() < 0.001;

  @override
  int get hashCode => Object.hash(nom, codePostal, pays, estPosition);

  @override
  String toString() => 'Lieu($nom, $latitude, $longitude)';
}

/// Lieu du premier lancement (pas de dernier lieu, GPS refusé, pas de
/// réseau) : Gournay-en-Bray, coordonnées de la Géoplateforme.
const Lieu lieuParDefaut = Lieu(
  'Gournay-en-Bray',
  49.482734,
  1.714086,
  codePostal: '76220',
  precision: 'Seine-Maritime',
);
