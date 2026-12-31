import 'package:flutter/material.dart';

import '../../app/signalement.dart';
import '../../calcul/exposition.dart';
import '../../calcul/scenes_3d.dart';
import '../../commun/barre_outil.dart';
import '../../commun/blocs_outil.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/message_reessayer.dart';
import '../../commun/mots_entiers.dart';
import '../../commun/precharger_images.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'images_scenes_3d.dart';
import 'loupe_scene.dart';
import 'textes_scenes_3d.dart';
import 'vue_scene.dart';

/// Ouvre le défi photo d'une fiche.
Future<void> ouvrirScene(BuildContext context, SceneId scene) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => EcranScene(scene: scene)));

/// Défi photo : une scène à photographier en priorité à l'ouverture. On
/// choisit où faire le point et l'ouverture, on déclenche, et l'appli dit ce
/// que montre la photo.
class EcranScene extends StatefulWidget {
  const EcranScene({super.key, required this.scene});

  final SceneId scene;

  @override
  State<EcranScene> createState() => _EcranSceneState();
}

class _EcranSceneState extends State<EcranScene> {
  DefiScene _defi = DefiScene.values.first;
  SujetScene _point = pointDepartScene;
  int _ouverture = ouvertureDepartScene;

  /// Vrai une fois la photo prise ; changer un réglage l'efface.
  bool _prise = false;

  /// Milieu de la loupe, en pixels de l'image ; `null` : fermée. Elle n'est
  /// jamais ailleurs que sur le sujet choisi ou à l'endroit touché.
  Offset? _loupe;

  /// Réglages de l'image affichée : la dernière lue. `null` avant la première.
  ({SujetScene point, int ouverture})? _affichee;

  bool _illisible = false;

