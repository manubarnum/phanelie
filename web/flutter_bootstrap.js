{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    // Un signe absent de nos polices n'est jamais demandé à Google : la
    // requête reste sur ce site (404, le signe s'affiche en carré).
    // Adresse complète : relative, Flutter la résout mal dans certains cas.
    fontFallbackBaseUrl: new URL('polices/', document.baseURI).href,
  },
});
