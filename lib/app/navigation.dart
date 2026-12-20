import 'package:flutter/material.dart';

import '../calcul/identifiants.dart';
import '../calcul/parcours.dart' show EtatOutil;
import '../calcul/prereglage.dart';
import '../outils/balance_blancs/ecran_balance_blancs.dart';
import '../outils/capteurs/ecran_capteurs.dart';
import '../outils/composition/ecran_composition.dart';
import '../outils/developpement/ecran_developpement.dart';
import '../outils/exposition/ecran_exposition.dart';
import '../outils/heure_doree/ecran_heure_doree.dart';
import '../outils/prise_de_vue/ecran_prise_de_vue.dart';
import '../outils/profondeur_champ/ecran_profondeur_champ.dart';
import '../outils/raw/ecran_raw.dart';
import '../outils/retouche/ecran_retouche.dart';

/// Écran de l'outil [outil], dans l'état donné par [prereglage] ; `null` si
/// l'outil n'est pas encore disponible. [surEtat] reçoit l'état des outils
/// observés par le parcours (Exposition, Profondeur de champ).
Widget? ecranOutil(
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
  OutilId.balanceBlancs => EcranBalanceBlancs(prereglage: prereglage),
  OutilId.raw => EcranRaw(prereglage: prereglage),
  OutilId.heureDoree => EcranHeureDoree(),
  OutilId.priseDeVue => EcranPriseDeVue(
    ouverture: prereglage?.ouverture,
    vitesse: prereglage?.vitesse,
  ),
  OutilId.composition => const EcranComposition(),
  OutilId.developpement => const EcranDeveloppement(),
  OutilId.retouche => const EcranRetouche(),
};

/// Vrai si l'outil peut être ouvert.
bool outilDisponible(OutilId outil) => !_outilsAVenir.contains(outil);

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
