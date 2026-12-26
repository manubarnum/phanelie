import 'dart:io';

import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/parcours.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/commun/lecture_donnees.dart';

String _textes(
  String nom,
  Langue langue,
  String Function(String json)? traduire,
) {
  final json = _lire(cheminTextes(nom, langue));
  return traduire?.call(json) ?? json;
}

String _lire(String chemin) => File(chemin).readAsStringSync();

/// Les fiches de l'appli, lues sans passer par les assets ;
/// [traduire] change leurs textes.
List<FicheSujet> fichesReelles({
  Langue langue = Langue.fr,
  String Function(String json)? traduire,
}) => fichesDepuisJson(
  _lire(cheminDonnees('fiches_sujets')),
  _textes('fiches_sujets', langue, traduire),
  langue: langue,
);

/// Les étapes du parcours, lues sans passer par les assets ;
/// [traduire] change leurs textes.
List<EtapeParcours> etapesReelles({
  Langue langue = Langue.fr,
  String Function(String json)? traduire,
}) => etapesDepuisJson(
  _lire(cheminDonnees('parcours')),
  _textes('parcours', langue, traduire),
  langue: langue,
);
