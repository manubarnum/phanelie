import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/couleurs.dart';
import '../theme/styles.dart';
import '../fiches/ecran_liste_fiches.dart';
import '../outils/balance_blancs/ecran_balance_blancs.dart';
import '../outils/capteurs/ecran_capteurs.dart';
import '../outils/composition/ecran_composition.dart';
import '../outils/developpement/ecran_developpement.dart';
import '../outils/parcours/carte_reprendre_parcours.dart';
import '../outils/retouche/ecran_retouche.dart';
import '../outils/exposition/ecran_exposition.dart';
import '../outils/heure_doree/ecran_heure_doree.dart';
import '../outils/prise_de_vue/ecran_prise_de_vue.dart';
import '../outils/raw/ecran_raw.dart';
import '../outils/profondeur_champ/ecran_profondeur_champ.dart';
import 'demo_composants.dart';

/// Aperçu du thème, en attendant l'écran d'accueil.
class EcranProvisoire extends StatelessWidget {
  const EcranProvisoire({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.extension<CouleursPhanelie>()!;
    final s = theme.extension<StylesPhanelie>()!;

    return Scaffold(
      appBar: AppBar(title: const Text('Phanélie')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Révéler l’image', style: s.sousTitre),
            const SizedBox(height: 8),
            Text(
              'Comprendre et maîtriser son reflex : exposition, netteté, '
              'lumière.',
              style: s.corps,
            ),
            const SizedBox(height: 16),
            const CarteReprendreParcours(),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ouverture', style: s.sousTitre),
                    Text('f/5.6', style: s.valeurReglageGrande),
                    const SizedBox(height: 8),
                    Text('Vitesse et sensibilité', style: s.sousTitre),
                    Text('1/125 s', style: s.valeurReglage),
                    Text('ISO 1 600', style: s.valeurReglage),
                    const SizedBox(height: 8),
                    Text('−1 IL ici… +1 IL là', style: s.annotation),
                    Text('Légende : 0 O, 1 l I', style: s.legende),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _Etat(Icons.check_circle, 'Exposition correcte', c.etatCorrecte),
            _Etat(Icons.arrow_downward, 'Sous-exposée', c.etatSousExposee),
            _Etat(Icons.arrow_upward, 'Surexposée', c.etatSurexposee),
            _Etat(Icons.lock, 'Limite atteinte', c.etatLimite),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: 'Phanélie',
              ),
              child: const Text('Licences'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EcranExposition(),
                ),
              ),
              child: const Text('Exposition'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EcranProfondeurChamp(),
                ),
              ),
              child: const Text('Profondeur de champ'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const EcranCapteurs()),
              ),
              child: const Text('Capteurs et focales'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EcranBalanceBlancs(),
                ),
              ),
              child: const Text('Balance des blancs'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => const EcranRaw())),
              child: const Text('Du capteur à l’image'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => EcranHeureDoree()),
              ),
              child: const Text('Heure dorée'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => EcranPriseDeVue()),
              ),
              child: const Text('Prise de vue'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EcranListeFiches(),
                ),
              ),
              child: const Text('Par sujet'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EcranComposition(),
                ),
              ),
              child: const Text('Cadrage et composition'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EcranDeveloppement(),
                ),
              ),
              child: const Text('Développer un RAW'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const EcranRetouche()),
              ),
              child: const Text('Retouches élémentaires'),
            ),
            if (kDebugMode) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DemoComposants(),
                  ),
                ),
                child: const Text('Composants (debug)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Etat extends StatelessWidget {
  const _Etat(this.icone, this.libelle, this.couleur);

  final IconData icone;
  final String libelle;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icone, color: couleur),
          const SizedBox(width: 8),
          Expanded(
            child: Text(libelle, style: TextStyle(color: couleur)),
          ),
        ],
      ),
    );
  }
}
