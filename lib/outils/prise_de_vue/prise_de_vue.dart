// Écran de l'outil Prise de vue, à importer à la place des deux fichiers
// ci-dessous : l'appareil photo et ML Kit n'existent que sous Android ; dans
// un navigateur, un écran de remplacement a le même constructeur.

export 'ecran_prise_de_vue.dart'
    if (dart.library.js_interop) 'ecran_prise_de_vue_web.dart';
