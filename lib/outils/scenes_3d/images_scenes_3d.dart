// Images des défis photo, calculées d'avance par `design/scenes/`, et crédits
// de ce qui y figure.

import '../../calcul/scenes_3d.dart';

/// Dossier des images d'une scène.
String dossierScene(SceneId scene) => switch (scene) {
  SceneId.natureMorte => 'assets/images/scenes/nature-morte/',
};

/// L'image d'une scène, point fait sur [point] à cette [ouverture].
String cheminScene(SceneId scene, SujetScene point, int ouverture) =>
    '${dossierScene(scene)}${fichierScene(point, ouverture)}';

/// Un objet ou un décor de Poly Haven, sous licence CC0.
class CreditScene {
  const CreditScene({required this.fichier, required this.auteur});

  final String fichier;

  /// Un ou plusieurs noms.
  final String auteur;

  String get page => 'https://polyhaven.com/a/$fichier';
}

/// Ce qui compose les scènes.
const List<CreditScene> creditsScenes = [
  CreditScene(
    fichier: 'symmetrical_garden_02',
    auteur: 'Dimitrios Savva, Jarod Guest',
  ),
  CreditScene(fichier: 'wooden_picnic_table', auteur: 'Ulan Cabanilla'),
  CreditScene(fichier: 'lemon', auteur: 'Kuutti Siitonen'),
  CreditScene(
    fichier: 'tea_set_01',
    auteur: 'James Ray Cock, Rico Cilliers, Jurita Burger',
  ),
  CreditScene(fichier: 'food_lime_01', auteur: 'Oliver Harries'),
];
