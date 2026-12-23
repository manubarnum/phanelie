#!/usr/bin/env bash
# Génère les images de l'icône et du logo à partir des SVG de ce dossier.
# Linux (bash) ; nécessite Chromium (rendu SVG sans interface).
# Usage, depuis la racine du dépôt : design/icone/generer.sh
set -euo pipefail
cd "$(dirname "$0")"
ici="$(pwd)"
res=../../android/app/src/main/res
logo=../../assets/images/logo
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# rendre <svg> <largeur> <hauteur> <sortie.png>
rendre() {
  printf '<html><body style="margin:0"><img src="file://%s/%s" style="display:block;width:%spx;height:%spx"></body></html>' \
    "$ici" "$1" "$2" "$3" > "$tmp/page.html"
  chromium --headless --disable-gpu --hide-scrollbars --default-background-color=00000000 \
    --window-size="$2,$3" --screenshot="$tmp/rendu.png" "file://$tmp/page.html" >/dev/null 2>&1
  mkdir -p "$(dirname "$4")"
  mv "$tmp/rendu.png" "$4"
}

# Icône adaptative (108 dp) et icône classique (48 dp) par densité.
for d in mdpi:1 hdpi:1.5 xhdpi:2 xxhdpi:3 xxxhdpi:4; do
  nom=${d%%:*}; k=${d##*:}
  a=$(awk "BEGIN{print int(108*$k)}"); c=$(awk "BEGIN{print int(48*$k)}")
  rendre ic_launcher_avant_plan.svg "$a" "$a" "$res/drawable-$nom/ic_launcher_avant_plan.png"
  rendre ic_launcher_monochrome.svg "$a" "$a" "$res/drawable-$nom/ic_launcher_monochrome.png"
  rendre ic_launcher_complet.svg "$c" "$c" "$res/mipmap-$nom/ic_launcher.png"
done

# Logo et icône affichés dans l'appli (variantes de résolution Flutter).
for k in 1 2 3 4; do
  dossier="$logo"; [ "$k" = 1 ] || dossier="$logo/$k.0x"
  rendre phanelie-logo.svg $((244 * k)) $((64 * k)) "$dossier/phanelie-logo.png"
  rendre phanelie-icone.svg $((72 * k)) $((64 * k)) "$dossier/phanelie-icone.png"
done

# Version web : onglet du navigateur et écran d'accueil du téléphone.
rendre ic_launcher_complet.svg 48 48 ../../web/favicon.png
for c in 192 512; do
  rendre ic_launcher_complet.svg "$c" "$c" "../../web/icons/Icon-$c.png"
  rendre ic_launcher_complet.svg "$c" "$c" "../../web/icons/Icon-maskable-$c.png"
done

# Icône du Play Store (512 × 512), hors de l'appli.
rendre ic_launcher_complet.svg 512 512 play-store-512.png
echo "Images générées."
