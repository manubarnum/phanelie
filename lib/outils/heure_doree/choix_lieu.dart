import 'dart:async';

import 'package:flutter/material.dart';

import '../../calcul/lieux.dart';
import '../../calcul/soleil.dart';
import '../../calcul/villes.dart';
import '../../commun/plateforme.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'service_lieu.dart';
import 'textes_heure_doree.dart';

/// Ouvre la feuille de choix du lieu ; le lieu choisi devient le lieu
/// courant de [service].
Future<void> choisirLieu(
  BuildContext context,
  ServiceLieu service, {
  bool web = surLeWeb,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.couleurs.surface,
    builder: (_) => ChoixLieu(service: service, web: web),
  );
}

/// Position du téléphone, recherche d'une commune ou d'une ville, et lieux enregistrés.
class ChoixLieu extends StatefulWidget {
  const ChoixLieu({super.key, required this.service, this.web = surLeWeb});

  final ServiceLieu service;

  /// Version web : autres libellés, et pas de bouton vers les réglages, qu'un
  /// site ne peut pas ouvrir.
  final bool web;

  @override
  State<ChoixLieu> createState() => _ChoixLieuState();
}

class _ChoixLieuState extends State<ChoixLieu> {
  final TextEditingController _saisie = TextEditingController();
  Timer? _attente;

  bool _rechercheEnCours = false;
  List<Lieu> _resultats = const [];
  String? _messageRecherche;
  int _numeroRecherche = 0;

  bool _positionEnCours = false;
  EtatPosition? _etatPosition;

  /// Un lieu est choisi : un second appui pendant l'écriture fermerait
  /// aussi l'outil, et une position reçue ensuite remplacerait la commune
  /// choisie (E7).
  bool _choixFait = false;

  ServiceLieu get _service => widget.service;

  @override
  void dispose() {
    _attente?.cancel();
    _service.annulerRecherche();
    _saisie.dispose();
    super.dispose();
  }

  /// Pas de requête à chaque frappe : la recherche part après une pause.
  void _surSaisie(String texte) {
    _attente?.cancel();
    if (texte.trim().length < longueurRechercheMin) {
      _numeroRecherche++;
      _service.annulerRecherche();
      setState(() {
        _resultats = const [];
        _messageRecherche = null;
        _rechercheEnCours = false;
      });
      // Nom court (Eu, Ry) : après la même pause, dire quoi faire (E6).
      if (texte.trim().isNotEmpty) {
        _attente = Timer(_pause, _nomCourt);
      }
      return;
    }
    _attente = Timer(_pause, () => _chercher(texte));
  }

  static const Duration _pause = Duration(milliseconds: 450);

  /// Nom de deux lettres au plus : une ville de ce nom exact (« Ås »), et de
  /// quoi trouver une commune.
  Future<void> _nomCourt() async {
    if (!mounted) return;
    final numero = ++_numeroRecherche;
    setState(() => _messageRecherche = context.textes.lieuNomCourt);
    final villes = await _service.rechercherVilles(
      _saisie.text,
      context.textes.langue,
    );
    if (mounted && numero == _numeroRecherche) {
      setState(() => _resultats = villes);
    }
  }

  /// Au-delà, les villes s'affichent sans attendre les communes : la
  /// recherche reste utile avec un réseau lent.
  static const Duration _patience = Duration(milliseconds: 1500);

  /// Communes françaises, par le réseau, et villes d'Europe, dans l'appli.
  Future<void> _chercher(String texte) async {
    final numero = ++_numeroRecherche;
    // Une saisie plus récente a pris le relais.
    bool perimee() => !mounted || numero != _numeroRecherche;
    setState(() => _rechercheEnCours = true);

    final langue = context.textes.langue;
    final communes = _service.rechercher(texte);
    var villes = await _service.rechercherVilles(texte, langue);
    if (perimee()) return;
    var villesAffichees = false;
    final attente = Timer(_patience, () {
      if (perimee() || villes.isEmpty) return;
      villesAffichees = true;
      setState(() {
        _resultats = villes;
        _messageRecherche = null;
      });
    });
    final r = await communes;
    attente.cancel();
    if (perimee()) return;
    if (r.etat != EtatRecherche.trouve) {
      villes = await _service.rechercherVilles(texte, langue, france: true);
      if (perimee()) return;
    }
    setState(() {
      _rechercheEnCours = false;
      // Rien ne bouge sous le doigt : les communes arrivées en retard se
      // placent après les villes déjà affichées.
      _resultats = villesAffichees
          ? [...villes, ...r.lieux]
          : melangerLieux(texte, r.lieux, villes);
      _messageRecherche = messageRecherche(
        context.textes,
        r,
        villes: villes.isNotEmpty,
      );
    });
  }

