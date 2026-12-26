// Textes de l'outil Cadrage et composition (Dart pur, sans import Flutter).

import '../../calcul/composition.dart';
import '../../langues/langues.dart';

/// Un paragraphe titré d'une section.
typedef Paragraphe = ({String titre, String texte});

List<Paragraphe> textesPointInteret(Textes t) => [
  (titre: t.compoSujetTitre, texte: t.compoSujet),
  (titre: t.compoSimplifierTitre, texte: t.compoSimplifier),
];

List<Paragraphe> textesPlacer(Textes t) => [
  (titre: t.compoTiersTitre, texte: t.compoTiers),
  (titre: t.compoCentrerTitre, texte: t.compoCentrer),
  (titre: t.compoEspaceTitre, texte: t.compoEspace),
];

List<Paragraphe> textesMettreEnValeur(Textes t) => [
  (titre: t.compoNetteteTitre, texte: t.compoNettete),
  (titre: t.compoLumiereTitre, texte: t.compoLumiere),
  (titre: t.compoCouleurTitre, texte: t.compoCouleur),
  (titre: t.compoLignesTitre, texte: t.compoLignes),
  (titre: t.compoPointDeVueTitre, texte: t.compoPointDeVue),
];

List<String> textesPieges(Textes t) => [
  t.compoPiegeSujetPetit,
  t.compoPiegeFondCharge,
  t.compoPiegePoteau,
  t.compoPiegeMains,
  t.compoPiegeHorizon,
];

/// Annonce de l'état du recadreur (TalkBack, texte sous l'image).
String etatRecadreur(Textes t, int? pointFort) => pointFort == null
    ? t.compoAucunPointFort
    : t.compoPointFort(place: nomPointFort(t, pointFort));

/// Nom d'un point fort (index de [pointsForts]).
String nomPointFort(Textes t, int index) => [
  t.compoHautGauche,
  t.compoHautDroite,
  t.compoBasGauche,
  t.compoBasDroite,
][index];

/// Libellé d'un format de cadre : « 3:2 ».
String libelleFormat(FormatCadre f) => switch (f) {
  FormatCadre.troisDeux => '3:2',
  FormatCadre.quatreTiers => '4:3',
  FormatCadre.carre => '1:1',
  FormatCadre.seizeNeuf => '16:9',
};

/// Nom d'un attrait du regard.
String nomAttrait(Textes t, AttraitRegard a) => switch (a) {
  AttraitRegard.nettete => t.compoNetteteTitre,
  AttraitRegard.lumiere => t.compoLumiereTitre,
  AttraitRegard.couleur => t.compoCouleurTitre,
  AttraitRegard.lignes => t.compoLignesTitre,
  AttraitRegard.cadre => t.compoCadreNaturel,
};

/// Retour du jeu après une touche.
String retourJeu(Textes t, {required bool reussie}) =>
    reussie ? t.compoBienVu : t.compoPasToutAFait;
