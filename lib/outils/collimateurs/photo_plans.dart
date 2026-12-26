// Photo découpée en trois plans : fichiers, crédit et description.

import '../../calcul/mise_au_point.dart';
import '../../commun/photo_illustration.dart';
import '../../commun/typographie.dart';
import '../../langues/langues.dart';

/// Dossier des photos découpées en trois calques par
/// `design/plans/decouper.py`, à part des photos d'illustration.
const String dossierPlans = 'assets/images/plans';

/// Une photo où faire le point, un calque par plan.
class PhotoPlans {
  PhotoPlans({
    required this.scene,
    required this.auteur,
    this.page,
    this.licence = LicencePhoto.cc0,
    required String description,
  }) : description = typographier(description);

  final SceneMiseAuPoint scene;

  /// Nom de l'auteur, tel qu'il est publié.
  final String auteur;

  /// Page d'origine de la photo ; `null` si elle n'est pas publiée ailleurs.
  final String? page;

  final LicencePhoto licence;

  /// Description lue par TalkBack.
  final String description;

  /// Fichiers des calques, du plus proche au plus loin.
  List<String> get calques => [
    for (final plan in const ['avant', 'milieu', 'fond'])
      '$dossierPlans/${scene.id}-$plan.webp',
  ];

  /// Crédit affiché sous la photo.
  String credit(Textes t) => creditPhoto(t, auteur, licence);
}
