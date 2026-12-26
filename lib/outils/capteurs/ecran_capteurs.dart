import 'package:flutter/material.dart';

import '../../calcul/capteurs.dart';
import '../../calcul/exposition.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/objectifs.dart';
import '../../calcul/prereglage.dart';
import '../../calcul/profondeur_champ.dart'
    show focalePourMemeCadrage, indexCranLePlusProche;
import '../../commun/barre_outil.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../natif/canal_objectifs.dart';
import '../../theme/theme.dart';
import '../profondeur_champ/ecran_profondeur_champ.dart';
import 'textes_capteurs.dart';
import 'visuels_capteurs.dart';

/// Outil 3 : focale équivalente et angle de champ selon la taille du
/// capteur, cadrage sur une scène, flou équivalent et objectifs du
/// téléphone.
class EcranCapteurs extends StatefulWidget {
  const EcranCapteurs({
    super.key,
    this.prereglage,
    this.objectifs = lireObjectifs,
  });

  /// Réglages de départ venus d'une fiche ou du parcours : `capteur`,
  /// `focaleEqMm`, `ouverture`.
  final Prereglage? prereglage;

  /// Objectifs du téléphone (remplacés dans les tests).
  final Future<List<ObjectifTelephone>> Function() objectifs;

  @override
  State<EcranCapteurs> createState() => _EcranCapteursState();
}

class _EcranCapteursState extends State<EcranCapteurs> {
  static const CapteurId _capteurDeDepart = CapteurId.apscNikon;
  static const int _ouvertureDeDepart = 6; // f/2.8

  late Capteur _capteur;
  late double _focaleMm;
  late int _ouverture;

  /// Focale du boîtier quitté pour le téléphone : on la retrouve au retour
  /// si l'on n'a pas changé de module entre-temps.
  double? _focaleBoitier;
  late final Future<List<ObjectifTelephone>> _objectifs = widget.objectifs();

  @override
  void initState() {
    super.initState();
    _appliquerDepart();
  }

  void _appliquerDepart() {
    final p = widget.prereglage;
    _focaleBoitier = null;
    _capteur = capteurParId(p?.capteur ?? _capteurDeDepart);
    final focaleEq = p?.focaleEqMm;
    _focaleMm = focaleEq == null
        ? focaleDeDepartCapteurs(_capteur)
        : _cran(focaleEq / _capteur.coefficient, _capteur);
    _ouverture = (p?.ouverture ?? _ouvertureDeDepart)
        .clamp(0, Reglage.ouverture.indexMax)
        .toInt();
  }

  static double _cran(double focaleMm, Capteur c) {
    final crans = focalesCapteurs(c);
    return crans[indexCranLePlusProche(focaleMm, crans)];
  }

  /// Le même objectif d'un boîtier à l'autre : le cadre change, c'est la
  /// leçon de l'outil (décision 9 de la revue finale). Le téléphone a ses
  /// propres modules : vers lui, et depuis lui, la focale est convertie à
  /// cadrage égal.
  void _changerCapteur(CapteurId id) {
    if (id == _capteur.id) return;
    final vers = capteurParId(id);
    final versTelephone = id == CapteurId.smartphone;
    final depuisTelephone = _capteur.id == CapteurId.smartphone;
    setState(() {
      if (versTelephone) _focaleBoitier = _focaleMm;
      if (versTelephone || depuisTelephone) {
        _focaleMm =
            (depuisTelephone ? _focaleBoitier : null) ??
            _cran(
              focaleEquivalente(_focaleMm, _capteur) / vers.coefficient,
              vers,
            );
      }
      _capteur = vers;
    });
  }

  void _changerFocale(double f) => setState(() {
    _focaleMm = f;
    _focaleBoitier = null;
  });

  /// Focale à laquelle l'outil Profondeur de champ s'ouvrira : le cran de
  /// ses focales le plus proche (14 mm au moins pour un boîtier).
  double get _focaleProfondeur => focalePourMemeCadrage(
    focaleEquivalente(_focaleMm, _capteur),
    capteurParId(CapteurId.pleinFormat),
    _capteur,
  );

