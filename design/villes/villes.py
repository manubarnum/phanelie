"""Fabrique assets/donnees/villes.json : villes d'Europe de l'outil Heure dorée.

Source : GeoNames (https://www.geonames.org), licence CC BY 4.0. Fichiers à
télécharger et décompresser dans un dossier, sans les verser au dépôt
(800 Mo) :

  https://download.geonames.org/export/dump/cities5000.zip
  https://download.geonames.org/export/dump/admin1CodesASCII.txt
  https://download.geonames.org/export/dump/alternateNamesV2.zip

Puis, depuis la racine du dépôt :

  python3 design/villes/villes.py /chemin/du/dossier

Le script vérifie aussi la table des fuseaux (lib/calcul/fuseaux.dart), jour
par jour, avec la base de Python. Les tests de l'appli relisent le fichier.
"""

import collections
import json
import re
import sys
import unicodedata
from datetime import datetime, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

SEUIL = 5000  # habitants
SEUIL_LOIN = 15000  # Russie et Turquie : grandes villes seulement
LANGUES = ["fr", "en", "de", "nl", "es", "it"]
SORTIE = Path("assets/donnees/villes.json")
FUSEAUX = Path("lib/calcul/fuseaux.dart")

# Langue du nom local, là où l'alphabet est latin. Ailleurs, et dans les pays
# à plusieurs langues non cités, le nom principal de GeoNames.
LOCALE = {
    "AD": "ca", "AL": "sq", "AT": "de", "BA": "bs", "CZ": "cs", "DE": "de",
    "DK": "da", "EE": "et", "ES": "es", "FI": "fi", "FO": "fo", "FR": "fr",
    "GB": "en", "GG": "en", "GI": "en", "HR": "hr", "HU": "hu", "IE": "en",
    "IM": "en", "IS": "is", "IT": "it", "JE": "en", "LI": "de", "LT": "lt",
    "LU": "fr", "LV": "lv", "MC": "fr", "MD": "ro", "ME": "sr", "MT": "mt",
    "NL": "nl", "NO": "no", "PL": "pl", "PT": "pt", "RO": "ro", "RS": "sr",
    "SE": "sv", "SI": "sl", "SK": "sk", "SM": "it", "TR": "tr", "VA": "it",
    "AX": "sv", "XK": "sq",
}  # fmt: skip
PAYS = set(LOCALE) | {"BE", "BG", "BY", "CH", "CY", "GR", "MK", "RU", "SJ", "UA"}
REGIONS = {
    "BE.VLG": "nl", "BE.WAL": "fr", "BE.BRU": "fr",
    **{f"CH.{c}": "fr" for c in ("GE", "VD", "NE", "JU", "VS", "FR")},
    "CH.TI": "it",
}  # fmt: skip


def latin(nom):
    """Signes que les polices de l'appli savent dessiner, sans séparateur."""
    return all(
        (ord(ch) < 0x180 and ch not in "Ŭŭ") or ch in "ȘșȚț’–" for ch in nom
    ) and not re.search(
        r"[|\t;=,_\d]|[’'`]$", nom
    )


def plier(nom):
    sans = unicodedata.normalize("NFD", nom)
    return "".join(ch for ch in sans if not unicodedata.combining(ch)).lower()


def lire_villes(dossier):
    villes = []
    for ligne in open(dossier / "cities5000.txt", encoding="utf-8"):
        c = ligne.rstrip("\n").split("\t")
        pays, sorte, habitants, fuseau = c[8], c[7], int(c[14]), c[17]
        if pays not in PAYS or habitants < SEUIL:
            continue
        # Quartiers, lieux abandonnés, détruits ou historiques.
        if sorte in ("PPLX", "PPLQ", "PPLW", "PPLH", "PPLCH", "PPLA5"):
            continue
        # Arrondissements (« Paris 15 Vaugirard »), City of London.
        if re.search(r"\d", c[1]) or c[0] == "2643741":
            continue
        if pays in ("RU", "TR") and habitants < SEUIL_LOIN:
            continue
        # Russie : la partie européenne.
        if pays == "RU" and not fuseau.startswith("Europe/"):
            continue
        # Erreurs de saisie de GeoNames : fuseau d'un autre continent.
        if not fuseau.startswith(("Europe/", "Atlantic/", "Arctic/")) and pays not in (
            "CY",
            "ES",
        ):
            continue
        villes.append(
            {
                "id": c[0], "nom": c[1] if latin(c[1]) else c[2], "lat": float(c[4]), "lon": float(c[5]),
                "pays": pays, "region": f"{pays}.{c[10]}", "habitants": habitants,
                "fuseau": fuseau,
            }
        )  # fmt: skip
    return villes


def lire_noms(dossier, ids, langues):
    """{id: {langue: [(préféré, nom)]}}, sans les noms anciens ou familiers."""
    noms = collections.defaultdict(lambda: collections.defaultdict(list))
    for ligne in open(dossier / "alternateNamesV2.txt", encoding="utf-8"):
        c = ligne.rstrip("\n").split("\t")
        if c[2] not in langues or c[1] not in ids:
            continue
        if c[6] == "1" or c[7] == "1" or not latin(c[3]):
            continue
        noms[c[1]][c[2]].append((c[4] == "1", c[3].replace("'", "’").strip()))
    return noms


