#!/usr/bin/env python3
"""Fabrique assets/fonts/PhanelieSymboles.ttf : les signes absents des quatre
polices de l'appli, tirés de Noto Sans Math (Google Fonts, licence OFL).

Sans elle, la version web demanderait ces signes à Google. À relancer quand un
texte emploie un nouveau signe (le test `signes_polices_test.dart` le dit).

Usage, depuis la racine du dépôt, avec fonttools (pip install fonttools) :
  python3 design/polices/symboles.py NotoSansMath-Regular.ttf
"""

import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import Glyph

NOM = "Phanelie Symboles"
SORTIE = "assets/fonts/PhanelieSymboles.ttf"
SIGNES = [0x2033, 0x2192, 0x2194]  # ″ → ↔
# Signes invisibles et leur largeur, en millièmes. Noto Sans Math n'a pas le
# second, et son espace fine est si étroite que « 1 600 » se lirait « 1600 ».
BLANCS = {0x202F: 166, 0x2060: 0}

police = TTFont(sys.argv[1])
options = subset.Options()
options.layout_features = []
options.hinting = False
options.drop_tables += ["MATH", "GDEF", "GPOS", "GSUB"]
decoupe = subset.Subsetter(options)
decoupe.populate(unicodes=SIGNES)
decoupe.subset(police)

for code, largeur in BLANCS.items():
    nom = f"uni{code:04X}"
    police.setGlyphOrder(police.getGlyphOrder() + [nom])
    police["glyf"][nom] = Glyph()
    police["hmtx"][nom] = (largeur, 0)
    for table in police["cmap"].tables:
        if table.isUnicode():
            table.cmap[code] = nom

# Hauteurs de la police des textes : une ligne ne grandit pas quand elle
# contient l'un de ces signes.
textes = TTFont("assets/fonts/AtkinsonHyperlegibleNext.ttf")
assert textes["head"].unitsPerEm == police["head"].unitsPerEm
for champ in ("ascent", "descent", "lineGap"):
    setattr(police["hhea"], champ, getattr(textes["hhea"], champ))
for champ in ("sTypoAscender", "sTypoDescender", "sTypoLineGap", "usWinAscent", "usWinDescent"):
    setattr(police["OS/2"], champ, getattr(textes["OS/2"], champ))

for n in list(police["name"].names):
    if n.nameID in (1, 4, 16):
        police["name"].setName(NOM, n.nameID, n.platformID, n.platEncID, n.langID)
    elif n.nameID in (3, 6):
        police["name"].setName(NOM.replace(" ", ""), n.nameID, n.platformID, n.platEncID, n.langID)

police.save(SORTIE)
print(f"{SORTIE} : {', '.join(f'U+{c:04X}' for c in sorted(police.getBestCmap()))}")
