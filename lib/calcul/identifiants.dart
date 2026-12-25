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
}

/// Nom affiché d'une rubrique.
String nomRubrique(RubriqueId rubrique) => switch (rubrique) {
  RubriqueId.comprendre => 'Comprendre',
  RubriqueId.surLeTerrain => 'Sur le terrain',
  RubriqueId.postProduction => 'Post-production',
  RubriqueId.parSujet => 'Par sujet',
};

/// Une entrée de la liste [outils].
class DescriptionOutil {
  const DescriptionOutil(this.id, this.rubrique, this.nom);

  final OutilId id;
  final RubriqueId rubrique;

  /// Nom affiché.
  final String nom;
}

/// La liste unique des outils : elle seule fixe l'ordre d'affichage et la
/// rubrique de chacun.
const List<DescriptionOutil> outils = [
  DescriptionOutil(OutilId.exposition, RubriqueId.comprendre, 'Exposition'),
  DescriptionOutil(
    OutilId.profondeurChamp,
    RubriqueId.comprendre,
    'Profondeur de champ',
  ),
  DescriptionOutil(
    OutilId.capteurs,
    RubriqueId.comprendre,
    'Capteurs et focales',
  ),
  DescriptionOutil(
    OutilId.balanceBlancs,
    RubriqueId.comprendre,
    'Balance des blancs',
  ),
  DescriptionOutil(
    OutilId.heureDoree,
    RubriqueId.surLeTerrain,
    'Heure dorée et heure bleue',
  ),
  DescriptionOutil(
    OutilId.composition,
    RubriqueId.surLeTerrain,
    'Cadrage et composition',
  ),
  DescriptionOutil(
    OutilId.collimateurs,
    RubriqueId.surLeTerrain,
    'Collimateurs et mise au point',
  ),
  DescriptionOutil(
    OutilId.mesureLumiere,
    RubriqueId.surLeTerrain,
    'Mesure de la lumière',
  ),
  DescriptionOutil(OutilId.priseDeVue, RubriqueId.surLeTerrain, 'Prise de vue'),
  DescriptionOutil(
    OutilId.raw,
    RubriqueId.postProduction,
    'Du capteur à l’image (RAW)',
  ),
  DescriptionOutil(
    OutilId.compressionJpeg,
    RubriqueId.postProduction,
    'La compression JPEG',
  ),
  DescriptionOutil(
    OutilId.developpement,
    RubriqueId.postProduction,
    'Développer un RAW',
  ),
  DescriptionOutil(
    OutilId.retouche,
    RubriqueId.postProduction,
    'Retouches élémentaires',
  ),
];