def choisir(candidats, defaut):
    """Le nom préféré, sinon [defaut] s'il est admis, sinon le premier."""
    if not candidats:
        return defaut
    preferes = [n for p, n in candidats if p]
    tous = [n for _, n in candidats]
    if defaut in preferes or (not preferes and defaut in tous):
        return defaut
    return (preferes or tous)[0]


def table_fuseaux():
    texte = FUSEAUX.read_text(encoding="utf-8")
    return {
        m[1]: (int(m[2]), m[3] == "true")
        for m in re.finditer(r"'(\w+/\w+)': Fuseau\((-?\d+), ete: (\w+)\)", texte)
    }


def dernier_dimanche(annee, mois):
    j = datetime(annee, mois, 31, 1, tzinfo=timezone.utc)
    return j - timedelta(days=(j.weekday() + 1) % 7)


def verifier_fuseaux(ids):
    table = table_fuseaux()
    manquants = sorted(set(ids) - set(table))
    if manquants:
        for f in manquants:
            z = ZoneInfo(f)
            h, e = (
                datetime(2027, m, 1, 12, tzinfo=z).utcoffset().total_seconds() // 60
                for m in (1, 7)
            )
            print(f"  '{f}': Fuseau({int(h)}, ete: {str(h != e).lower()}),")
        sys.exit("Fuseaux à ajouter à lib/calcul/fuseaux.dart (ci-dessus).")
    for f, (hiver, ete) in table.items():
        z = ZoneInfo(f)
        jour = datetime(2026, 1, 1, 12, tzinfo=timezone.utc)
        while jour.year < 2032:
            en_ete = (
                dernier_dimanche(jour.year, 3) <= jour < dernier_dimanche(jour.year, 10)
            )
            attendu = hiver + (60 if ete and en_ete else 0)
            vrai = jour.astimezone(z).utcoffset().total_seconds() / 60
            assert vrai == attendu, (f, jour, vrai, attendu)
            jour += timedelta(days=1)


def main():
    dossier = Path(sys.argv[1])
    villes = lire_villes(dossier)
    verifier_fuseaux({v["fuseau"] for v in villes})
    regions = {}
    for ligne in open(dossier / "admin1CodesASCII.txt", encoding="utf-8"):
        c = ligne.rstrip("\n").split("\t")
        regions[c[0]] = (c[1], c[3])
    ids = {v["id"] for v in villes} | {i for _, i in regions.values()}
    noms = lire_noms(dossier, ids, set(LANGUES) | set(LOCALE.values()) | {"nb"})

    for v in villes:
        langue = REGIONS.get(v["region"]) or LOCALE.get(v["pays"])
        if v["pays"] == "CH" and langue is None:
            langue = "de"
        nom_region, id_region = regions.get(v["region"], ("", ""))
        v["nom_region"] = choisir(noms[id_region].get(langue, []), nom_region)
        n = noms[v["id"]]
        principal = v["nom"].replace("'", "’")
        candidats = n.get(langue, []) + (n.get("nb", []) if langue == "no" else [])
        v["nom"] = choisir(candidats, principal)
        v["noms"] = {}
        for l in LANGUES:
            nom = choisir(n.get(l, []), v["nom"])
            if l == langue or nom == v["nom"]:
                continue
            # « Milici » pour « Milići » : la recherche ignore déjà les accents.
            if v["habitants"] < 100000 and plier(nom) == plier(v["nom"]):
                continue
            v["noms"].setdefault(nom, []).append(l)

    # Homonymes d'un pays : la région les départage.
    compte = collections.Counter((v["pays"], v["nom"]) for v in villes)
    villes.sort(key=lambda v: (-v["habitants"], v["nom"]))
    fuseaux = sorted({v["fuseau"] for v in villes})
    lignes = []
    for v in villes:
        region = v["nom_region"] if compte[v["pays"], v["nom"]] > 1 else ""
        autres = ";".join(f"{n}={','.join(l)}" for n, l in v["noms"].items())
        champs = [
            v["nom"], v["pays"], f"{v['lat']:.2f}", f"{v['lon']:.2f}",
            str(fuseaux.index(v["fuseau"])), region, autres,
        ]  # fmt: skip
        lignes.append("|".join(champs).rstrip("|"))
    # Une ville par ligne : les différences restent lisibles dans Git.
    texte = json.dumps(
        {
            "source": "GeoNames (geonames.org), CC BY 4.0, d'après design/villes/villes.py"
            " : villes choisies, noms triés, coordonnées arrondies",
            "format": "nom|pays|latitude|longitude|fuseau|région|nom=langues;…,"
            " de la plus peuplée à la moins peuplée",
            "fuseaux": fuseaux,
            "villes": [],
        },
        ensure_ascii=False,
        indent=0,
    )
    corps = ",\n".join(json.dumps(l, ensure_ascii=False) for l in lignes)
    SORTIE.write_text(texte.replace("[]", f"[\n{corps}\n]") + "\n", encoding="utf-8")
    print(len(villes), "villes,", SORTIE.stat().st_size // 1024, "Ko")
    lettres = {ch for v in villes for n in [v["nom"], *v["noms"]] for ch in n}
    print("Signes :", "".join(sorted(ch for ch in lettres if ord(ch) > 0xFF)))


main()