  void _ouvrirProfondeur() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranProfondeurChamp(
          prereglage: Prereglage(
            capteur: _capteur.id,
            focaleEqMm: focaleEquivalente(_focaleMm, _capteur),
            ouverture: _ouverture,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nom = nomOutil(context.textes, OutilId.capteurs);
    final s = context.styles;
    return Scaffold(
      backgroundColor: context.couleurs.fond,
      appBar: barreOutil(
        context,
        titre: nom,
        aideReinitialiser: context.textes.reglagesDeDepart,
        onReinitialiser: () => setState(_appliquerDepart),
      ),
      body: SafeArea(
        top: false,
        child: DispositionOutil(
          gauche: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: espace16),
              // Titre commun des pastilles, pour TalkBack : un titre visible
              // repousserait la photo hors de l'écran à 360 × 640.
              child: Semantics(
                label: context.textes.capteurTitre,
                container: true,
                child: Wrap(
                  spacing: espace8,
                  runSpacing: espace4,
                  children: [
                    for (final c in capteurs)
                      ChoiceChip(
                        label: LibellePastille(
                          libelleCapteur(context.textes, c.id),
                        ),
                        selected: c.id == _capteur.id,
                        onSelected: (_) => _changerCapteur(c.id),
                      ),
                  ],
                ),
              ),
            ),
            _Resultats(focaleMm: _focaleMm, capteur: _capteur),
            // La photo d'abord : visible sans défiler quand on choisit un
            // capteur ; le schéma de l'angle ensuite.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                espace16,
                espace12,
                espace16,
                0,
              ),
              child: CadragePhoto(capteur: _capteur, focaleMm: _focaleMm),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                espace16,
                espace8,
                espace16,
                espace8,
              ),
              child: Text(
                legendeCadrage(
                  context.textes,
                  depasse: CadragePhoto.depasse(_focaleMm, _capteur),
                  telephone: _capteur.id == CapteurId.smartphone,
                ),
                style: s.legende.copyWith(
                  color: context.couleurs.texteSecondaire,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                espace16,
                espace8,
                espace16,
                0,
              ),
              child: SchemaAngle(capteur: _capteur, focaleMm: _focaleMm),
            ),
          ],
          droite: [
            _ReglageFocale(
              capteur: _capteur,
              focaleMm: _focaleMm,
              onFocale: _changerFocale,
            ),
            _ReglageOuverture(
              index: _ouverture,
              onIndex: (i) => setState(
                () => _ouverture = i.clamp(0, Reglage.ouverture.indexMax),
              ),
            ),
            _FlouEquivalent(
              capteur: _capteur,
              ouverture: _ouverture,
              lien: libelleLienProfondeur(
                context.textes,
                focaleMm: _focaleMm,
                focaleOutil: _focaleProfondeur,
              ),
              onProfondeur: _ouvrirProfondeur,
            ),
            _VotreTelephone(objectifs: _objectifs),
          ],
        ),
      ),
    );
  }
}

/// Phrase d'équivalence et angles de champ.
class _Resultats extends StatelessWidget {
  const _Resultats({required this.focaleMm, required this.capteur});

  final double focaleMm;
  final Capteur capteur;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final angle = angleDeChamp(focaleMm, capteur);
    return Card(
      margin: const EdgeInsets.fromLTRB(espace16, espace12, espace16, 0),
      child: Padding(
        padding: const EdgeInsets.all(espace16),
        child: Column(
          children: [
            // Seule la phrase est annoncée à chaque cran (son propre
            // nœud) ; les angles se lisent en parcourant l'écran.
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(
                phraseEquivalence(context.textes, focaleMm, capteur),
                textAlign: TextAlign.center,
                style: s.sousTitre,
              ),
            ),
            const SizedBox(height: espace8),
            Text(
              context.textes.capteurAngle(
                angle: libelleAngle(context.textes, angle.diagonalDeg),
              ),
              textAlign: TextAlign.center,
              style: s.corps.copyWith(
                color: c.accentTexte,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              context.textes.capteurAngles(
                horizontal: libelleAngle(context.textes, angle.horizontalDeg),
                vertical: libelleAngle(context.textes, angle.verticalDeg),
              ),
              textAlign: TextAlign.center,
              style: s.legende.copyWith(color: c.texteSecondaire),
            ),
          ],
        ),
      ),
    );
  }
}

/// Curseur des focales réelles du capteur (modules pour le smartphone).
class _ReglageFocale extends StatelessWidget {
  const _ReglageFocale({
    required this.capteur,
    required this.focaleMm,
    required this.onFocale,
  });

  final Capteur capteur;
  final double focaleMm;
  final ValueChanged<double> onFocale;

