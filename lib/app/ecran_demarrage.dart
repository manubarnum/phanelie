import 'package:flutter/material.dart';

import '../commun/largeur_page.dart';
import '../commun/logo_phanelie.dart';
import '../commun/mots_entiers.dart';
import '../langues/langues.dart';
import '../outils/parcours/ecran_parcours.dart';
import '../theme/theme.dart';
import 'ecran_accueil.dart';
import 'preferences_appli.dart';

/// Au premier lancement, les deux portes (« Je débute », « J'explore ») ;
/// ensuite, directement l'accueil.
class EcranDemarrage extends StatefulWidget {
  const EcranDemarrage({super.key});

  @override
  State<EcranDemarrage> createState() => _EcranDemarrageState();
}

class _EcranDemarrageState extends State<EcranDemarrage> {
  final PreferencesAppli _prefs = PreferencesAppli.instance;

  @override
  void initState() {
    super.initState();
    _prefs.charger();
  }

  Future<void> _debuter() async {
    await _prefs.marquerPremierLancement();
    if (!mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const EcranParcours()));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool?>(
    valueListenable: _prefs.premierLancementFait,
    builder: (context, fait, _) => switch (fait) {
      null => const Scaffold(body: Center(child: CircularProgressIndicator())),
      true => const EcranAccueil(),
      false => EcranPortes(
        onDebuter: _debuter,
        onExplorer: _prefs.marquerPremierLancement,
      ),
    },
  );
}

/// Les deux portes du premier lancement.
class EcranPortes extends StatelessWidget {
  const EcranPortes({
    super.key,
    required this.onDebuter,
    required this.onExplorer,
  });

  final VoidCallback onDebuter, onExplorer;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final t = context.textes;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: margesLecture(context, const EdgeInsets.all(espace24)),
          children: [
            const SizedBox(height: espace24),
            Semantics(header: true, child: const LogoPhanelie()),
            const SizedBox(height: espace8),
            MotsEntiers(child: Text(t.accroche, style: s.annotation)),
            const SizedBox(height: espace16),
            MotsEntiers(child: Text(t.presentationCourte, style: s.corps)),
            const SizedBox(height: espace32),
            MotsEntiers(child: Text(t.portesQuestion, style: s.sousTitre)),
            const SizedBox(height: espace16),
            _Porte(
              icone: Icons.flag_outlined,
              titre: t.portesDebuter,
              detail: t.portesDebuterDetail,
              principale: true,
              onPressed: onDebuter,
            ),
            const SizedBox(height: espace12),
            _Porte(
              icone: Icons.explore_outlined,
              titre: t.portesExplorer,
              detail: t.portesExplorerDetail,
              principale: false,
              onPressed: onExplorer,
            ),
          ],
        ),
      ),
    );
  }
}

class _Porte extends StatelessWidget {
  const _Porte({
    required this.icone,
    required this.titre,
    required this.detail,
    required this.principale,
    required this.onPressed,
  });

  final IconData icone;
  final String titre, detail;
  final bool principale;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final contenu = Padding(
      padding: const EdgeInsets.symmetric(vertical: espace12),
      child: Row(
        children: [
          Icon(icone),
          const SizedBox(width: espace12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MotsEntiers(
                  child: Text(
                    titre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      // Police variable : la graisse passe par l'axe wght.
                      fontVariations: [FontVariation.weight(600)],
                    ),
                  ),
                ),
                MotsEntiers(child: Text(detail)),
              ],
            ),
          ),
        ],
      ),
    );
    final style = const ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(64, 64)),
      alignment: AlignmentDirectional.centerStart,
    );
    return principale
        ? FilledButton(style: style, onPressed: onPressed, child: contenu)
        : OutlinedButton(style: style, onPressed: onPressed, child: contenu);
  }
}
