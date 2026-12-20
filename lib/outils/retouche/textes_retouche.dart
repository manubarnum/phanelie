// Textes de l'outil Retouches élémentaires (Dart pur, sans import Flutter).

import '../../commun/format_nombres.dart';

const _ins = espaceInsecable;

/// Les quatre pages de l'outil.
enum ModeRetouche { taches, degrade, pinceau, limites }

String nomMode(ModeRetouche m) => switch (m) {
  ModeRetouche.taches => 'Taches',
  ModeRetouche.degrade => 'Filtre dégradé',
  ModeRetouche.pinceau => 'Pinceau',
  ModeRetouche.limites => 'Limites',
};

String explicationMode(ModeRetouche m) => switch (m) {
  ModeRetouche.taches =>
    'Trois poussières du capteur font des points sombres dans le ciel. '
        'Touchez-en une$_ins: elle est remplacée par la zone voisine, avec '
        'un bord fondu.',
  ModeRetouche.degrade =>
    'Glissez du haut du ciel vers l’horizon$_ins: le ciel s’assombrit '
        'au début du geste, puis l’effet s’efface jusqu’à la fin. C’est le '
        'filtre gris dégradé, posé après coup.',
  ModeRetouche.pinceau =>
    'Peignez pour éclaircir une zone dans l’ombre ou assombrir un détail '
        'qui attire trop l’œil. Chaque trait vaut 2/3${_ins}d’IL$_ins; '
        'repassez pour accentuer.',
  ModeRetouche.limites => titreLimites,
};

/// Ce que montre la zone de retouche, pour TalkBack.
const String descriptionPhoto =
    'Paysage$_ins: un ciel bleu au-dessus d’une colline et d’une prairie.';

/// Consigne du geste dans la zone, pour TalkBack.
String consigneZone(ModeRetouche m) => switch (m) {
  ModeRetouche.taches => 'Touchez une poussière pour l’effacer.',
  ModeRetouche.degrade => 'Glissez du haut vers le bas du ciel.',
  ModeRetouche.pinceau => 'Peignez du doigt sur la photo.',
  ModeRetouche.limites => '',
};

/// « 2 poussières sur 3 restent », « Plus de poussière ».
String etatPoussieres(int restantes, int total) => switch (restantes) {
  0 => 'Plus de poussière$_ins: le ciel est propre.',
  1 => '1 poussière sur $total reste à effacer.',
  _ => '$restantes poussières sur $total restent à effacer.',
};

/// Libellé d'une taille de pinceau (2 %, 4 %, 8 % du petit côté).
String nomTaillePinceau(int index) => const ['Petit', 'Moyen', 'Grand'][index];

/// Facteur de transition du dégradé, en pourcentage du geste.
String libelleTransition(double facteur) => '${(facteur * 100).round()}$_ins%';

// ── Page « Limites » ─────────────────────────────────────────────────────────
// BROUILLON : textes à relire par Emmanuel avant publication.

const String titreLimites = 'Retouche ou trucage$_ins?';

const List<String> paragraphesLimites = [
  'Effacer une poussière du capteur, assombrir un ciel trop clair, '
      'déboucher une ombre$_ins: ces retouches corrigent un défaut de la '
      'photo, sans changer ce qui se trouvait devant l’objectif.',
  'Ajouter une lune dans le ciel, effacer un passant ou assembler deux '
      'photos, c’est modifier la scène$_ins: l’image ne montre plus ce qui '
      's’est passé.',
  'En concours, la plupart des règlements acceptent les corrections de '
      'défauts et refusent les ajouts et les assemblages. Certaines '
      'catégories, comme le reportage ou la nature, sont plus strictes '
      'encore$_ins: lisez toujours le règlement avant d’envoyer une photo.',
];
