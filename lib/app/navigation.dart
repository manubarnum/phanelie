import 'package:flutter/material.dart';

import '../calcul/balance_blancs.dart' show manchesDefi;
import '../calcul/identifiants.dart';
import '../calcul/parcours.dart' show EtatOutil;
import '../calcul/prereglage.dart';
import '../calcul/prise_de_vue.dart' show OrigineReglages;
import '../commun/plateforme.dart';
import '../langues/textes_calcul.dart';
import '../outils/balance_blancs/ecran_balance_blancs.dart';
import '../outils/capteurs/ecran_capteurs.dart';
import '../outils/collimateurs/ecran_collimateurs.dart';
import '../outils/composition/ecran_composition.dart';
import '../outils/compression_jpeg/ecran_compression_jpeg.dart';
import '../outils/developpement/ecran_developpement.dart';
import '../outils/exposition/ecran_exposition.dart';
import '../outils/heure_doree/ecran_heure_doree.dart';
import '../outils/mesure_lumiere/ecran_mesure_lumiere.dart';
import '../outils/prise_de_vue/prise_de_vue.dart';
import '../outils/profondeur_champ/ecran_profondeur_champ.dart';
import '../outils/raw/ecran_raw.dart';
import '../outils/retouche/ecran_retouche.dart';
import 'signalement.dart';

/// Écran de l'outil [outil], dans l'état donné par [prereglage] ; `null` si
/// l'outil n'est pas encore disponible. [surEtat] reçoit l'état des outils
/// observés par le parcours (Exposition, Profondeur de champ).
Widget? ecranOutil(
  OutilId outil, {
  Prereglage? prereglage,
  ValueChanged<EtatOutil>? surEtat,
}) {
  final ecran = _ecranOutil(outil, prereglage: prereglage, surEtat: surEtat);
  if (ecran == null) return null;
  // Nom de l'outil, pour « Signaler une erreur de traduction ».
  return EcranSignalable(nom: (t) => nomOutil(t, outil), child: ecran);
}

Widget? _ecranOutil(
  OutilId outil, {
  Prereglage? prereglage,
  ValueChanged<EtatOutil>? surEtat,
}) => switch (outil) {
  OutilId.exposition => EcranExposition(
    prereglage: prereglage,
    surEtat: surEtat,
  ),
  OutilId.profondeurChamp => EcranProfondeurChamp(
    prereglage: prereglage,
    surEtat: surEtat,
  ),
  OutilId.capteurs => EcranCapteurs(prereglage: prereglage),
  OutilId.balanceBlancs => EcranBalanceBlancs(
    prereglage: prereglage,
    manches: prereglage?.manches ?? manchesDefi,
  ),
  OutilId.raw => EcranRaw(prereglage: prereglage),
  OutilId.heureDoree => EcranHeureDoree(),
  OutilId.priseDeVue => EcranPriseDeVue(
    // Seules les fiches ouvrent la Prise de vue avec des réglages.
    origine: prereglage?.ouverture == null && prereglage?.vitesse == null
        ? null
        : OrigineReglages.fiche,
    ouverture: prereglage?.ouverture,
    vitesse: prereglage?.vitesse,
  ),
  OutilId.composition => const EcranComposition(),
  OutilId.collimateurs => EcranCollimateurs(prereglage: prereglage),
  OutilId.mesureLumiere => EcranMesureLumiere(prereglage: prereglage),
  OutilId.compressionJpeg => const EcranCompressionJpeg(),
  OutilId.developpement => EcranDeveloppement(
    etape: prereglage?.etapeDeveloppement,
  ),
  OutilId.retouche => const EcranRetouche(),
};

/// Vrai si l'outil peut être ouvert.
bool outilDisponible(OutilId outil, {bool web = surLeWeb}) =>
    !_outilsAVenir.contains(outil) && !outilReserveAndroid(outil, web: web);

/// Vrai, dans un navigateur, pour un outil qui n'existe que dans l'appli
/// Android. Seul endroit qui en décide : la carte de l'accueil est inactive,
/// les essais des fiches et les boutons qui mènent à l'outil sont masqués.
/// Tout nouveau lien vers la Prise de vue suit la même règle.
bool outilReserveAndroid(OutilId outil, {bool web = surLeWeb}) =>
    web && outil == OutilId.priseDeVue;

const Set<OutilId> _outilsAVenir = {};

/// Ouvre l'outil [outil] par-dessus l'écran courant ; sans effet si l'outil
/// n'est pas encore disponible.
Future<void> ouvrirOutil(
  BuildContext context,
  OutilId outil, {
  Prereglage? prereglage,
}) async {
  if (!outilDisponible(outil)) return;
  final ecran = ecranOutil(outil, prereglage: prereglage);
  if (ecran == null) return;
  await Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => ecran));
}
