// Textes du parcours « Premiers pas » (Dart pur, sans import Flutter).

import '../../calcul/identifiants.dart';
import '../../calcul/parcours.dart';
import '../../langues/langues.dart';

String nomNiveau(Textes t, NiveauParcours n) => switch (n) {
  NiveauParcours.comprendreLaLumiere => t.parcNiveau1,
  NiveauParcours.prendreLaMain => t.parcNiveau2,
  NiveauParcours.allerPlusLoin => t.parcNiveau3,
};

/// « Niveau 2 · Prendre la main ».
String titreNiveau(Textes t, NiveauParcours n) =>
    t.parcNiveau(numero: '${n.index + 1}', nom: nomNiveau(t, n));

/// Bouton du choix de profil.
String choixProfil(Textes t, ProfilAppareil p) => switch (p) {
  ProfilAppareil.reflexOuHybride => t.parcChoixReflex,
  ProfilAppareil.telephone => t.parcChoixTelephone,
};

String nomProfil(Textes t, ProfilAppareil p) => switch (p) {
  ProfilAppareil.reflexOuHybride => t.parcReflex,
  ProfilAppareil.telephone => t.parcTelephone,
};

/// « Étape 3 sur 12 ».
String repereEtape(Textes t, EtapeParcoursId id) => t.etapeNumero(
  numero: '${id.index + 1}',
  total: '${EtapeParcoursId.values.length}',
);

/// « ≈ 15 min ».
String libelleDuree(Textes t, int minutes) => t.parcDuree(minutes: '$minutes');

/// « 3 étapes faites sur 12 ».
String avancement(Textes t, int faites, int total) =>
    t.parcAvancement(faites: faites, total: '$total');

/// « Ouvrir l'outil Exposition », « Ouvrir la fiche Portrait ».
String ouvrirCible(Textes t, String nom, {required bool fiche}) =>
    fiche ? t.parcOuvrirFiche(titre: nom) : t.parcOuvrirOutil(outil: nom);

/// Fiches proposées à la fin du parcours (non vues pendant les étapes).
const List<FicheSujetId> fichesAExplorer = [
  FicheSujetId.paysage,
  FicheSujetId.animaux,
  FicheSujetId.macro,
  FicheSujetId.nuitEtoiles,
  FicheSujetId.architecture,
  FicheSujetId.photoDeRue,
  FicheSujetId.natureMorte,
];

/// « Question 2 sur 3 ».
String repereQuestion(Textes t, int i, int n) =>
    t.parcQuestion(numero: '${i + 1}', total: '$n');

/// Quand l'explication manque : rappel de la bonne réponse.
String bonneReponse(Textes t, String choix) => t.parcBonneReponse(choix: choix);
