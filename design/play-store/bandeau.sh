#!/usr/bin/env bash
# Image de présentation du Play Store (1 024 × 500 px), dans une langue.
# Linux (bash) ; nécessite Chromium et ImageMagick.
# Usage, depuis la racine du dépôt :
#   design/play-store/bandeau.sh en /chemin/bandeau.png
#
# Règles de Google suivies ici : pas de transparence, rien d'important près des
# bords, pas le logo de l'icône, ni « gratuit », ni prix, ni classement.
# Photo : fiche Animaux, Nilesh Shiragave, CC0 (assets/images/LICENCE.md).
set -euo pipefail
cd "$(dirname "$0")/../.."
racine="$(pwd)"
case "$1" in
  fr) slogan="Révéler l’image"; mots="Exposition · Netteté · Lumière" ;;
  en) slogan="Reveal the image"; mots="Exposure · Sharpness · Light" ;;
  *) echo "Langue sans texte : $1" >&2; exit 1 ;;
esac
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
photo="file://$racine/assets/images/photos/fiche-animaux-wp-7416a2af01.jpg"
cat > "$tmp/page.html" <<HTML
<!DOCTYPE html><html lang="$1"><meta charset="utf-8"><style>
@font-face{font-family:F;src:url(file://$racine/assets/fonts/Fraunces.ttf);font-weight:100 900}
@font-face{font-family:C;src:url(file://$racine/assets/fonts/Caveat.ttf);font-weight:400 700}
@font-face{font-family:A;src:url(file://$racine/assets/fonts/AtkinsonHyperlegibleNext.ttf);font-weight:200 800}
*{box-sizing:border-box}
body{margin:0;width:1024px;height:500px;overflow:hidden;position:relative;color:#F2EFE8;
  background:radial-gradient(circle at 70% 50%,#56662b,#3A4519 60%,#2c3513)}
.texte{position:absolute;left:84px;top:0;height:500px;width:380px;display:flex;flex-direction:column;justify-content:center}
h1{font:600 78px/1 F;margin:0}
.slogan{font:600 45px/1.1 C;color:#D9BBD9;margin:14px 0 26px}
.mots{font:500 21px/1.4 A;white-space:nowrap}
/* Tirage en train d'apparaître : papier, puis sépia, puis couleurs. */
.tirage{position:absolute;left:496px;top:88px;width:460px;height:324px;padding:14px;background:#F7F3EC;
  transform:rotate(-4deg);box-shadow:0 18px 40px #0009}
.vue{position:relative;width:100%;height:100%;overflow:hidden;background:#F1E6D6}
.vue div{position:absolute;inset:0;background:url($photo) 50% 45%/112%}
.sepia{filter:sepia(1) contrast(.75) brightness(1.25);mask-image:linear-gradient(100deg,transparent 2%,#000 34%)}
.couleur{mask-image:linear-gradient(100deg,transparent 32%,#000 52%)}
</style><body><div class="texte"><h1>Phanélie</h1><div class="slogan">$slogan</div><div class="mots">$mots</div></div>
<div class="tirage"><div class="vue"><div class="sepia"></div><div class="couleur"></div></div></div></body></html>
HTML
chromium --headless --disable-gpu --hide-scrollbars --allow-file-access-from-files \
  --window-size=1024,500 --screenshot="$tmp/rendu.png" "file://$tmp/page.html" >/dev/null 2>&1
convert "$tmp/rendu.png" -alpha off -strip "PNG24:$2"
