import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calcul/exposition.dart';
import '../calcul/fiches.dart';
import '../commun/annotation_carnet.dart';
import '../commun/barre_outil.dart';
import '../commun/bouton_essayer_photo.dart';
import '../commun/carte_fiche_sujet.dart';
import '../commun/carte_outil.dart';
import '../commun/curseur_gradue.dart';
import '../commun/disposition_outil.dart';
import '../commun/jauge_il.dart';
import '../commun/message_limite.dart';
import '../theme/theme.dart';

/// Page temporaire, en mode debug seulement : tous les composants partagés,
/// en thème jour ou nuit et à plusieurs tailles de texte. À retirer quand
/// les vrais écrans existeront.
class DemoComposants extends StatefulWidget {
  const DemoComposants({super.key});

  @override
  State<DemoComposants> createState() => _DemoComposantsState();
}

enum _ChoixTheme { telephone, jour, nuit }

class _DemoComposantsState extends State<DemoComposants> {
  static const _ouvertureDepart = 15; // f/8
  static const _vitesseDepart = 15; // 1/125 s
  static const _isoDepart = 0; // ISO 100

  _ChoixTheme _theme = _ChoixTheme.telephone;
  double? _echelle; // null : taille du téléphone
  int _ouverture = _ouvertureDepart;
  int _vitesse = _vitesseDepart;
  int _iso = _isoDepart;
  bool _ouvertureVerrouillee = false;
  bool _isoVerrouille = true;
  late final Future<List<FicheSujet>> _fiches = rootBundle
      .loadString('assets/donnees/fiches_sujets.json')
      .then(fichesDepuisJson);

  /// Écart simplifié pour la démonstration (pas le calcul de l'outil) :
  /// plus de lumière = ouverture plus grande, pose plus longue, ISO plus haut.
  int get _ecart =>
      (_ouvertureDepart - _ouverture) +
      (_vitesse - _vitesseDepart) +
      (_iso - _isoDepart);

  bool get _enButee =>
      _ouverture == 0 ||
      _ouverture == ouvertures.length - 1 ||
      _vitesse == 0 ||
      _vitesse == vitesses.length - 1 ||
      _iso == isos.length - 1;

  void _reinitialiser() => setState(() {
    _ouverture = _ouvertureDepart;
    _vitesse = _vitesseDepart;
    _iso = _isoDepart;
    _ouvertureVerrouillee = false;
    _isoVerrouille = true;
  });

