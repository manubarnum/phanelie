// Données en deux fichiers JSON : la structure (réglages, bonnes réponses,
// conditions), commune à toutes les langues, et les textes, un fichier par
// langue. Dart pur.

import 'dart:convert';

import '../commun/format_nombres.dart';
import '../commun/typographie.dart';

/// Réunit [structure] et [textes], deux objets JSON, en un seul.
///
/// Les textes suivent le plan de la structure :
/// - dans une liste d'objets qui ont un `id`, les textes sont rangés sous cet
///   identifiant (`"fiches": {"portrait": {…}}`) ;
/// - dans une autre liste, ils sont dans le même ordre et en même nombre.
///
/// Une traduction ne peut donc changer ni un réglage ni une bonne réponse :
/// une valeur présente des deux côtés, un nombre parmi les textes, un
/// identifiant ou une liste qui ne correspondent pas lèvent une
/// [FormatException]. Les textes sont typographiés selon la [langue].
Map<String, dynamic> reunirDonnees(
  String structure,
  String textes, {
  Langue langue = Langue.fr,
}) {
  final Object? s = jsonDecode(structure);
  final Object? t = jsonDecode(textes);
  if (s is! Map<String, dynamic> || t is! Map<String, dynamic>) {
    throw const FormatException('Objet JSON attendu à la racine');
  }
  return _reunirObjets(s, t, '', langue);
}

Map<String, dynamic> _reunirObjets(
  Map<String, dynamic> s,
  Map<String, dynamic> t,
  String ou,
  Langue langue,
) => {
  ...s,
  for (final MapEntry(key: cle, value: texte) in t.entries)
    cle: s.containsKey(cle)
        ? _reunir(s[cle], texte, '$ou/$cle', langue)
        : _typographie(texte, '$ou/$cle', langue),
};

Object? _reunir(Object? s, Object? t, String ou, Langue langue) {
  if (s is Map<String, dynamic> && t is Map<String, dynamic>) {
    return _reunirObjets(s, t, ou, langue);
  }
  if (s is List && t is Map<String, dynamic>) {
    final ids = [for (final e in s) e is Map ? e['id'] : null];
    if (ids.toSet().length != t.length || !ids.every(t.containsKey)) {
      throw FormatException('Identifiants différents : $ou');
    }
    return [
      for (final (i, e) in s.indexed)
        _reunir(e, t[ids[i]], '$ou/${ids[i]}', langue),
    ];
  }
  if (s is List && t is List && s.length == t.length) {
    return [for (final (i, e) in s.indexed) _reunir(e, t[i], '$ou/$i', langue)];
  }
  throw FormatException('Textes et structure ne correspondent pas : $ou');
}

/// Textes sans équivalent dans la structure : que des chaînes.
Object _typographie(Object? t, String ou, Langue langue) => switch (t) {
  String() => typographier(t, langue: langue),
  List() => [for (final (i, e) in t.indexed) _typographie(e, '$ou/$i', langue)],
  Map<String, dynamic>() => {
    for (final e in t.entries)
      e.key: _typographie(e.value, '$ou/${e.key}', langue),
  },
  _ => throw FormatException('Texte attendu : $ou'),
};