  Future<void> _position() async {
    setState(() {
      _positionEnCours = true;
      _etatPosition = null;
    });
    final r = await _service.positionTelephone();
    if (!mounted) return;
    final lieu = r.lieu;
    if (lieu != null) {
      await _choisir(lieu);
      return;
    }
    setState(() {
      _positionEnCours = false;
      _etatPosition = r.etat;
    });
  }

  Future<void> _choisir(Lieu lieu) async {
    if (_choixFait) return;
    _choixFait = true;
    await _service.choisir(lieu);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(espace16, 0, espace16, espace24),
          children: [
            Text(context.textes.lieuChoisir, style: s.sousTitre),
            const SizedBox(height: espace12),
            OutlinedButton.icon(
              onPressed: _positionEnCours ? null : _position,
              icon: _positionEnCours
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: Text(
                _positionEnCours
                    ? context.textes.lieuRecherchePosition
                    : libelleBoutonPosition(context.textes, web: widget.web),
              ),
            ),
            if (_etatPosition case final etat?)
              _MessagePosition(etat: etat, service: _service, web: widget.web),
            const SizedBox(height: espace16),
            TextField(
              controller: _saisie,
              onChanged: _surSaisie,
              onSubmitted: (t) {
                _attente?.cancel();
                if (t.trim().length >= longueurRechercheMin) {
                  _chercher(t);
                } else if (t.trim().isNotEmpty) {
                  _nomCourt();
                }
              },
              textInputAction: TextInputAction.search,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: context.textes.lieuRechercher,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _rechercheEnCours
                    ? const Padding(
                        padding: EdgeInsets.all(espace12),
                        child: SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_messageRecherche case final message?)
              Padding(
                padding: const EdgeInsets.only(top: espace8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: s.corps.copyWith(color: c.texteSecondaire),
                  ),
                ),
              ),
            for (final lieu in _resultats)
              _LigneLieu(lieu: lieu, onChoisir: () => _choisir(lieu)),
            ValueListenableBuilder<List<Lieu>>(
              valueListenable: _service.enregistres,
              builder: (context, lieux, _) {
                if (lieux.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: espace24),
                    Semantics(
                      header: true,
                      child: Text(
                        context.textes.lieuEnregistres,
                        style: s.legende.copyWith(
                          color: c.accentTexte,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    for (final lieu in lieux)
                      _LigneLieu(
                        lieu: lieu,
                        onChoisir: () => _choisir(lieu),
                        onRetirer: () => _service.retirer(lieu),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MessagePosition extends StatelessWidget {
  const _MessagePosition({
    required this.etat,
    required this.service,
    required this.web,
  });

  final EtatPosition etat;
  final ServiceLieu service;
  final bool web;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final message = messagePosition(context.textes, etat, web: web);
    if (message == null) return const SizedBox.shrink();
    final reglages = switch (etat) {
      _ when web => null,
      EtatPosition.refuseeDefinitivement => service.ouvrirReglagesAppli,
      EtatPosition.desactivee => service.ouvrirReglagesLocalisation,
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.only(top: espace8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: c.accentTexte),
          const SizedBox(width: espace8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: s.corps.copyWith(color: c.texteSecondaire),
                  ),
                ),
                if (reglages != null)
                  TextButton(
                    onPressed: reglages,
                    child: Text(context.textes.ouvrirReglages),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LigneLieu extends StatelessWidget {
  const _LigneLieu({
    required this.lieu,
    required this.onChoisir,
    this.onRetirer,
  });

  final Lieu lieu;
  final VoidCallback onChoisir;
  final VoidCallback? onRetirer;

  @override
  Widget build(BuildContext context) {
    final detail = detailLieu(context.textes, lieu);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        lieu.estPosition ? Icons.my_location : Icons.place_outlined,
      ),
      title: Text(libelleLieu(context.textes, lieu)),
      subtitle: detail.isEmpty ? null : Text(detail),
      trailing: onRetirer == null
          ? null
          : IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: context.textes.lieuRetirer(
                lieu: libelleLieu(context.textes, lieu),
              ),
              onPressed: onRetirer,
            ),
      onTap: onChoisir,
    );
  }
}
