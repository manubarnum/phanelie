// Fuseaux horaires des villes d'Europe. Dart pur : ni Android ni le navigateur
// ne donnent à Dart l'heure d'un autre lieu.

/// Heure légale d'un fuseau : décalage d'hiver en minutes, et heure d'été ou
/// non. Tous les pays d'Europe qui l'ont changent au même instant : 1 h UTC,
/// le dernier dimanche de mars et d'octobre.
class Fuseau {
  const Fuseau(this.hiverMinutes, {required this.ete});

  final int hiverMinutes;
  final bool ete;

  /// Décalage avec l'heure UTC à l'[instant] donné.
  Duration decalage(DateTime instant) {
    final utc = instant.toUtc();
    final enEte =
        ete &&
        !utc.isBefore(_dernierDimanche(utc.year, DateTime.march)) &&
        utc.isBefore(_dernierDimanche(utc.year, DateTime.october));
    return Duration(minutes: hiverMinutes + (enEte ? 60 : 0));
  }

  /// 1 h UTC, le dernier dimanche d'un [mois] de 31 jours.
  static DateTime _dernierDimanche(int annee, int mois) => DateTime.utc(
    annee,
    mois,
    31 - DateTime.utc(annee, mois, 31).weekday % 7,
    1,
  );
}

/// Fuseaux de `assets/donnees/villes.txt`, par nom de la base IANA. Vérifiés
/// par `design/villes/villes.py`, de 2026 à 2031 : à refaire si un pays change
/// d'heure légale ou si l'heure d'été est supprimée.
const Map<String, Fuseau> fuseaux = {
  'Africa/Ceuta': Fuseau(60, ete: true),
  'Asia/Famagusta': Fuseau(120, ete: true),
  'Asia/Nicosia': Fuseau(120, ete: true),
  'Atlantic/Azores': Fuseau(-60, ete: true),
  'Atlantic/Canary': Fuseau(0, ete: true),
  'Atlantic/Faroe': Fuseau(0, ete: true),
  'Atlantic/Madeira': Fuseau(0, ete: true),
  'Atlantic/Reykjavik': Fuseau(0, ete: false),
  'Europe/Amsterdam': Fuseau(60, ete: true),
  'Europe/Andorra': Fuseau(60, ete: true),
  'Europe/Astrakhan': Fuseau(240, ete: false),
  'Europe/Athens': Fuseau(120, ete: true),
  'Europe/Belgrade': Fuseau(60, ete: true),
  'Europe/Berlin': Fuseau(60, ete: true),
  'Europe/Bratislava': Fuseau(60, ete: true),
  'Europe/Brussels': Fuseau(60, ete: true),
  'Europe/Bucharest': Fuseau(120, ete: true),
  'Europe/Budapest': Fuseau(60, ete: true),
  'Europe/Chisinau': Fuseau(120, ete: true),
  'Europe/Copenhagen': Fuseau(60, ete: true),
  'Europe/Dublin': Fuseau(0, ete: true),
  'Europe/Gibraltar': Fuseau(60, ete: true),
  'Europe/Guernsey': Fuseau(0, ete: true),
  'Europe/Helsinki': Fuseau(120, ete: true),
  'Europe/Isle_of_Man': Fuseau(0, ete: true),
  'Europe/Istanbul': Fuseau(180, ete: false),
  'Europe/Jersey': Fuseau(0, ete: true),
  'Europe/Kaliningrad': Fuseau(120, ete: false),
  'Europe/Kirov': Fuseau(180, ete: false),
  'Europe/Kyiv': Fuseau(120, ete: true),
  'Europe/Lisbon': Fuseau(0, ete: true),
  'Europe/Ljubljana': Fuseau(60, ete: true),
  'Europe/London': Fuseau(0, ete: true),
  'Europe/Luxembourg': Fuseau(60, ete: true),
  'Europe/Madrid': Fuseau(60, ete: true),
  'Europe/Malta': Fuseau(60, ete: true),
  'Europe/Mariehamn': Fuseau(120, ete: true),
  'Europe/Minsk': Fuseau(180, ete: false),
  'Europe/Monaco': Fuseau(60, ete: true),
  'Europe/Moscow': Fuseau(180, ete: false),
  'Europe/Oslo': Fuseau(60, ete: true),
  'Europe/Paris': Fuseau(60, ete: true),
  'Europe/Podgorica': Fuseau(60, ete: true),
  'Europe/Prague': Fuseau(60, ete: true),
  'Europe/Riga': Fuseau(120, ete: true),
  'Europe/Rome': Fuseau(60, ete: true),
  'Europe/Samara': Fuseau(240, ete: false),
  'Europe/San_Marino': Fuseau(60, ete: true),
  'Europe/Sarajevo': Fuseau(60, ete: true),
  'Europe/Saratov': Fuseau(240, ete: false),
  'Europe/Simferopol': Fuseau(180, ete: false),
  'Europe/Skopje': Fuseau(60, ete: true),
  'Europe/Sofia': Fuseau(120, ete: true),
  'Europe/Stockholm': Fuseau(60, ete: true),
  'Europe/Tallinn': Fuseau(120, ete: true),
  'Europe/Tirane': Fuseau(60, ete: true),
  'Europe/Ulyanovsk': Fuseau(240, ete: false),
  'Europe/Vaduz': Fuseau(60, ete: true),
  'Europe/Vienna': Fuseau(60, ete: true),
  'Europe/Vilnius': Fuseau(120, ete: true),
  'Europe/Volgograd': Fuseau(180, ete: false),
  'Europe/Warsaw': Fuseau(60, ete: true),
  'Europe/Zagreb': Fuseau(60, ete: true),
  'Europe/Zurich': Fuseau(60, ete: true),
};
