// Textes du parcours « Premiers pas » (Dart pur, sans import Flutter).

import '../../calcul/identifiants.dart';
import '../../calcul/parcours.dart';
import '../../commun/format_nombres.dart';

const _ins = espaceInsecable;

const String titreParcours = 'Premiers pas';

/// Message quand les étapes du parcours n'ont pas pu être lues.
const String parcoursIllisible = 'Le parcours n’a pas pu être lu.';

const String introParcours =
    'Douze étapes pour apprendre à se servir de son appareil, de la lumière '
    'au mode manuel et au développement. Chaque étape prend 10 à '
    '15${_ins}minutes$_ins: découvrir un outil, comprendre, vérifier par un '
    'petit quiz, puis '
    'pratiquer sur le terrain. L’ordre est conseillé, jamais imposé.';

String nomNiveau(NiveauParcours n) => switch (n) {
  NiveauParcours.comprendreLaLumiere => 'Comprendre la lumière',
  NiveauParcours.prendreLaMain => 'Prendre la main',
  NiveauParcours.allerPlusLoin => 'Aller plus loin',
};

/// « Niveau 2 · Prendre la main ».
String titreNiveau(NiveauParcours n) =>
    'Niveau ${n.index + 1}$_ins· ${nomNiveau(n)}';

/// Bouton du choix de profil.
String choixProfil(ProfilAppareil p) => switch (p) {
  ProfilAppareil.reflexOuHybride => 'J’ai un reflex ou un hybride',
  ProfilAppareil.telephone => 'J’ai seulement un téléphone',
};

String nomProfil(ProfilAppareil p) => switch (p) {
  ProfilAppareil.reflexOuHybride => 'Reflex ou hybride',
  ProfilAppareil.telephone => 'Téléphone',
};

const String questionProfil = 'Avec quel appareil allez-vous pratiquer$_ins?';
const String detailProfil =
    'Les outils sont les mêmes$_ins; seules les missions et quelques '
    'consignes changent. Ce choix se modifie à tout moment.';

/// « Étape 3 sur 12 ».
String repereEtape(EtapeParcoursId id) =>
    'Étape ${id.index + 1} sur ${EtapeParcoursId.values.length}';

/// « ≈ 15 min ».
String libelleDuree(int minutes) => '≈$_ins$minutes${_ins}min';

/// « 3 étapes faites sur 12 ».
String avancement(int faites, int total) => switch (faites) {
  0 => 'Aucune étape faite sur $total',
  1 => '1 étape faite sur $total',
  _ => '$faites étapes faites sur $total',
};

const String titreDecouvrir = 'Découvrir';
const String titreComprendre = 'Comprendre';
const String titreVerifier = 'Vérifier';
const String titrePratiquer = 'Pratiquer';

/// « Ouvrir l'outil Exposition », « Ouvrir la fiche Portrait ».
String ouvrirCible(String nom, {required bool fiche}) =>
    fiche ? 'Ouvrir la fiche $nom' : 'Ouvrir l’outil $nom';

const String detectionAuto = 'L’outil cochera cette consigne tout seul.';
const String libelleReussi = 'Réussi';
const String libelleAFaire = 'À faire';
const String jaiFait = 'J’ai fait';
const String missionFaite = 'Mission faite';
const String missionFacultative =
    'La mission est facultative, mais c’est sur le terrain qu’on apprend le '
    'plus.';
const String quizReussiTexte = 'Quiz réussi.';
const String etapeFaite = 'Étape faite';
const String sousTitreTelephone = 'Avec un téléphone';

/// Annotation manuscrite d'une étape faite.
const String annotationFaite = 'fait$_ins!';

const String recommencerTitre = 'Recommencer le parcours$_ins?';
const String recommencerTexte =
    'Toutes les étapes repartent de zéro. Votre choix d’appareil est gardé.';

const String titreBilan = 'Parcours terminé';
const String texteBilan =
    'Vous avez fait les douze étapes. La suite se passe sur le terrain, et '
    'dans les fiches Par sujet que vous n’avez pas encore ouvertes.';

/// Fiches proposées à la fin du parcours (non vues pendant les étapes).
const List<FicheSujetId> fichesAExplorer = [
  FicheSujetId.paysage,
  FicheSujetId.animaux,
  FicheSujetId.macro,
  FicheSujetId.nuitEtoiles,
  FicheSujetId.architecture,
  FicheSujetId.photoDeRue,
];

/// « Question 2 sur 3 ».
String repereQuestion(int i, int n) => 'Question ${i + 1} sur $n';

const String reponseJuste = 'Juste';
const String reponseFausse = 'Pas tout à fait$_ins: essayez encore';

/// Quand l'explication manque : rappel de la bonne réponse.
String bonneReponse(String choix) => 'Bonne réponse$_ins: $choix';
