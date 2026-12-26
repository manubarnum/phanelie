import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/identifiants.dart';
import '../../calcul/soleil.dart';
import '../../commun/barre_outil.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/mots_entiers.dart';
import '../../commun/plateforme.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../natif/boussole.dart';
import '../../theme/theme.dart';
import 'choix_lieu.dart';
import 'direction_soleil.dart';
import 'frise_journee.dart';
import 'service_lieu.dart';
import 'textes_heure_doree.dart';

/// Outil 6 : pour un lieu et une date, créneaux d'heure bleue et d'heure
/// dorée, lever, coucher et direction du soleil. Heures affichées dans le
/// fuseau du téléphone.
class EcranHeureDoree extends StatefulWidget {
  EcranHeureDoree({
    super.key,
    ServiceLieu? service,
    this.horloge = DateTime.now,
    this.lectures = lecturesBoussole,
    this.web = surLeWeb,
  }) : service = service ?? ServiceLieu.instance;

  final ServiceLieu service;

  /// Heure du téléphone (remplacée dans les tests).
  final DateTime Function() horloge;

  /// Lectures de la boussole (remplacées dans les tests).
  final SourceBoussole lectures;

  /// Version web : textes sans « téléphone ».
  final bool web;

  @override
  State<EcranHeureDoree> createState() => _EcranHeureDoreeState();
}

class _EcranHeureDoreeState extends State<EcranHeureDoree> {
  late DateTime _maintenant = widget.horloge();
  late DateTime _jour = _aujourdhui();
  Timer? _horloge;

  /// Coucher (vrai) ou lever choisi sur la boussole ; `null` : choix
  /// automatique. Tenu ici et non par la carte, que la liste détruit quand
  /// on remonte lire les horaires (E3). Oublié quand la date change.
  bool? _coucherChoisi;

  ServiceLieu get _service => widget.service;

  DateTime _aujourdhui() {
    final n = widget.horloge();
    return DateTime(n.year, n.month, n.day);
  }

  bool get _estAujourdhui => _jour == _aujourdhui();

