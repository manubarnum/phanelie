// Photo découpée en trois plans : fichiers, crédit et description.

import '../../calcul/mise_au_point.dart';
import '../../commun/photo_illustration.dart';
import '../../langues/langues.dart';

/// Dossier des photos découpées en trois calques par
/// `design/plans/decouper.py`, à part des photos d'illustration.
const String dossierPlans = 'assets/images/plans';

/// Les textes d'un plan de la photo : des phrases entières, car chaque langue
/// accorde et décline à sa façon.
class TextesPlan {
  const TextesPlan({required this.nom, required this.point});

  /// « la branche ».
  final String Function(Textes t) nom;

  /// Ce qu'on dit une fois le point fait sur ce plan. `distance` est la
  /// sienne ; `autre`, celle du sujet ou, sur le sujet, du premier plan.
  final String Function(Textes t, String distance, String autre) point;
}

/// Une photo où faire le point, un calque par plan.
class PhotoPlans {
  PhotoPlans({
    required this.scene,
    required this.auteur,
    this.page,
    this.licence = LicencePhoto.cc0,
    required this.description,
    required this.textesPlans,
  });

  final SceneMiseAuPoint scene;

  /// Nom de l'auteur, tel qu'il est publié.
  final String auteur;

  /// Page d'origine de la photo ; `null` si elle n'est pas publiée ailleurs.
  final String? page;

  final LicencePhoto licence;

  /// Description lue par TalkBack.
  final String Function(Textes t) description;

  /// Textes des plans de [scene], dans le même ordre.
  final List<TextesPlan> textesPlans;

  /// Fichiers des calques, du plus proche au plus loin.
  List<String> get calques => [
    for (final plan in const ['avant', 'milieu', 'fond'])
      '$dossierPlans/${scene.id}-$plan.webp',
  ];

  /// Crédit affiché sous la photo.
  String credit(Textes t) => creditPhoto(t, auteur, licence);
}
