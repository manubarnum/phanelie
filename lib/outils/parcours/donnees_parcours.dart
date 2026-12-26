import '../../calcul/fiches.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/parcours.dart';
import '../../commun/format_nombres.dart';
import '../../commun/lecture_donnees.dart';
import '../../commun/lecture_memorisee.dart';
import '../../fiches/donnees_fiches.dart';

/// Nom des données du parcours (voir `lireDonnees`).
const String donneesParcours = 'parcours';

final _etapes = <Langue, LectureMemorisee<List<EtapeParcours>>>{};

/// Les 12 étapes du parcours dans la [langue], lues une seule fois (de
/// nouveau après un échec).
Future<List<EtapeParcours>> chargerEtapes(Langue langue) =>
    (_etapes[langue] ??= LectureMemorisee(
      () => lireDonnees(donneesParcours, langue, etapesDepuisJson),
    ))();

/// Ce dont les écrans du parcours ont besoin : les étapes et les fiches
/// (pour leurs titres et pour les ouvrir).
class DonneesParcours {
  const DonneesParcours({required this.etapes, required this.fiches});

  final List<EtapeParcours> etapes;
  final List<FicheSujet> fiches;

  EtapeParcours etape(EtapeParcoursId id) =>
      etapes.firstWhere((e) => e.id == id);

  FicheSujet fiche(FicheSujetId id) => fiches.firstWhere((f) => f.id == id);
}

Future<DonneesParcours> chargerDonneesParcours(Langue langue) async =>
    DonneesParcours(
      etapes: await chargerEtapes(langue),
      fiches: await chargerFiches(langue),
    );
