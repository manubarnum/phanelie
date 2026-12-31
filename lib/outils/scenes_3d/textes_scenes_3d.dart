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

/// « Le citron », sous « Mise au point ».
String nomPoint(Textes t, PointScene p) => switch (p) {
  PointScene.citron => t.sceneCitron,
  PointScene.entre => t.sceneEntre,
  PointScene.tasse => t.sceneTasse,
  PointScene.jardin => t.sceneJardin,
};

/// Action de TalkBack : « Loupe sur le citron ».
String actionLoupe(Textes t, PointScene p) => switch (p) {
  PointScene.citron => t.sceneLoupeCitron,
  PointScene.entre => t.sceneLoupeEntre,
  PointScene.tasse => t.sceneLoupeTasse,
  PointScene.jardin => t.sceneLoupeJardin,
};

/// L'image décrite à TalkBack : ce qui est net, ce qui est flou.
String etatScene(Textes t, PointScene point, int ouverture) {
  if (netScene(point, ouverture, SujetScene.citron) &&
      netScene(point, ouverture, SujetScene.tasse)) {
    return t.sceneEtatCitronTasse;
  }
  return switch (point) {
    PointScene.citron => t.sceneEtatCitron,
    PointScene.entre => t.sceneEtatEntre,
    PointScene.tasse => t.sceneEtatTasse,
    PointScene.jardin => t.sceneEtatJardin,
  };
}

/// Ce que montre la photo, et quoi changer.
String texteRetour(Textes t, RetourDefi r) => typographier(switch (r) {
  RetourDefi.detacherPointAuLoin => t.sceneDetacherAuLoin,
  RetourDefi.detacherPointEntre => t.sceneDetacherEntre,
  RetourDefi.detacherEntreCitronNet => t.sceneDetacherEntreNet,
  RetourDefi.detacherPointSurTasse => t.sceneDetacherTasse,
  RetourDefi.detacherTasseEtCitronNets => t.sceneDetacherTasseNette,
  RetourDefi.detacherFondTropNet => t.sceneDetacherFondNet,
  RetourDefi.detacherReussi => t.sceneDetacherReussi,
  RetourDefi.deuxNetsPointAuLoin => t.sceneDeuxNetsAuLoin,
  RetourDefi.deuxNetsUnSeul => t.sceneDeuxNetsUnSeul,
  RetourDefi.deuxNetsEntreTropOuvert => t.sceneDeuxNetsEntre,
  RetourDefi.deuxNetsReussi => t.sceneDeuxNetsReussi,
  RetourDefi.deuxNetsEntreReussi => t.sceneDeuxNetsEntreReussi,
}, langue: t.langue);

/// Aide : ce que l'image ne montre pas.
String aideDiffraction(Textes t) =>
    typographier(t.sceneDiffraction, langue: t.langue);
