// Typographie des textes venus des données (fiches, parcours) et des
// phrases du code qui citent une ouverture. Dart pur.

import 'format_nombres.dart';

/// Gluon (U+2060) : invisible, il empêche le retour à la ligne.
const String gluon = '\u2060';

final _milliers = RegExp(r'(\d) (?=\d{3}(?!\d))');
final _unites = RegExp(r'(\d) (?=(?:mm|cm|km|m|s|min|h|IL|K|px)\b|\d/\d)');
final _ponctuationHaute = RegExp(r' (?=[:;?!»])');

// Sans « (?<=…) », que les Safari antérieurs à la version 16.4 (iPhone, dans
// la version web) refusent : le caractère d'avant la barre est capturé.
final _barre = RegExp(r'([A-Za-z])/(?=[A-Za-z\d])|(\d)/(?=[A-Za-z])');

/// Espaces insécables (milliers, unités, ponctuation haute, guillemets,
/// « ≈ », « ISO »), pas de coupure après la barre de « f/8 », « A/Av » ou
/// « 1/focale », apostrophes typographiques. « 1/125 » reste tel quel ; un
/// second passage ne change rien.
String typographier(String t) => t
    .replaceAllMapped(_milliers, (m) => '${m[1]}$espaceFine')
    .replaceAllMapped(_unites, (m) => '${m[1]}$espaceInsecable')
    .replaceAll(_ponctuationHaute, espaceInsecable)
    .replaceAll('« ', '«$espaceInsecable')
    .replaceAll('≈ ', '≈$espaceInsecable')
    .replaceAll('ISO ', 'ISO$espaceInsecable')
    .replaceAllMapped(_barre, (m) => '${m[1] ?? m[2]}/$gluon')
    .replaceAll("'", '’');
