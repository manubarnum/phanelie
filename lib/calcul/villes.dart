// Villes d'Europe de l'outil Heure dorée, cherchées sans réseau. Dart pur.
// Liste fabriquée par design/villes/villes.py d'après GeoNames.

import 'dart:convert';

import '../commun/format_nombres.dart';
import 'plier.dart';
import 'soleil.dart';

/// Nombre de villes proposées au plus : les communes françaises suivent.
const int villesProposees = 5;

/// Une ville de `assets/donnees/villes.json`.
class Ville {
  Ville._(this._champs, this._fuseaux)
    : _noms = [
        for (final n in {
          _champs[0],
          if (_champs.length > 6)
            for (final autre in _champs[6].split(';')) autre.split('=').first,
        })
          (n, plier(n)),
      ];

  /// nom|pays|latitude|longitude|fuseau|région|nom=langues;…
  final List<String> _champs;
  final List<String> _fuseaux;

  /// Nom local, puis noms usuels dans les langues de l'appli, avec leur forme
  /// cherchée.
  final List<(String, String)> _noms;

  String get nom => _champs[0];
  String get pays => _champs[1];

  /// Nom usuel dans une [langue] : « Florence » en français pour « Firenze ».
  String nomEn(Langue langue) {
    if (_champs.length > 6) {
      for (final autre in _champs[6].split(';')) {
        final [nom, langues] = autre.split('=');
        if (langues.split(',').contains(langue.name)) return nom;
      }
    }
    return nom;
  }

  /// Lieu affiché dans une [langue]. Sa précision est le nom sous lequel il a
  /// été [trouve], s'il est différent, sinon sa région s'il a un homonyme.
  Lieu lieu(Langue langue, {String? trouve}) {
    final affiche = nomEn(langue);
    final region = _champs.length > 5 ? _champs[5] : '';
    return Lieu(
      affiche,
      double.parse(_champs[2]),
      double.parse(_champs[3]),
      precision: trouve != null && plier(trouve) != plier(affiche)
          ? trouve
          : region.isEmpty
          ? null
          : region,
      pays: pays,
      fuseau: _fuseaux[int.parse(_champs[4])],
    );
  }

  /// Meilleure correspondance avec [cherche], déjà plié : 0 pour le nom
  /// entier, 1 pour son début, 2 pour le début d'un autre mot du nom.
  (int, String)? _correspondance(String cherche) {
    (int, String)? meilleure;
    for (final (nom, plie) in _noms) {
      final rang = plie == cherche
          ? 0
          : plie.startsWith(cherche)
          ? 1
          : plie.contains(' $cherche')
          ? 2
          : null;
      if (rang != null && rang < (meilleure?.$1 ?? 3)) meilleure = (rang, nom);
    }
    return meilleure;
  }
}

/// Lit la liste des villes, de la plus peuplée à la moins peuplée.
List<Ville> villesDepuisJson(String texte) {
  final json = jsonDecode(texte) as Map<String, dynamic>;
  final fuseaux = (json['fuseaux'] as List).cast<String>();
  return [
    for (final v in json['villes'] as List)
      Ville._((v as String).split('|'), fuseaux),
  ];
}

/// Villes dont un nom correspond à [texte], au plus [villesProposees] : le
/// nom entier d'abord, puis le début du nom, sinon le début d'un autre mot ; à
/// égalité, la plus peuplée. Sous 3 caractères, le nom entier seulement.
///
/// Sans [france], les villes françaises sont laissées à la recherche de
/// communes, plus complète.
List<Lieu> chercherVilles(
  List<Ville> villes,
  String texte, {
  required Langue langue,
  bool france = false,
}) {
  final cherche = plier(texte);
  if (cherche.isEmpty) return const [];
  final rangMax = cherche.length < 3 ? 0 : 2;
  final parRang = [<Lieu>[], <Lieu>[], <Lieu>[]];
  for (final v in villes) {
    if (!france && v.pays == 'FR') continue;
    final c = v._correspondance(cherche);
    if (c == null || c.$1 > rangMax) continue;
    final rang = parRang[c.$1];
    if (rang.length < villesProposees) {
      rang.add(v.lieu(langue, trouve: c.$2));
    }
  }
  final [exacts, debuts, autres] = parRang;
  // « Lisboa » trouvée : inutile de proposer un quartier « … Lisboa ».
  return [
    ...exacts,
    ...debuts,
    if (exacts.isEmpty) ...autres,
  ].take(villesProposees).toList();
}

/// Communes françaises et villes d'Europe en une seule liste : d'abord celles
/// dont le nom est exactement [texte], puis celles qui commencent ainsi, puis
/// les autres. À égalité, les communes, puis l'ordre reçu.
List<Lieu> melangerLieux(String texte, List<Lieu> communes, List<Lieu> villes) {
  // « Eu 76260 » : le code postal ne fait pas partie du nom.
  final cherche = plier(texte.replaceAll(RegExp(r'\d+'), ' '));
  int rang(Lieu l) {
    final noms = [plier(l.nom), if (l.pays != null) plier(l.precision ?? '')];
    if (noms.contains(cherche)) return 0;
    return noms.any((n) => n.startsWith(cherche)) ? 1 : 2;
  }

  final tous = [...communes, ...villes];
  return [
    for (var r = 0; r < 3; r++)
      for (final l in tous)
        if (rang(l) == r) l,
  ];
}
