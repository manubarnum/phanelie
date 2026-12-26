import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../commun/mots_entiers.dart';
import '../commun/plateforme.dart';
import '../langues/etat_langue.dart';
import '../langues/langues.dart';
import '../theme/theme.dart';
import 'courriel_io.dart' if (dart.library.js_interop) 'courriel_web.dart';
import 'textes_accueil.dart';

/// Objet de l'e-mail, le même dans toutes les langues pour reconnaître et
/// trier les messages : « Phanélie – traduction – DE ».
String objetSignalement(Textes t) =>
    '$nomAppli – traduction – ${t.langue.name.toUpperCase()}';

/// Message à compléter : la langue, l'[ecran] et la version, rien d'autre.
String messageSignalement(
  Textes t, {
  required String ecran,
  bool web = surLeWeb,
}) => t.signalerMessage(
  langue: t.langueNom,
  ecran: ecran,
  version: versionAffichee(web: web),
);

/// Adresse `mailto:` d'un e-mail prêt à relire.
String adresseCourriel({required String objet, required String message}) {
  // `Uri` écrirait les espaces « + », que les applications d'e-mail affichent
  // tels quels ; les retours à la ligne s'y écrivent CR LF.
  final corps = message.replaceAll('\n', '\r\n');
  return 'mailto:$adresseContact'
      '?subject=${Uri.encodeComponent(objet)}'
      '&body=${Uri.encodeComponent(corps)}';
}

/// Donne à [LienSignalement] le nom de l'écran affiché, pour les écrans
/// construits par un composant partagé (`DispositionOutil`).
class EcranSignalable extends InheritedWidget {
  const EcranSignalable({super.key, required this.nom, required super.child});

  /// Nom de l'écran, dans la langue affichée.
  final String Function(Textes t) nom;

  static String? nomDe(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<EcranSignalable>()
      ?.nom(context.textes);

  @override
  bool updateShouldNotify(EcranSignalable ancien) => nom != ancien.nom;
}

/// « Signaler une erreur de traduction », en bas d'un écran. Absent en
/// français, langue d'origine.
class LienSignalement extends StatelessWidget {
  const LienSignalement({
    super.key,
    this.ecran,
    this.marges = const EdgeInsets.only(top: espace24),
  });

  /// Vrai si le lien d'un [EcranSignalable] s'affiche : une liste n'a pas à
  /// recevoir un élément vide, qui fausserait son défilement.
  static bool utile(BuildContext context) =>
      context.textes.signalable && EcranSignalable.nomDe(context) != null;

  /// Nom de l'écran ; par défaut, celui de l'[EcranSignalable] autour.
  final String? ecran;
  final EdgeInsets marges;

  @override
  Widget build(BuildContext context) {
    final t = context.textes;
    final nom = ecran ?? EcranSignalable.nomDe(context);
    if (nom == null || !t.signalable) return const SizedBox.shrink();
    return Padding(
      padding: marges,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            minimumSize: const Size(zoneTactileMin, zoneTactileMin),
          ),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => FenetreSignalement(ecran: nom),
          ),
          icon: const Icon(Icons.translate),
          label: Text(t.signalerErreur),
        ),
      ),
    );
  }
}

/// Montre tout le message avant de le confier à l'application d'e-mail, avec
/// de quoi le copier si aucune ne répond.
class FenetreSignalement extends StatefulWidget {
  const FenetreSignalement({
    super.key,
    required this.ecran,
    this.web = surLeWeb,
    this.ouvrir = ouvrirCourriel,
  });

  final String ecran;
  final bool web;

  /// Remplacé dans les tests.
  final Future<bool> Function(String adresse) ouvrir;

  @override
  State<FenetreSignalement> createState() => _FenetreSignalementState();
}

class _FenetreSignalementState extends State<FenetreSignalement> {
  /// Résultat de la dernière action, annoncé par TalkBack.
  String Function(Textes t)? _resultat;

  @override
  Widget build(BuildContext context) {
    final t = context.textes;
    final s = context.styles;
    final message = messageSignalement(t, ecran: widget.ecran, web: widget.web);
    final resultat = _resultat;

    return AlertDialog(
      scrollable: true,
      title: MotsEntiers(child: Text(t.signalerErreur, style: s.sousTitre)),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.signalerExplication, style: s.corps),
          const SizedBox(height: espace12),
          SelectableText(adresseContact, style: s.corps),
          const SizedBox(height: espace12),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: context.couleurs.trait),
            ),
            child: Padding(
              padding: const EdgeInsets.all(espace12),
              child: SelectableText(message, style: s.corps),
            ),
          ),
          Semantics(
            container: true,
            liveRegion: true,
            child: resultat == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: espace12),
                    child: Text(resultat(t), style: s.corps),
                  ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.fermer),
        ),
        TextButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: message));
            _dire((t) => t.signalerCopie);
          },
          child: Text(t.signalerCopier),
        ),
        FilledButton(
          onPressed: () async {
            final ouvert = await widget.ouvrir(
              adresseCourriel(objet: objetSignalement(t), message: message),
            );
            _dire(ouvert ? null : (t) => t.signalerSansApplication);
          },
          child: Text(t.signalerEcrire),
        ),
      ],
    );
  }

  void _dire(String Function(Textes t)? resultat) {
    if (mounted) setState(() => _resultat = resultat);
  }
}
