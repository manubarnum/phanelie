// Textes de l'outil Développer un RAW (Dart pur, sans import Flutter).

import '../../calcul/developpement.dart';
import '../../commun/format_nombres.dart';
import '../../langues/langues.dart';

const _ins = espaceInsecable;

/// Titre d'une page de la chaîne.
String titreEtape(Textes t, EtapeDeveloppement e) => switch (e) {
  EtapeDeveloppement.recadrage => t.devRecadrageTitre,
  EtapeDeveloppement.correctionsObjectif => t.devObjectifTitre,
  EtapeDeveloppement.balanceBlancs => t.reglageBalanceBlancs,
  EtapeDeveloppement.exposition => t.reglageExposition,
  EtapeDeveloppement.hautesLumieresOmbres => t.devLumieresTitre,
  EtapeDeveloppement.tonalites => t.devTonalitesTitre,
  EtapeDeveloppement.couleurs => t.devCouleursTitre,
  EtapeDeveloppement.netteteEtBruit => t.devNetteteTitre,
};

/// Explication courte d'une page.
String explicationEtape(Textes t, EtapeDeveloppement e) => switch (e) {
  EtapeDeveloppement.recadrage => t.devRecadrageTexte,
  EtapeDeveloppement.correctionsObjectif => t.devObjectifTexte,
  EtapeDeveloppement.balanceBlancs => t.devBalanceTexte,
  EtapeDeveloppement.exposition => t.devExpositionTexte,
  EtapeDeveloppement.hautesLumieresOmbres => t.devLumieresTexte,
  EtapeDeveloppement.tonalites => t.devTonalitesTexte,
  EtapeDeveloppement.couleurs => t.devCouleursTexte,
  EtapeDeveloppement.netteteEtBruit => t.devNetteteTexte,
};

/// « Étape 3 sur 8 », ou le titre du développement libre.
String reperePage(Textes t, int page) => page < EtapeDeveloppement.values.length
    ? t.etapeNumero(
        numero: '${page + 1}',
        total: '${EtapeDeveloppement.values.length}',
      )
    : t.devTitreLibre;

/// Valeur signée : « +0,5 », « −0,3 », « 0 ».
String valeurSignee(Textes t, double v, {int decimales = 2}) {
  final texte = formaterDecimal(v, decimales: decimales, langue: t.langue);
  return v > 0 && texte != '0' ? '+$texte' : texte;
}

/// « 5 500 K ».
String libelleKelvins(Textes t, double k) =>
    '${formaterEntier(k.round(), langue: t.langue)}${_ins}K';

/// « 2,5° ».
String libelleAngle(Textes t, double deg) =>
    '${valeurSignee(t, deg, decimales: 1)}°';

/// « 80 % ».
String libellePourcent(Textes t, double v) =>
    t.pourcentage(valeur: formaterEntier((v * 100).round(), langue: t.langue));

/// Nom d'une bande de teinte.
String nomBande(Textes t, BandeTeinte b) => switch (b) {
  BandeTeinte.rouge => t.devBandeRouges,
  BandeTeinte.jaune => t.devBandeJaunes,
  BandeTeinte.vert => t.devBandeVerts,
  BandeTeinte.cyan => t.devBandeCyans,
  BandeTeinte.bleu => t.devBandeBleus,
  BandeTeinte.magenta => t.devBandeMagentas,
};
