import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/parcours.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'textes_parcours.dart';

/// Quiz d'une étape : choix dans un ordre mélangé, verdict (icône et
/// libellé) et explication après chaque réponse, réessai illimité. Une
/// question juste est figée ; quand toutes le sont, [onReussi] est appelé.
class VueQuiz extends StatefulWidget {
  const VueQuiz({
    super.key,
    required this.questions,
    required this.profil,
    required this.onReussi,
    this.alea,
  });

  final List<Question> questions;
  final ProfilAppareil profil;
  final VoidCallback onReussi;

  /// Hasard du mélange (fixé dans les tests).
  final Random? alea;

  @override
  State<VueQuiz> createState() => _VueQuizState();
}

class _VueQuizState extends State<VueQuiz> {
  late List<List<int>> _ordres;

  /// Dernière réponse de chaque question (index d'origine), ou null.
  late List<int?> _reponses;
  bool _signale = false;

  @override
  void initState() {
    super.initState();
    _preparer();
  }

  @override
  void didUpdateWidget(VueQuiz ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.profil != widget.profil ||
        !_memeQuiz(ancien.questions, widget.questions)) {
      _preparer();
    }
  }

  /// Vrai pour le même quiz dans une autre langue : les réponses restent.
  bool _memeQuiz(List<Question> a, List<Question> b) =>
      a.length == b.length &&
      [
        for (final p in ProfilAppareil.values)
          for (final (i, q) in a.indexed)
            q.bonneReponsePour(p) == b[i].bonneReponsePour(p) &&
                q.choixPour(p).length == b[i].choixPour(p).length,
      ].every((pareil) => pareil);

  void _preparer() {
    final alea = widget.alea ?? Random();
    _ordres = [
      for (final q in widget.questions)
        ordreMelange(q.choixPour(widget.profil).length, alea),
    ];
    _reponses = List.filled(widget.questions.length, null);
    _signale = false;
  }

  bool _juste(int i) =>
      _reponses[i] == widget.questions[i].bonneReponsePour(widget.profil);

  void _repondre(int question, int choix) {
    if (_juste(question)) return;
    setState(() => _reponses[question] = choix);
    final toutes = [for (final r in _reponses) r ?? -1];
    if (!_signale &&
        _reponses.every((r) => r != null) &&
        quizReussi(widget.questions, toutes, widget.profil)) {
      _signale = true;
      widget.onReussi();
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.questions.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (var i = 0; i < n; i++) _question(context, i, n)],
    );
  }

  Widget _question(BuildContext context, int i, int n) {
    final s = context.styles;
    final c = context.couleurs;
    final q = widget.questions[i];
    final p = widget.profil;
    final choix = q.choixPour(p);
    final bonne = q.bonneReponsePour(p);
    final reponse = _reponses[i];
    final juste = reponse == bonne;
    final explication = q.explicationPour(p);
    return Padding(
      padding: const EdgeInsets.only(top: espace16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(repereQuestion(context.textes, i, n), style: s.legende),
          const SizedBox(height: espace4),
          MotsEntiers(
            child: Text(
              q.enoncePour(p),
              style: s.corps.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: espace8),
          for (final k in _ordres[i])
            Padding(
              padding: const EdgeInsets.only(bottom: espace8),
              child: _Choix(
                texte: choix[k],
                choisi: reponse == k,
                juste: k == bonne,
                fige: juste,
                onPressed: () => _repondre(i, k),
              ),
            ),
          if (reponse != null)
            Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    juste ? Icons.check_circle_outline : Icons.highlight_off,
                    color: juste ? c.accent : c.texteSecondaire,
                  ),
                  const SizedBox(width: espace8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          juste
                              ? context.textes.parcReponseJuste
                              : context.textes.parcReponseFausse,
                          style: s.corps.copyWith(
                            fontWeight: FontWeight.w600,
                            color: juste ? c.accentTexte : null,
                          ),
                        ),
                        if (juste || explication.isNotEmpty)
                          MotsEntiers(
                            child: Text(
                              explication.isNotEmpty
                                  ? explication
                                  : bonneReponse(context.textes, choix[bonne]),
                              style: s.corps,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Un choix de réponse. Choisi : marqué d'une icône (juste ou faux) en plus
/// de la couleur.
class _Choix extends StatelessWidget {
  const _Choix({
    required this.texte,
    required this.choisi,
    required this.juste,
    required this.fige,
    required this.onPressed,
  });

  final String texte;
  final bool choisi, juste, fige;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final marque = choisi
        ? (juste ? Icons.check : Icons.close)
        : Icons.radio_button_unchecked;
    final t = context.textes;
    final lu = !choisi
        ? texte
        : juste
        ? t.parcChoixJuste(choix: texte)
        : t.parcChoixFaux(choix: texte);
    return Semantics(
      button: true,
      selected: choisi,
      label: lu,
      excludeSemantics: true,
      onTap: fige ? null : onPressed,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(zoneTactileMin, zoneTactileMin),
          alignment: AlignmentDirectional.centerStart,
          // Bonne réponse trouvée : figée, mais bien lisible.
          disabledForegroundColor: choisi && juste ? c.accentTexte : null,
          side: choisi && juste ? BorderSide(color: c.accent, width: 2) : null,
        ),
        onPressed: fige ? null : onPressed,
        child: Row(
          children: [
            Icon(marque, size: 20),
            const SizedBox(width: espace8),
            Expanded(child: MotsEntiers(child: Text(texte))),
          ],
        ),
      ),
    );
  }
}
