import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../theme/styles.dart';

const _licencesPolices = {
  policeTitres: 'assets/fonts/licences/Fraunces-OFL.txt',
  policeTextes: 'assets/fonts/licences/AtkinsonHyperlegibleNext-OFL.txt',
  policeValeurs: 'assets/fonts/licences/AtkinsonHyperlegibleMono-OFL.txt',
  policeAnnotations: 'assets/fonts/licences/Caveat-OFL.txt',
};

/// Ajoute les licences (SIL OFL) des polices intégrées à la page « Licences ».
/// Les textes ne sont lus qu'à l'ouverture de cette page.
void declarerLicencesPolices() {
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: police, value: chemin)
        in _licencesPolices.entries) {
      yield LicenseEntryWithLineBreaks([
        police,
      ], await rootBundle.loadString(chemin));
    }
  });
}
