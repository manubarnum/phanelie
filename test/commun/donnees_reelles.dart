import 'dart:io';

import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/parcours.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/commun/lecture_donnees.dart';

String _lire(String chemin) => File(chemin).readAsStringSync();

/// Les fiches de l'appli, lues sans passer par les assets.
List<FicheSujet> fichesReelles([Langue langue = Langue.fr]) => fichesDepuisJson(
  _lire(cheminDonnees('fiches_sujets')),
  _lire(cheminTextes('fiches_sujets', langue)),
  langue: langue,
);

/// Les étapes du parcours, lues sans passer par les assets.
List<EtapeParcours> etapesReelles([Langue langue = Langue.fr]) =>
    etapesDepuisJson(
      _lire(cheminDonnees('parcours')),
      _lire(cheminTextes('parcours', langue)),
      langue: langue,
    );
