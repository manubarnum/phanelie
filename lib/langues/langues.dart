// Accès aux textes de l'appli : à importer plutôt que `genere/textes.dart`.

import 'package:flutter/widgets.dart';

import '../commun/format_nombres.dart';
import 'genere/textes.dart';

export 'genere/textes.dart' show Textes;

extension TextesDuContexte on BuildContext {
  /// Textes dans la langue de l'appli : `context.textes.accroche`.
  Textes get textes => Textes.of(this);
}

extension LangueDesTextes on Textes {
  /// Règles d'écriture de la langue de ces textes.
  Langue get langue => Langue.values.byName(localeName);
}
