import 'package:flutter/foundation.dart';

import '../../calcul/image_lineaire.dart';
import '../../calcul/raw.dart';
import '../../commun/calcul_lourd.dart';
import 'extraits_raw.dart';

/// Ce qu'affiche une page : l'étape et ses seuls paramètres utiles (les
/// autres restent à leur valeur neutre), pour que le cache serve dès que la
/// même vue revient.
typedef DemandeVue = ({
  EtapeRaw etape,
  ExtraitRaw extrait,
  int tiers,
  bool filtres,
  Dematricage? methode,
  bool avant,
  bool balance,
  double reglageK,
  double dosage,
  CasRawJpeg cas,
  FormatFichier format,
  int correction,
});

DemandeVue demandeVue({
  required EtapeRaw etape,
  required ExtraitRaw extrait,
  int tiers = 0,
  bool filtres = false,
  Dematricage? methode,
  bool avant = false,
  bool balance = false,
  double reglageK = lumiereExtraitsK,
  double dosage = 1,
  CasRawJpeg cas = CasRawJpeg.hautesLumieres,
  FormatFichier format = FormatFichier.raw,
  int correction = 0,
}) {
  final e = etape;
  return (
    etape: e,
    extrait: extrait,
    tiers: e == EtapeRaw.photosites ? tiers : 0,
    filtres: e == EtapeRaw.matriceBayer && filtres,
    // Scène d'origine (appui long) : la même pour les trois méthodes.
    methode: e == EtapeRaw.dematricage && !avant ? methode : null,
    avant: e == EtapeRaw.dematricage && avant,
    balance: e == EtapeRaw.balanceEtCouleurs && balance,
    reglageK: e == EtapeRaw.balanceEtCouleurs && balance
        ? reglageK
        : lumiereExtraitsK,
    dosage: e == EtapeRaw.courbeGamma ? dosage : 1,
    cas: e == EtapeRaw.rawContreJpeg ? cas : CasRawJpeg.hautesLumieres,
    format: e == EtapeRaw.rawContreJpeg ? format : FormatFichier.raw,
    correction: e == EtapeRaw.rawContreJpeg ? correction : 0,
  );
}

/// Calcule les pixels RVBA (côté [coteExtrait]) d'une vue de [scene],
/// l'extrait de la demande.
Uint8List calculerVue(DemandeVue d, ImageLineaire scene) {
  ImageLineaire brut() => dematricer(capterBrut(scene), Dematricage.bilineaire);
  final vue = switch (d.etape) {
    EtapeRaw.photosites => photositesGris(scene, d.tiers),
    EtapeRaw.matriceBayer =>
      d.filtres
          ? mosaiqueColorisee(mosaique(scene))
          : mosaiqueEnGris(mosaique(scene)),
    EtapeRaw.dematricage when d.avant => scene,
    EtapeRaw.dematricage => switch (d.methode) {
      null => mosaiqueColorisee(mosaique(scene)),
      final m => dematricer(mosaique(scene), m),
    },
    EtapeRaw.balanceEtCouleurs =>
      d.balance
          ? appliquerMultiplicateurs(brut(), multiplicateursBalance(d.reglageK))
          : brut(),
    EtapeRaw.courbeGamma => appliquerMultiplicateurs(
      brut(),
      multiplicateursBalance(lumiereExtraitsK),
    ),
    EtapeRaw.rawContreJpeg => developperPrise(
      scene,
      d.cas,
      d.format,
      d.correction,
    ),
  };
  return versRgba8(appliquerGamma(vue, dosage: d.dosage));
}

/// [calculerVue] dans un isolate.
Future<Uint8List> calculerEnIsolate(DemandeVue d, ImageLineaire scene) =>
    calculerSansFiger(_calculerVue, (d, scene));

Uint8List _calculerVue((DemandeVue, ImageLineaire) entree) =>
    calculerVue(entree.$1, entree.$2);

/// Pixels RVBA du dégradé des ombres selon [codage] (une ligne).
Uint8List pixelsDegrade(NiveauxOmbres codage) =>
    versRgba8(appliquerGamma(codage.degrade()));
