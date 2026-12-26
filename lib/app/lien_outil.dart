import 'package:flutter/material.dart';

import '../calcul/identifiants.dart';
import '../calcul/prereglage.dart';
import '../commun/a_savoir.dart';
import '../commun/blocs_outil.dart';
import '../commun/plateforme.dart';
import '../langues/langues.dart';
import '../theme/theme.dart';
import 'navigation.dart';

/// Lien vers l'outil [outil], ouvert dans l'état donné par [prereglage].
/// Invisible si cet outil n'existe pas dans la version web.
class LienOutil extends StatelessWidget {
  const LienOutil(
    this.outil, {
    super.key,
    required this.texte,
    this.prereglage,
    this.web = surLeWeb,
  });

  final OutilId outil;
  final String texte;
  final Prereglage? prereglage;
  final bool web;

  @override
  Widget build(BuildContext context) => outilReserveAndroid(outil, web: web)
      ? const SizedBox.shrink()
      : Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(zoneTactileMin, zoneTactileMin),
            ),
            onPressed: () =>
                ouvrirOutil(context, outil, prereglage: prereglage),
            icon: const Icon(Icons.arrow_forward),
            label: Text(texte),
          ),
        );
}

/// « Voir aussi » : son titre, puis les [liens] vers les autres outils.
List<Widget> blocsVoirAussi(
  BuildContext context,
  List<VoirAussi> liens, {
  bool web = surLeWeb,
}) => [
  TitreOutil(context.textes.voirAussiTitre),
  for (final lien in liens)
    Padding(
      // Le bouton a sa propre marge : l'icône s'aligne sur le texte.
      padding: const EdgeInsets.symmetric(horizontal: espace4),
      child: LienOutil(
        lien.outil,
        texte: texteVoirAussi(context.textes, lien),
        prereglage: lien.prereglage,
        web: web,
      ),
    ),
];