  final _cleRetour = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_affichee == null) _lireImage();
  }

  void _regler({SujetScene? point, int? ouverture}) {
    setState(() {
      _point = point ?? _point;
      _ouverture = ouverture ?? _ouverture;
      _prise = false;
      if (point != null && _loupe != null) {
        _loupe = centreSujet(widget.scene, point);
      }
    });
    _lireImage();
  }

  void _commencer(DefiScene defi) {
    setState(() {
      _defi = defi;
      _point = pointDepartScene;
      _ouverture = ouvertureDepartScene;
      _prise = false;
      _loupe = null;
    });
    _lireImage();
  }

  void _declencher() {
    setState(() => _prise = true);
    // Le retour s'affiche sous le bouton, parfois hors de l'écran.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final retour = _cleRetour.currentContext;
      if (!mounted || retour == null) return;
      // Plus haut que la place (texte très agrandi), il se lit du début.
      final tropHaut =
          retour.size!.height >
          Scrollable.of(retour).position.viewportDimension;
      Scrollable.ensureVisible(
        retour,
        alignmentPolicy: tropHaut
            ? ScrollPositionAlignmentPolicy.explicit
            : ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 250),
      );
    });
  }

  /// Lit l'image des réglages choisis, puis d'avance ses seules voisines : les
  /// 24 ensemble ne tiendraient pas dans le cache d'images de Flutter.
  Future<void> _lireImage() async {
    final point = _point;
    final ouverture = _ouverture;
    _illisible = false;
    final lue = await prechargerImages(context, [
      cheminScene(widget.scene, point, ouverture),
    ]);
    // Un autre réglage a pu être choisi pendant la lecture.
    if (!mounted || point != _point || ouverture != _ouverture) return;
    setState(() {
      if (lue) {
        _affichee = (point: point, ouverture: ouverture);
      } else {
        _illisible = true;
      }
    });
    if (!lue) return;
    final i = ouverturesScene.indexOf(ouverture);
    await prechargerImages(context, [
      for (final j in [i - 1, i + 1])
        if (j >= 0 && j < ouverturesScene.length)
          cheminScene(widget.scene, point, ouverturesScene[j]),
      for (final s in SujetScene.values)
        if (s != point) cheminScene(widget.scene, s, ouverture),
    ]);
  }

  @override
  Widget build(BuildContext context) => EcranSignalable(
    nom: (t) => t.sceneDefiPhoto,
    child: Scaffold(
      backgroundColor: context.couleurs.fond,
      appBar: barreOutil(
        context,
        titre: context.textes.sceneDefiPhoto,
        aideReinitialiser: context.textes.reglagesDeDepart,
        onReinitialiser: () => _commencer(_defi),
      ),
      body: SafeArea(
        top: false,
        child: DispositionOutil(
          page: _defi,
          // Les textes sont hors de l'image fixe : très agrandis, ils
          // l'écraseraient.
          fixe: Padding(
            padding: const EdgeInsets.symmetric(horizontal: espace16),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: hauteurImageSousOnglets(context),
                ),
                child: _photo(),
              ),
            ),
          ),
          placeFixe: 1,
          gauche: [
            Padding(
              padding: const EdgeInsets.only(bottom: espace8),
              child: TitreOutil(titreDefi(context.textes, _defi)),
            ),
            LegendeOutil(context.textes.sceneImageSynthese),
          ],
          droite: _reglages(),
        ),
      ),
    ),
  );

  Widget _photo() {
    final affichee = _affichee;
    if (!_illisible && affichee != null) {
      return VueScene(
        scene: widget.scene,
        point: affichee.point,
        ouverture: affichee.ouverture,
        loupe: _loupe,
        onLoupe: (centre) => setState(() => _loupe = centre),
      );
    }
    return AspectRatio(
      aspectRatio: tailleImageScene.aspectRatio,
      child: _illisible
          ? MessageReessayer(
              message: context.textes.photoIllisible,
              onReessayer: () {
                setState(() => _illisible = false);
                _lireImage();
              },
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }

  List<Widget> _reglages() {
    final t = context.textes;
    return [
      // Le groupe de pastilles porte déjà ce nom pour TalkBack.
      ExcludeSemantics(child: LegendeOutil(t.scenePointSur)),
      ChoixPastilles(
        titre: t.scenePointSur,
        valeurs: SujetScene.values,
        nom: (s) => nomSujet(t, s),
        choisie: _point,
        onChoix: (s) => _regler(point: s),
      ),
      LegendeOutil(t.sceneModeA),
      Padding(
        padding: margesBloc,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Valeur(t.sceneVousReglez, libelleOuverture(_ouverture)),
            ),
            const SizedBox(width: espace16),
            Expanded(
              child: _Valeur(
                t.sceneAppareilRegle,
                libelleVitesse(vitessePour(_ouverture), langue: t.langue),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: espace8),
      _curseurOuverture(),
      Padding(
        padding: margesBloc,
        child: Center(
          child: FilledButton.icon(
            onPressed: _declencher,
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(t.sceneDeclencher),
          ),
        ),
      ),
      KeyedSubtree(key: _cleRetour, child: _retour()),
      Padding(
        padding: margesBloc,
        child: Wrap(
          spacing: espace12,
          runSpacing: espace8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              // Ouverte, la coche prend la place de l'icône.
              avatar: _loupe == null ? const Icon(Icons.zoom_in) : null,
              label: LibellePastille(t.sceneLoupe),
              selected: _loupe != null,
              onSelected: (ouverte) => setState(
                () =>
                    _loupe = ouverte ? centreSujet(widget.scene, _point) : null,
              ),
            ),
            OutlinedButton(
              onPressed: () => _commencer(
                DefiScene.values[(_defi.index + 1) % DefiScene.values.length],
              ),
              child: Text(t.sceneAutreDefi),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _retour() {
    final t = context.textes;
    if (!_prise) return TexteOutil(t.sceneDepart);
    final retour = juger(_defi, _point, _ouverture);
    return CarteResultat(
      texteRetour(t, retour),
      reussi: retour.reussi,
      aide: _ouverture == ouverturesScene.last ? aideDiffraction(t) : null,
    );
  }

  /// Orienté comme dans les outils : vers la droite, plus ouvert.
  Widget _curseurOuverture() {
    final t = context.textes;
    final max = ouverturesScene.length - 1;
    final position = max - ouverturesScene.indexOf(_ouverture);
    void aller(int p) => _regler(ouverture: ouverturesScene[max - p]);
    return CurseurGradue(
      nom: t.reglageOuverture,
      valeur: libelleOuverture(_ouverture),
      index: position,
      indexMax: max,
      crans: 1,
      aideMoins: t.fermerDiaphragme,
      aidePlus: t.ouvrirDiaphragme,
      onMoins: position > 0 ? () => aller(position - 1) : null,
      onPlus: position < max ? () => aller(position + 1) : null,
      onIndex: aller,
    );
  }
}

/// Un réglage et qui le choisit : « Vous réglez », « f/8 ». TalkBack lit les
/// deux ensemble.
class _Valeur extends StatelessWidget {
  const _Valeur(this.nom, this.valeur);

  final String nom, valeur;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MotsEntiers(child: Text(nom, style: s.legende)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(valeur, style: s.valeurReglage),
          ),
        ],
      ),
    );
  }
}
