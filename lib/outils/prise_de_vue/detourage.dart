import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';
import 'package:image/image.dart' as img;

import '../../calcul/prise_de_vue.dart';
import '../../calcul/traitement_image.dart';
import 'simulation_image.dart';

/// Masque du sujet d'une photo et ce qu'il en ressort.
class Detourage {
  /// Crée un résultat de détourage.
  const Detourage(this.etat, [this.masque]);

  /// Issue du détourage.
  final EtatDetourage etat;

  /// Masque du sujet, si [etat] vaut [EtatDetourage.sujet].
  final MasqueSujet? masque;

  /// Plus grand côté de l'image détourée : le masque sert pour toutes les
  /// définitions (il est agrandi) et reste léger à transférer.
  static const int cote = 640;

  /// Part minimale de l'image occupée par le sujet pour qu'il compte.
  static const double partMinimale = 0.01;

  /// Détoure le sujet de [image] (déjà redressée) avec ML Kit, sur le
  /// téléphone : rien n'est envoyé.
  static Future<Detourage> detourer(ImageRgb image) async {
    // Fichier temporaire dans le cache de l'appli (E14).
    final fichier = File('${Directory.systemTemp.path}/phanelie_detourage.jpg');
    final segmenteur = SubjectSegmenter(
      options: SubjectSegmenterOptions(
        enableForegroundBitmap: false,
        enableForegroundConfidenceMask: true,
        enableMultipleSubjects: SubjectResultOptions(
          enableConfidenceMask: false,
          enableSubjectBitmap: false,
        ),
      ),
    );
    try {
      // Image réduite, sans EXIF : le masque a exactement sa taille.
      final petite = await Isolate.run(() => reduire(image, cote));
      await fichier.writeAsBytes(
        await Isolate.run(() => img.encodeJpg(versImage(petite), quality: 90)),
      );
      final resultat = await segmenteur.processImage(
        InputImage.fromFilePath(fichier.path),
      );
      final confiance = resultat.foregroundConfidenceMask;
      if (confiance == null ||
          confiance.length != petite.largeur * petite.hauteur) {
        return const Detourage(EtatDetourage.echec);
      }
      final masque = MasqueSujet(
        petite.largeur,
        petite.hauteur,
        confiance is Float32List ? confiance : Float32List.fromList(confiance),
      );
      return masque.partSujet < partMinimale
          ? const Detourage(EtatDetourage.aucunSujet)
          : Detourage(EtatDetourage.sujet, masque);
    } catch (e) {
      // Le module à télécharger n'est cité que si ML Kit le dit : une autre
      // erreur (classe retirée par R8, photo illisible…) est un échec.
      debugPrint('Détourage : $e');
      return Detourage(etatApresErreurDetourage(e));
    } finally {
      segmenteur.close().ignore();
      fichier.delete().ignore();
    }
  }
}
