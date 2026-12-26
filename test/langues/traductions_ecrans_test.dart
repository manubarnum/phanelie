import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/langues/langues_proposees.dart';

import 'controle_ecrans.dart';

/// Chaque traduction, sur tous les écrans : aucun texte coupé.
void main() {
  for (final l in languesTraduites) {
    if (l != Langue.fr) group(l.name, () => controlerEcrans(l));
  }
}
