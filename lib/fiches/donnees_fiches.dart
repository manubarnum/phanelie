import '../calcul/fiches.dart';
import '../commun/format_nombres.dart';
import '../commun/lecture_donnees.dart';
import '../commun/lecture_memorisee.dart';

/// Nom des données des fiches « Par sujet » (voir `lireDonnees`).
const String donneesFiches = 'fiches_sujets';

final _fiches = <Langue, LectureMemorisee<List<FicheSujet>>>{};

/// Les 10 fiches dans la [langue], lues une seule fois dans les assets (aucun
/// réseau ; de nouveau après un échec).
Future<List<FicheSujet>> chargerFiches(Langue langue) =>
    (_fiches[langue] ??= LectureMemorisee(
      () => lireDonnees(donneesFiches, langue, fichesDepuisJson),
    ))();
