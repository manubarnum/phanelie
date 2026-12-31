// Textes des défis photo (fonctions pures, testées).

import '../../calcul/scenes_3d.dart';
import '../../commun/typographie.dart';
import '../../langues/langues.dart';

/// Ce qu'une scène donne à photographier.
String introductionScene(Textes t, SceneId scene) => switch (scene) {
  SceneId.natureMorte => t.sceneIntroNatureMorte,
};

/// L'image décrite à TalkBack, sans ce qui dépend des réglages : voir
/// [etatScene].
String descriptionScene(Textes t, SceneId scene) => switch (scene) {
  SceneId.natureMorte => t.sceneDescNatureMorte,
};

/// « Détachez le citron du fond ».
String titreDefi(Textes t, DefiScene defi) => switch (defi) {
  DefiScene.detacher => t.sceneDefiDetacher,
  DefiScene.deuxNets => t.sceneDefiDeuxNets,
};

/// « Le citron », sous « Point sur ».
String nomSujet(Textes t, SujetScene s) => switch (s) {
  SujetScene.citron => t.sceneCitron,
  SujetScene.tasse => t.sceneTasse,
  SujetScene.jardin => t.sceneJardin,
};

/// Action de TalkBack : « Loupe sur le citron ».
String actionLoupe(Textes t, SujetScene s) => switch (s) {
  SujetScene.citron => t.sceneLoupeCitron,
  SujetScene.tasse => t.sceneLoupeTasse,
  SujetScene.jardin => t.sceneLoupeJardin,
};

/// L'image décrite à TalkBack : ce qui est net, ce qui est flou.
String etatScene(Textes t, SujetScene point, int ouverture) {
  // Le citron et la tasse ne sont nets ensemble qu'à f/16.
  if (netScene(point, ouverture, SujetScene.citron) &&
      netScene(point, ouverture, SujetScene.tasse)) {
    return t.sceneEtatCitronTasse;
  }
  return switch (point) {
    SujetScene.citron => t.sceneEtatCitron,
    SujetScene.tasse => t.sceneEtatTasse,
    SujetScene.jardin => t.sceneEtatJardin,
  };
}

/// Ce que montre la photo, et quoi changer.
String texteRetour(Textes t, RetourDefi r) => typographier(switch (r) {
  RetourDefi.detacherPointAuLoin => t.sceneDetacherAuLoin,
  RetourDefi.detacherPointSurTasse => t.sceneDetacherTasse,
  RetourDefi.detacherTasseEtCitronNets => t.sceneDetacherTasseNette,
  RetourDefi.detacherFondTropNet => t.sceneDetacherFondNet,
  RetourDefi.detacherReussi => t.sceneDetacherReussi,
  RetourDefi.deuxNetsPointAuLoin => t.sceneDeuxNetsAuLoin,
  RetourDefi.deuxNetsUnSeul => t.sceneDeuxNetsUnSeul,
  RetourDefi.deuxNetsReussi => t.sceneDeuxNetsReussi,
}, langue: t.langue);

/// Aide : ce que l'image ne montre pas.
String aideDiffraction(Textes t) =>
    typographier(t.sceneDiffraction, langue: t.langue);
