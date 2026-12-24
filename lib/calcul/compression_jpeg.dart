/// Outil 13 — La compression JPEG : une prise trop sombre, enregistrée en RAW
/// et en JPEG, puis éclaircie. Dart pur, aucun import Flutter.
///
/// Les JPEG sont de vrais fichiers, compressés d'avance : rien n'est
/// compressé ici. Le RAW est simulé à partir de l'extrait d'origine.
library;

import 'image_lineaire.dart';
import 'raw.dart';

/// Compression des trois fichiers JPEG, de la meilleure qualité à la pire.
enum NiveauCompression { legere, moyenne, forte }

/// Exposition de la prise, en tiers d'IL : −4 IL.
const int tiersPriseSombre = -12;

/// Le RAW de la prise sombre, éclairci de [correctionTiers] tiers d'IL.
/// [scene] : extrait d'origine, linéaire. Résultat linéaire, sans bruit.
ImageLineaire vueRaw(ImageLineaire scene, int correctionTiers) =>
    exposer(simulerRaw(scene, tiersPriseSombre), correctionTiers);

/// Un JPEG de la prise sombre, éclairci de [correctionTiers] tiers d'IL.
/// [jpegDecode] : fichier décodé, linéaire et déjà sombre. Résultat linéaire.
ImageLineaire vueJpeg(ImageLineaire jpegDecode, int correctionTiers) =>
    exposer(jpegDecode, correctionTiers);