  @override
  void initState() {
    super.initState();
    _service.charger();
    _horloge = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) _battement();
    });
  }

  /// Chaque minute : repère de l'heure actuelle sur la frise. À minuit,
  /// « aujourd'hui » suit, si c'était le jour affiché (E8).
  void _battement() {
    final avant = _maintenant;
    final suivait = _jour == DateTime(avant.year, avant.month, avant.day);
    setState(() {
      _maintenant = widget.horloge();
      final jour = _aujourdhui();
      if (suivait && jour != _jour) {
        _jour = jour;
        _coucherChoisi = null;
      }
    });
  }

  @override
  void dispose() {
    _horloge?.cancel();
    super.dispose();
  }

  void _changerJour(int ecart) => setState(() {
    _jour = DateTime(_jour.year, _jour.month, _jour.day + ecart);
    _coucherChoisi = null;
  });

  void _revenirAujourdhui() => setState(() {
    _maintenant = widget.horloge();
    _jour = _aujourdhui();
    _coucherChoisi = null;
  });

  /// D15 : choix d'une date quelconque.
  Future<void> _choisirDate() async {
    final choisi = await showDatePicker(
      context: context,
      initialDate: _jour,
      firstDate: DateTime(_jour.year - 5),
      // Le jour affiché peut dépasser la dernière date (« Jour suivant »
      // depuis le 31/12) : le calendrier doit s'ouvrir dessus (E11).
      lastDate: DateTime(max(_aujourdhui().year, _jour.year) + 5, 12, 31),
      helpText: context.textes.dateChoisir,
      // Texte du téléphone très grand : au-delà de ×1,3, les jours à deux
      // chiffres (« 25 ») passent sur deux lignes et sortent de leur case
      // (360 dp, texte ×2).
      builder: (c, w) =>
          MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: w!),
    );
    if (choisi != null && mounted) {
      setState(() {
        _jour = DateTime(choisi.year, choisi.month, choisi.day);
        _coucherChoisi = null;
      });
    }
  }

  /// Décalage du téléphone hors heure d'été, pour la règle du fuseau : le
  /// plus petit de ceux du 1er janvier et du 1er juillet.
  Duration _decalageHorsEte() {
    final hiver = DateTime(_jour.year).timeZoneOffset;
    final ete = DateTime(_jour.year, 7).timeZoneOffset;
    return hiver < ete ? hiver : ete;
  }

  @override
  Widget build(BuildContext context) {
    final nom = nomOutil(context.textes, OutilId.heureDoree);
    final c = context.couleurs;
    return Scaffold(
      backgroundColor: c.fond,
      appBar: barreOutil(
        context,
        titre: nom,
        aideReinitialiser: context.textes.dateRevenirAujourdhui,
        onReinitialiser: _revenirAujourdhui,
      ),
      body: SafeArea(
        top: false,
        child: ValueListenableBuilder<Lieu>(
          valueListenable: _service.courant,
          builder: (context, lieu, _) {
            final midi = DateTime(_jour.year, _jour.month, _jour.day, 12);
            final cr = creneaux(
              _jour,
              lieu.latitude,
              lieu.longitude,
              decalageLieu: midi.timeZoneOffset,
            );
            return DispositionOutil(
              gauche: [
                _CarteLieuDate(
                  lieu: lieu,
                  web: widget.web,
                  service: _service,
                  libelleJour: libelleDate(context.textes, _jour, _maintenant),
                  estAujourdhui: _estAujourdhui,
                  onLieu: () => choisirLieu(context, _service, web: widget.web),
                  onDate: _choisirDate,
                  onVeille: () => _changerJour(-1),
                  onLendemain: () => _changerJour(1),
                  onAujourdhui: _revenirAujourdhui,
                ),
                const SizedBox(height: espace8),
                _CarteFrise(
                  jour: _jour,
                  lieu: lieu,
                  creneaux: cr,
                  maintenant: _estAujourdhui ? _maintenant : null,
                  avertissement: avertissementFuseau(
                    context.textes,
                    ecart: ecartHeure(lieu, midi),
                    probable: autreFuseauProbable(
                      lieu.longitude,
                      _decalageHorsEte(),
                    ),
                    web: widget.web,
                  ),
                ),
                // Sur une colonne, la carte « Matin » suit : même écart
                // qu'entre les autres cartes (E9).
                const SizedBox(height: espace8),
              ],
              droite: [
                _CarteMoment(
                  titre: context.textes.momentMatin,
                  lignes: [
                    _LigneCreneau(
                      bleue: true,
                      creneau: cr.heureBleueMatin,
                      hauteurMidiDeg: cr.hauteurMidiDeg,
                    ),
                    _LigneCreneau(
                      bleue: false,
                      creneau: cr.heureDoreeMatin,
                      hauteurMidiDeg: cr.hauteurMidiDeg,
                    ),
                    _LigneSoleil(
                      nom: context.textes.soleilLever,
                      instant: cr.lever,
                      azimutDeg: cr.azimutLeverDeg,
                      absent: soleilSansLeverNiCoucher(
                        context.textes,
                        cr,
                        lever: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: espace8),
                _CarteMoment(
                  titre: context.textes.momentSoir,
                  lignes: [
                    _LigneCreneau(
                      bleue: false,
                      creneau: cr.heureDoreeSoir,
                      hauteurMidiDeg: cr.hauteurMidiDeg,
                    ),
                    _LigneSoleil(
                      nom: context.textes.soleilCoucher,
                      instant: cr.coucher,
                      azimutDeg: cr.azimutCoucherDeg,
                      absent: soleilSansLeverNiCoucher(context.textes, cr),
                    ),
                    _LigneCreneau(
                      bleue: true,
                      creneau: cr.heureBleueSoir,
                      hauteurMidiDeg: cr.hauteurMidiDeg,
                    ),
                  ],
                ),
                const SizedBox(height: espace8),
                // En bas : les horaires d'abord, la boussole ensuite.
                BoussoleDirecte(
                  azimutLeverDeg: cr.azimutLeverDeg,
                  azimutCoucherDeg: cr.azimutCoucherDeg,
                  // Au départ : l'après-midi, le coucher ; un autre jour,
                  // le lever.
                  coucher:
                      _coucherChoisi ??
                      (_estAujourdhui && _maintenant.isAfter(cr.midiSolaire)),
                  onChoix: (coucher) =>
                      setState(() => _coucherChoisi = coucher),
                  latitude: lieu.latitude,
                  longitude: lieu.longitude,
                  lectures: widget.lectures,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Lieu (avec enregistrement) et date (veille, lendemain, calendrier).
class _CarteLieuDate extends StatelessWidget {
  const _CarteLieuDate({
    required this.lieu,
    required this.service,
    required this.libelleJour,
    required this.estAujourdhui,
    required this.onLieu,
    required this.onDate,
    required this.onVeille,
    required this.onLendemain,
    required this.onAujourdhui,
    required this.web,
  });

  final Lieu lieu;
  final bool web;
  final ServiceLieu service;
  final String libelleJour;
  final bool estAujourdhui;
  final VoidCallback onLieu;
  final VoidCallback onDate;
  final VoidCallback onVeille;
  final VoidCallback onLendemain;
  final VoidCallback onAujourdhui;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final detail = detailLieu(context.textes, lieu);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: espace16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onLieu,
                  child: Semantics(
                    button: true,
                    hint: context.textes.lieuChanger,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        espace16,
                        espace12,
                        espace8,
                        espace12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            lieu.estPosition
                                ? Icons.my_location
                                : Icons.place_outlined,
                            color: c.accentTexte,
                          ),
                          const SizedBox(width: espace12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Un nom composé passe à la ligne à ses traits d'union.
                                Text(
                                  libelleLieu(context.textes, lieu, web: web),
                                  style: s.sousTitre,
                                ),
                                if (detail.isNotEmpty)
                                  Text(
                                    detail,
                                    style: s.legende.copyWith(
                                      color: c.texteSecondaire,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right, color: c.accentTexte),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (!lieu.estPosition)
                ValueListenableBuilder<List<Lieu>>(
                  valueListenable: service.enregistres,
                  builder: (context, lieux, _) {
                    final enregistre = lieux.contains(lieu);
                    return IconButton(
                      icon: Icon(enregistre ? Icons.star : Icons.star_border),
                      color: enregistre ? c.accentTexte : c.texteSecondaire,
                      isSelected: enregistre,
                      tooltip: enregistre
                          ? context.textes.lieuRetirerEnregistre
                          : context.textes.lieuEnregistrer,
                      onPressed: () => enregistre
                          ? service.retirer(lieu)
                          : service.enregistrer(lieu),
                    );
                  },
                ),
            ],
          ),
          Divider(height: 1, color: c.trait.withValues(alpha: 0.4)),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                tooltip: context.textes.datePrecedente,
                onPressed: onVeille,
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: onDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: MotsEntiers(
                    child: Text(libelleJour, textAlign: TextAlign.center),
                  ),
                ),
              ),
              // Une icône plutôt qu'un lien sous la date : la carte garde
              // la même hauteur quel que soit le jour.
              if (!estAujourdhui)
                IconButton(
                  icon: const Icon(Icons.today),
                  tooltip: context.textes.dateRevenirAujourdhui,
                  onPressed: onAujourdhui,
                ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                tooltip: context.textes.dateSuivante,
                onPressed: onLendemain,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Frise de la journée, légende et, au besoin, avertissement de fuseau.
class _CarteFrise extends StatelessWidget {
  const _CarteFrise({
    required this.jour,
    required this.lieu,
    required this.creneaux,
    required this.maintenant,
    required this.avertissement,
  });

  final DateTime jour;
  final Lieu lieu;
  final CreneauxLumiere creneaux;
  final DateTime? maintenant;

  /// Heure du lieu différente de celle du téléphone (`avertissementFuseau`).
  final String? avertissement;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final petit = s.legende.copyWith(color: c.texteSecondaire);
    Widget pastille(Color couleur, String texte) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: couleur,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: c.textePrincipal, width: 0.5),
          ),
        ),
        const SizedBox(width: espace4),
        Flexible(child: Text(texte, style: petit)),
      ],
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: espace16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          espace12,
          espace12,
          espace12,
          espace8,
        ),
        child: Column(
          children: [
            FriseJournee(
              jour: jour,
              latitude: lieu.latitude,
              longitude: lieu.longitude,
              creneaux: creneaux,
              maintenant: maintenant,
            ),
            const SizedBox(height: espace4),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: espace12,
              children: [
                pastille(c.heureBleue, context.textes.heureBleue),
                pastille(c.heureDoree, context.textes.heureDoree),
                Tooltip(
                  message: context.textes.heureAideLumieres,
                  triggerMode: TooltipTriggerMode.tap,
                  showDuration: const Duration(seconds: 8),
                  child: SizedBox.square(
                    dimension: zoneTactileMin,
                    child: Icon(
                      Icons.info_outline,
                      size: 18,
                      color: c.accentTexte,
                    ),
                  ),
                ),
              ],
            ),
            if (avertissement case final texte?)
              Padding(
                padding: const EdgeInsets.only(top: espace8),
                child: Row(
                  children: [
                    Icon(Icons.schedule, color: c.accentTexte),
                    const SizedBox(width: espace8),
                    Expanded(child: Text(texte, style: s.corps)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Carte du matin ou du soir.
class _CarteMoment extends StatelessWidget {
  const _CarteMoment({required this.titre, required this.lignes});

  final String titre;
  final List<Widget> lignes;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: espace16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          espace16,
          espace12,
          espace16,
          espace8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: MotsEntiers(child: Text(titre, style: s.sousTitre)),
            ),
            const SizedBox(height: espace4),
            ...lignes,
          ],
        ),
      ),
    );
  }
}

/// « Heure dorée · 1 h 20 », puis « 7 h 23 – 8 h 43 » en 24 sp : sur une
/// ligne à 360 dp (décision 25). Ou créneau absent.
class _LigneCreneau extends StatelessWidget {
  const _LigneCreneau({
    required this.bleue,
    required this.creneau,
    required this.hauteurMidiDeg,
  });

  final bool bleue;
  final Creneau? creneau;

  /// Hauteur du soleil à midi : message du créneau absent.
  final double hauteurMidiDeg;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final nom = bleue ? context.textes.heureBleue : context.textes.heureDoree;
    final cr = creneau;
    final heures = cr == null
        ? null
        : libelleCreneau(context.textes, cr.debut.toLocal(), cr.fin.toLocal());
    final duree = cr == null
        ? null
        : libelleDuree(context.textes, Duration(minutes: cr.dureeMinutes));
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: espace8),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 36,
              decoration: BoxDecoration(
                color: bleue ? c.heureBleue : c.heureDoree,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: espace12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MotsEntiers(
                    child: Text(
                      duree == null ? nom : '$nom · $duree',
                      style: s.legende.copyWith(color: c.texteSecondaire),
                    ),
                  ),
                  MotsEntiers(
                    child: Text(
                      heures ??
                          creneauAbsent(
                            context.textes,
                            hauteurMidiDeg,
                            bleue: bleue,
                          ),
                      style: heures == null
                          ? s.corps.copyWith(color: c.texteSecondaire)
                          : s.valeurReglage.copyWith(fontSize: 24),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Lever  8 h 48  ↗ 127° SE », ou message des régions polaires.
class _LigneSoleil extends StatelessWidget {
  const _LigneSoleil({
    required this.nom,
    required this.instant,
    required this.azimutDeg,
    required this.absent,
  });

  final String nom;
  final DateTime? instant;
  final double? azimutDeg;
  final String absent;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final t = instant;
    final a = azimutDeg;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: espace8),
        child: Row(
          children: [
            SizedBox(
              width: 6,
              child: Icon(Icons.circle, size: 6, color: c.textePrincipal),
            ),
            const SizedBox(width: espace12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nom,
                    style: s.legende.copyWith(color: c.texteSecondaire),
                  ),
                  if (t == null)
                    Text(
                      absent,
                      style: s.corps.copyWith(color: c.texteSecondaire),
                    )
                  else
                    // L'heure, puis la direction ; passe à la ligne si le
                    // texte est grand.
                    Wrap(
                      spacing: espace16,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        MotsEntiers(
                          child: Text(
                            libelleHeure(context.textes, t.toLocal()),
                            style: s.valeurReglage,
                          ),
                        ),
                        if (a != null)
                          Semantics(
                            label: semantiqueDirection(context.textes, a),
                            child: ExcludeSemantics(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FlecheDirection(azimutDeg: a, taille: 40),
                                  const SizedBox(width: espace8),
                                  Flexible(
                                    child: Text(
                                      libelleCap(context.textes, a),
                                      style: s.corps.copyWith(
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
