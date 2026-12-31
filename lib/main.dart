import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'app/appli.dart';
import 'app/licences.dart';
import 'commun/plateforme.dart';

void main() {
  declarerLicenceAppli();
  declarerLicencesPolices();
  declarerLicencesPhotos();
  declarerCreditsScenes();
  declarerLicenceVilles();
  runApp(const AppliPhanelie());
  // Dans un navigateur, Flutter attend que l'utilisateur active lui-même les
  // lecteurs d'écran, par un bouton caché.
  if (surLeWeb) SemanticsBinding.instance.ensureSemantics();
}
