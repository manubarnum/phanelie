/// Identifiants fixes des rubriques, des outils et des fiches, et liste unique
/// des outils. Les noms des valeurs servent de clés dans les données JSON : ne
/// pas les renommer.
library;

enum RubriqueId { comprendre, surLeTerrain, postProduction, parSujet }

enum OutilId {
  exposition,
  profondeurChamp,
  capteurs,
  balanceBlancs,
  raw,
  heureDoree,
  composition,
  collimateurs,
  mesureLumiere,
  priseDeVue,
  compressionJpeg,
  developpement,
  retouche,
}

enum FicheSujetId {
  portrait,
  paysage,
  sportAction,
  animaux,
  macro,
  nuitEtoiles,
  architecture,
  photoDeRue,
  filePoseLongue,
  natureMorte,
}

/// Une entrée de la liste [outils].
class DescriptionOutil {
  const DescriptionOutil(this.id, this.rubrique);

  final OutilId id;
  final RubriqueId rubrique;
}

/// La liste unique des outils : elle seule fixe l'ordre d'affichage et la
/// rubrique de chacun.
const List<DescriptionOutil> outils = [
  DescriptionOutil(OutilId.exposition, RubriqueId.comprendre),
  DescriptionOutil(OutilId.profondeurChamp, RubriqueId.comprendre),
  DescriptionOutil(OutilId.capteurs, RubriqueId.comprendre),
  DescriptionOutil(OutilId.balanceBlancs, RubriqueId.comprendre),
  DescriptionOutil(OutilId.heureDoree, RubriqueId.surLeTerrain),
  DescriptionOutil(OutilId.composition, RubriqueId.surLeTerrain),
  DescriptionOutil(OutilId.collimateurs, RubriqueId.surLeTerrain),
  DescriptionOutil(OutilId.mesureLumiere, RubriqueId.surLeTerrain),
  DescriptionOutil(OutilId.priseDeVue, RubriqueId.surLeTerrain),
  DescriptionOutil(OutilId.raw, RubriqueId.postProduction),
  DescriptionOutil(OutilId.compressionJpeg, RubriqueId.postProduction),
  DescriptionOutil(OutilId.developpement, RubriqueId.postProduction),
  DescriptionOutil(OutilId.retouche, RubriqueId.postProduction),
];