  @override
  Widget build(BuildContext context) {
    final crans = focalesCapteurs(capteur);
    final index = indexCranLePlusProche(focaleMm, crans);
    final dernier = crans.length - 1;
    return CurseurGradue(
      nom: context.textes.focale,
      valeur: libelleFocaleMm(context.textes, focaleMm),
      detail: libelleEquivalente(context.textes, focaleMm, capteur),
      index: index,
      indexMax: dernier,
      crans: 1,
      aideMoins: context.textes.focalePlusCourte,
      aidePlus: context.textes.focalePlusLongue,
      onMoins: index > 0 ? () => onFocale(crans[index - 1]) : null,
      onPlus: index < dernier ? () => onFocale(crans[index + 1]) : null,
      onIndex: (i) => onFocale(crans[i]),
    );
  }
}

/// Curseur d'ouverture, orienté comme dans l'outil Exposition : vers la
/// droite = plus ouvert.
class _ReglageOuverture extends StatelessWidget {
  const _ReglageOuverture({required this.index, required this.onIndex});

  final int index;
  final ValueChanged<int> onIndex;

  @override
  Widget build(BuildContext context) {
    final dernier = Reglage.ouverture.indexMax;
    final position = dernier - index;
    return CurseurGradue(
      nom: context.textes.reglageOuverture,
      valeur: libelleOuverture(index),
      index: position,
      indexMax: dernier,
      aideMoins: context.textes.fermerDiaphragme,
      aidePlus: context.textes.ouvrirDiaphragme,
      onMoins: index < dernier ? () => onIndex(index + 1) : null,
      onPlus: index > 0 ? () => onIndex(index - 1) : null,
      onIndex: (p) => onIndex(dernier - p),
    );
  }
}

/// Flou d'arrière-plan équivalent en plein format, et lien vers l'outil
/// Profondeur de champ avec les mêmes réglages (D12).
class _FlouEquivalent extends StatelessWidget {
  const _FlouEquivalent({
    required this.capteur,
    required this.ouverture,
    required this.lien,
    required this.onProfondeur,
  });

  final Capteur capteur;
  final int ouverture;
  final String lien;
  final VoidCallback onProfondeur;

  @override
  Widget build(BuildContext context) {
    final phrase = phraseOuvertureEquivalente(
      context.textes,
      ouverture,
      capteur,
    );
    return Card(
      margin: const EdgeInsets.fromLTRB(espace16, espace8, espace16, espace4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          espace16,
          espace12,
          espace16,
          espace4,
        ),
        child: Column(
          children: [
            Text(
              phrase ?? context.textes.capteurFlouPleinFormat,
              textAlign: TextAlign.center,
              style: context.styles.corps,
            ),
            TextButton.icon(
              onPressed: onProfondeur,
              icon: const Icon(Icons.center_focus_strong_outlined),
              label: Text(lien),
            ),
          ],
        ),
      ),
    );
  }
}

/// Objectifs du téléphone : focale réelle, capteur, focale équivalente.
/// Masquée si le téléphone ne donne pas l'information.
class _VotreTelephone extends StatelessWidget {
  const _VotreTelephone({required this.objectifs});

  final Future<List<ObjectifTelephone>> objectifs;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    return FutureBuilder<List<ObjectifTelephone>>(
      future: objectifs,
      builder: (context, instantane) {
        final liste = instantane.data ?? const <ObjectifTelephone>[];
        if (liste.isEmpty) return const SizedBox.shrink();
        return Card(
          margin: const EdgeInsets.fromLTRB(
            espace16,
            espace8,
            espace16,
            espace4,
          ),
          child: Padding(
            padding: const EdgeInsets.all(espace16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    context.textes.capteurVotreTelephone,
                    style: s.sousTitre,
                  ),
                ),
                const SizedBox(height: espace4),
                Text(
                  context.textes.capteurChaqueObjectif,
                  style: s.legende.copyWith(color: c.texteSecondaire),
                ),
                for (final o in liste)
                  MergeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.only(top: espace12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  natureObjectif(context.textes, o),
                                  style: s.corps.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  detailObjectif(context.textes, o),
                                  style: s.legende.copyWith(
                                    color: c.texteSecondaire,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: espace8),
                          Flexible(
                            child: Text(
                              equivalentObjectif(context.textes, o),
                              textAlign: TextAlign.right,
                              style: s.corps.copyWith(
                                color: c.accentTexte,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