  void _message(BuildContext context, String texte) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(texte)));

  @override
  Widget build(BuildContext context) {
    assert(kDebugMode, 'Page de démonstration réservée au mode debug');
    final theme = switch (_theme) {
      _ChoixTheme.telephone => Theme.of(context),
      _ChoixTheme.jour => themeJour,
      _ChoixTheme.nuit => themeNuit,
    };
    final media = MediaQuery.of(context);
    return Theme(
      data: theme,
      child: MediaQuery(
        data: _echelle == null
            ? media
            : media.copyWith(textScaler: TextScaler.linear(_echelle!)),
        child: Builder(builder: _page),
      ),
    );
  }

  Widget _page(BuildContext context) {
    final s = context.styles;
    Widget titre(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace24, espace16, espace8),
      child: Semantics(header: true, child: Text(t, style: s.sousTitre)),
    );
    Widget marge(Widget w) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: espace16),
      child: w,
    );

    return Scaffold(
      backgroundColor: context.couleurs.fond,
      appBar: barreOutil(
        context,
        titre: 'Composants',
        aideReinitialiser: 'Revenir aux réglages de départ',
        onReinitialiser: _reinitialiser,
      ),
      body: DispositionOutil(
        gauche: [
          titre('Affichage'),
          marge(
            _Choix<_ChoixTheme>(
              options: const {
                _ChoixTheme.telephone: 'Téléphone',
                _ChoixTheme.jour: 'Jour',
                _ChoixTheme.nuit: 'Nuit',
              },
              valeur: _theme,
              onChoix: (v) => setState(() => _theme = v),
            ),
          ),
          const SizedBox(height: espace8),
          marge(
            _Choix<double?>(
              options: {null: 'Texte du téléphone', 1.5: '×1,5', 2: '×2'},
              valeur: _echelle,
              onChoix: (v) => setState(() => _echelle = v),
            ),
          ),
          titre('Jauge d’IL'),
          marge(JaugeIL(ecartTiers: _ecart)),
          const SizedBox(height: espace8),
          marge(
            const AnnotationCarnet(
              'Écart simplifié, pour la démo',
              fleche: FlecheAnnotation.haut,
            ),
          ),
          if (_enButee) ...[
            const SizedBox(height: espace12),
            marge(const MessageLimite()),
          ],
          titre('Annotations'),
          marge(
            const Wrap(
              spacing: espace24,
              runSpacing: espace12,
              children: [
                AnnotationCarnet('Plus net', fleche: FlecheAnnotation.gauche),
                AnnotationCarnet('Plus clair', fleche: FlecheAnnotation.droite),
                AnnotationCarnet('Le ciel', fleche: FlecheAnnotation.bas),
                AnnotationCarnet('Sans flèche'),
              ],
            ),
          ),
        ],
        droite: [
          titre('Curseurs gradués'),
          CurseurGradue(
            nom: 'Ouverture',
            valeur: libelleOuverture(_ouverture),
            index: _ouverture,
            indexMax: ouvertures.length - 1,
            aideMoins: 'Ouvrir',
            aidePlus: 'Fermer',
            onIndex: (i) => setState(() => _ouverture = i),
            onMoins: _ouverture > 0 ? () => setState(() => _ouverture--) : null,
            onPlus: _ouverture < ouvertures.length - 1
                ? () => setState(() => _ouverture++)
                : null,
            verrouille: _ouvertureVerrouillee,
            etatVerrouille: 'verrouillée',
            onVerrou: () =>
                setState(() => _ouvertureVerrouillee = !_ouvertureVerrouillee),
          ),
          CurseurGradue(
            nom: 'Vitesse',
            valeur: libelleVitesse(_vitesse),
            index: _vitesse,
            indexMax: vitesses.length - 1,
            aideMoins: 'Plus rapide',
            aidePlus: 'Plus lente',
            onIndex: (i) => setState(() => _vitesse = i),
            onMoins: _vitesse > 0 ? () => setState(() => _vitesse--) : null,
            onPlus: _vitesse < vitesses.length - 1
                ? () => setState(() => _vitesse++)
                : null,
            detail: 'Sans cadenas',
          ),
          CurseurGradue(
            nom: 'Sensibilité',
            valeur: libelleIso(_iso),
            index: _iso,
            indexMax: isos.length - 1,
            aideMoins: 'Moins sensible',
            aidePlus: 'Plus sensible',
            onIndex: (i) => setState(() => _iso = i),
            onMoins: _iso > 0 ? () => setState(() => _iso--) : null,
            onPlus: _iso < isos.length - 1
                ? () => setState(() => _iso++)
                : null,
            verrouille: _isoVerrouille,
            onVerrou: () => setState(() => _isoVerrouille = !_isoVerrouille),
            etatVerrouille: 'verrouillée',
          ),
          BoutonEssayerPhoto(
            onEssayer: () => _message(context, 'Prise de vue : à venir'),
          ),
          titre('Cartes d’outil'),
          CarteOutil(
            icone: Icons.exposure,
            titre: 'Exposition',
            description:
                'Ouverture, vitesse et sensibilité : trouver le bon '
                'équilibre.',
            onOuvrir: () => _message(context, 'Exposition'),
          ),
          const CarteOutil(
            icone: Icons.wb_twilight,
            titre: 'Heure dorée et heure bleue',
            description: 'Les meilleurs moments de lumière, là où vous êtes.',
            bientot: true,
          ),
          titre('Fiches sujets'),
          FutureBuilder(
            future: _fiches,
            builder: (context, instantane) {
              final fiches = instantane.data;
              if (fiches == null) {
                return marge(Text(instantane.error?.toString() ?? '…'));
              }
              return Column(
                children: [
                  for (final f in fiches.take(3))
                    CarteFicheSujet(
                      fiche: f,
                      onEssayer: () => _message(context, f.titre),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Puces de choix qui passent à la ligne ; la puce choisie porte une coche.
class _Choix<T> extends StatelessWidget {
  const _Choix({
    required this.options,
    required this.valeur,
    required this.onChoix,
  });

  final Map<T, String> options;
  final T valeur;
  final ValueChanged<T> onChoix;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: espace8,
    runSpacing: espace8,
    children: [
      for (final MapEntry(key: v, value: libelle) in options.entries)
        ChoiceChip(
          label: Text(libelle),
          selected: v == valeur,
          onSelected: (_) => onChoix(v),
        ),
    ],
  );
}
