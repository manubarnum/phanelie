"""Calcule les 32 images du défi photo « Nature morte » : quatre mises au
point (citron, entre les deux, tasse, jardin) et huit ouvertures, de f/1.4 à
f/16. Blender (moteur Cycles) y calcule le vrai flou optique ; l'appli affiche
l'image du réglage.

À lancer à la main. Fichiers utilisés, auteurs et licence : SOURCES.md. Ni eux
ni les images intermédiaires n'entrent dans le dépôt : <dossier> est ailleurs.

  python3 design/scenes/nature_morte.py telecharger <dossier>
  blender -b --python design/scenes/nature_morte.py -- decouper <dossier>
  blender -b --python design/scenes/nature_morte.py -- calculer <dossier>
  blender -b --python design/scenes/nature_morte.py -- mesurer <dossier>

`telecharger` prend environ 760 Mo, et `decouper` plus de 8 Go de mémoire.
`calculer` écrit `<dossier>/serie/<point>-<ouverture>.png` et passe les images
déjà faites : compter 3 min 30 par image avec deux cœurs, sans carte graphique.
`mesurer` compare le flou de Blender à la formule de l'appli.

Pour un essai rapide : `telecharger --modeles 1k --vue 2k`, puis `calculer
--largeur 360 --echantillons 16 --point citron --ouverture 15`.

Les images de l'appli (`assets/images/scenes/nature-morte/`) sont ces PNG en
WebP, qualité 85 : `cwebp -q 85 citron-06.png -o citron-06.webp`.
"""

import argparse
import json
import math
import os
import sys
import time
import urllib.request
from pathlib import Path

MODELES = ["lemon", "food_lime_01", "tea_set_01", "wooden_picnic_table"]
JARDIN = "symmetrical_garden_02"

# Appareil : 50 mm, plein format (en m), posé derrière la table.
FOCALE = 0.05
CAPTEUR = 0.036
RECUL = 0.655
HAUTEUR = 0.2  # au-dessus de la table
INCLINAISON = -10  # degrés

# Partie du jardin à 360° vue par l'appareil, en part de la photo : centre et
# largeur, puis bas et haut. Elle seule est gardée en 16K ; la photo entière,
# en 2K, éclaire la scène.
VUE_CENTRE = 0.47
VUE_LARGEUR = 0.16
VUE_BAS, VUE_HAUT = 0.36, 0.64

# Rendu des couleurs.
EXPOSITION = 1.9
CONTRASTE = "AgX - High Contrast"

# Index d'ouverture de l'appli (tiers d'IL) : f/1.4 à f/16, par IL entier.
OUVERTURES = [0, 3, 6, 9, 12, 15, 18, 21]


def nombre_ouverture(index):
    """Nombre exact : √2 par IL, f/1.4 à l'index 0."""
    return 2 ** ((index + 3) / 6)


# ── Téléchargement ──


def lire(adresse):
    requete = urllib.request.Request(adresse, headers={"User-Agent": "telechargement-scene/1.0"})
    with urllib.request.urlopen(requete, timeout=120) as reponse:
        return reponse.read()


def enregistrer(adresse, chemin):
    if chemin.exists():
        return
    chemin.parent.mkdir(parents=True, exist_ok=True)
    chemin.write_bytes(lire(adresse))
    print(chemin)


def telecharger(dossier, options):
    def fichiers(nom):
        return json.loads(lire(f"https://api.polyhaven.com/files/{nom}"))

    for nom in MODELES:
        modele = fichiers(nom)["blend"][options.modeles]["blend"]
        base = (dossier / nom).resolve()
        enregistrer(modele["url"], base / f"{nom}.blend")
        for relatif, texture in modele.get("include", {}).items():
            chemin = (base / relatif).resolve()
            # Le chemin vient du site : il ne doit pas sortir du dossier.
            if not chemin.is_relative_to(base):
                raise ValueError(f"chemin refusé : {relatif}")
            enregistrer(texture["url"], chemin)
    jardin = fichiers(JARDIN)["hdri"]
    enregistrer(jardin["2k"]["hdr"]["url"], dossier / "jardin_lumiere.hdr")
    enregistrer(jardin[options.vue]["hdr"]["url"], dossier / "jardin_entier.hdr")


# ── Partie visible du jardin ──


def decouper(dossier, options):
    import bpy
    import numpy as np

    entier = bpy.data.images.load(str(dossier / "jardin_entier.hdr"))
    largeur, hauteur = entier.size
    pixels = np.empty(largeur * hauteur * 4, np.float32)
    entier.pixels.foreach_get(pixels)
    pixels = pixels.reshape(hauteur, largeur, 4)
    x0 = int(largeur * (VUE_CENTRE - VUE_LARGEUR / 2))
    x1 = int(largeur * (VUE_CENTRE + VUE_LARGEUR / 2))
    # Blender range les lignes de bas en haut.
    y0, y1 = int(hauteur * VUE_BAS), int(hauteur * VUE_HAUT)
    vue = pixels[y0:y1, x0:x1].copy()
    # `is_data` : valeurs enregistrées telles quelles. Sans lui, Blender 4.5
    # leur applique la courbe sRGB, et le jardin paraît délavé.
    image = bpy.data.images.new("vue", x1 - x0, y1 - y0, float_buffer=True, is_data=True)
    image.pixels.foreach_set(vue.ravel())
    image.filepath_raw = str(dossier / "jardin_vu.exr")
    image.file_format = "OPEN_EXR"
    image.save()
    print("vue du jardin :", x1 - x0, "×", y1 - y0, "px")


# ── Scène ──


def monter_scene(dossier):
    """Monte la scène ; renvoie l'appareil et la distance de chaque sujet."""
    import bpy
    from mathutils import Matrix, Vector
    from mathutils.bvhtree import BVHTree

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    objets = scene.collection.objects

    def actualiser():
        bpy.context.view_layer.update()

    def charger(fichier, noms):
        chemin = str(dossier / fichier / f"{fichier}.blend")
        with bpy.data.libraries.load(chemin, link=False) as (source, cible):
            cible.objects = [n for n in source.objects if n in noms]
        for o in cible.objects:
            objets.link(o)
            o.parent = None
        actualiser()
        par_nom = {o.name: o for o in cible.objects}
        return [par_nom[n] for n in noms]

    def bornes(o):
        actualiser()
        points = [o.matrix_world @ s.co for s in o.data.vertices]
        return (
            Vector([min(p[i] for p in points) for i in range(3)]),
            Vector([max(p[i] for p in points) for i in range(3)]),
        )

    def poser(o, x, y, z, rotation=None):
        """Pose l'objet : centre en (x, y), bas en z ; angles en degrés."""
        if rotation:
            rx, ry, rz = (math.radians(a) for a in rotation)
            o.matrix_world = (
                Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X")
            )
        bas, haut = bornes(o)
        o.matrix_world = (
            Matrix.Translation((x - (bas.x + haut.x) / 2, y - (bas.y + haut.y) / 2, z - bas.z)) @ o.matrix_world
        )
        actualiser()

    def toucher(o, depart, direction):
        """Premier point de l'objet rencontré depuis `depart`, ou None."""
        arbre = BVHTree.FromObject(o, bpy.context.evaluated_depsgraph_get())
        inverse = o.matrix_world.inverted()
        point = arbre.ray_cast(
            inverse @ Vector(depart), (inverse.to_3x3() @ Vector(direction)).normalized()
        )[0]
        return o.matrix_world @ point if point else None

    # La table, puis ce qui est posé dessus.
    [table] = charger("wooden_picnic_table", ["wooden_picnic_table"])
    _, haut = bornes(table)
    table.matrix_world = Matrix.Translation((0.03, 0.62 - haut.y, 0)) @ table.matrix_world
    actualiser()

    def dessus(x, y):
        """Hauteur de la table autour de (x, y) : une rainure ne compte pas."""
        touches = [toucher(table, (x + dx, y + dy, 2), (0, 0, -1)) for dx in (-0.02, 0, 0.02) for dy in (-0.02, 0, 0.02)]
        return max(p.z for p in touches if p)

    plateau = dessus(0, 0)
    [citron] = charger("lemon", ["lemon"])
    poser(citron, 0.045, 0, dessus(0.045, 0) - 0.0005, (92, 0, 62))
    [citron_vert] = charger("food_lime_01", ["food_lime_01"])
    poser(citron_vert, 0.125, 0.075, dessus(0.125, 0.075) - 0.0005, (78, 0, -35))

    tasse, soucoupe = charger("tea_set_01", ["tea_set_01_cup_small_01", "tea_set_01_saucer_circular_04"])
    tx, ty = -0.085, 0.10
    poser(soucoupe, tx, ty, dessus(tx, ty))
    fond = toucher(soucoupe, (tx, ty, 2), (0, 0, -1)).z
    tasse.matrix_world = Matrix.Rotation(math.radians(60), 4, "Z") @ tasse.matrix_world
    actualiser()
    # L'anse décentre la tasse : on la centre sur son pied.
    points = [tasse.matrix_world @ s.co for s in tasse.data.vertices]
    bas = min(p.z for p in points)
    pied = [p for p in points if p.z < bas + 0.003]
    px = (min(p.x for p in pied) + max(p.x for p in pied)) / 2
    py = (min(p.y for p in pied) + max(p.y for p in pied)) / 2
    tasse.matrix_world = Matrix.Translation((tx - px, ty - py, fond - bas)) @ tasse.matrix_world
    bas_tasse, haut_tasse = bornes(tasse)

    # Le thé : un disque au ras de la paroi.
    niveau = bas_tasse.z + (haut_tasse.z - bas_tasse.z) * 0.78
    cotes = 96
    bord = []
    for i in range(cotes):
        a = 2 * math.pi * i / cotes
        vers = Vector((math.cos(a), math.sin(a), 0))
        p = toucher(tasse, (tx, ty, niveau), vers)
        bord.append(tuple(p + vers * 0.0006) if p else (tx + 0.03 * vers.x, ty + 0.03 * vers.y, niveau))
    maille = bpy.data.meshes.new("the")
    maille.from_pydata(
        [(tx, ty, niveau)] + bord, [], [(0, 1 + i, 1 + (i + 1) % cotes) for i in range(cotes)]
    )
    matiere = bpy.data.materials.new("the")
    matiere.use_nodes = True
    surface = matiere.node_tree.nodes["Principled BSDF"]
    surface.inputs["Base Color"].default_value = (0.11, 0.028, 0.006, 1)
    surface.inputs["Roughness"].default_value = 0.03
    maille.materials.append(matiere)
    objets.link(bpy.data.objects.new("the", maille))

    # Le bois, plus sombre et moins luisant ; le citron, plus jaune.
    regler_matiere(table, teinte=0.5, saturation=1.12, valeur=0.66, relief=0.55, reflet=0.2)
    regler_matiere(citron, teinte=0.514, saturation=1.15, valeur=1.4)
    regler_jardin(scene, dossier)

    appareil = bpy.data.cameras.new("appareil")
    appareil.lens = FOCALE * 1000
    appareil.sensor_width = CAPTEUR * 1000
    appareil.clip_start = 0.01
    appareil.dof.use_dof = True
    support = bpy.data.objects.new("appareil", appareil)
    objets.link(support)
    scene.camera = support
    support.location = (0, -RECUL, plateau + HAUTEUR)
    pente = math.radians(INCLINAISON)
    axe = Vector((0, math.cos(pente), math.sin(pente)))
    support.rotation_euler = axe.to_track_quat("-Z", "Y").to_euler()
    actualiser()

    def distance(o, cible):
        """Distance, dans l'axe de l'appareil, du point de l'objet visé."""
        return (toucher(o, support.location, Vector(cible) - support.location) - support.location).dot(axe)

    distances = {
        "citron": distance(citron, (0.035, 0, plateau + 0.038)),
        "tasse": distance(tasse, (tx, ty, (bas_tasse.z + haut_tasse.z) / 2 + 0.012)),
        "jardin": 1e5,
    }
    # `distanceMm` de lib/calcul/scenes_3d.dart : 642,7 et 719,5 mm.
    for sujet in ("citron", "tasse"):
        print(f"distance {sujet} : {distances[sujet] * 1000:.1f} mm")
    return appareil, distances


def regler_matiere(objet, teinte, saturation, valeur, relief=None, reflet=None):
    for place in objet.material_slots:
        noeuds = place.material.node_tree.nodes
        liens = place.material.node_tree.links
        surface = next((n for n in noeuds if n.type == "BSDF_PRINCIPLED"), None)
        if not surface:
            continue
        couleur = surface.inputs["Base Color"]
        if couleur.links:
            source = couleur.links[0].from_socket
            reglage = noeuds.new("ShaderNodeHueSaturation")
            reglage.inputs["Hue"].default_value = teinte
            reglage.inputs["Saturation"].default_value = saturation
            reglage.inputs["Value"].default_value = valeur
            liens.new(source, reglage.inputs["Color"])
            liens.new(reglage.outputs[0], couleur)
        for n in noeuds:
            if n.type == "NORMAL_MAP" and relief is not None:
                n.inputs["Strength"].default_value = relief
        if reflet is not None:
            surface.inputs["Specular IOR Level"].default_value = reflet


def regler_jardin(scene, dossier):
    """La photo à 360° en 2K éclaire ; l'appareil voit sa partie en 16K."""
    import bpy

    monde = bpy.data.worlds.new("jardin")
    scene.world = monde
    monde.use_nodes = True
    noeuds, liens = monde.node_tree.nodes, monde.node_tree.links

    direction = noeuds.new("ShaderNodeTexCoord").outputs["Generated"]
    tourner = noeuds.new("ShaderNodeMapping")
    tourner.inputs["Rotation"].default_value = (0, 0, (0.5 - VUE_CENTRE) * 2 * math.pi - math.pi / 2)
    entier = noeuds.new("ShaderNodeTexEnvironment")
    entier.image = bpy.data.images.load(str(dossier / "jardin_lumiere.hdr"))
    lumiere = noeuds["Background"]
    liens.new(direction, tourner.inputs[0])
    liens.new(tourner.outputs[0], entier.inputs[0])
    liens.new(entier.outputs[0], lumiere.inputs[0])

    def calcul(operation, *valeurs):
        n = noeuds.new("ShaderNodeMath")
        n.operation = operation
        for i, v in enumerate(valeurs):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                liens.new(v, n.inputs[i])
        return n.outputs[0]

    # Direction regardée → place dans la partie découpée, de 0 à 1.
    xyz = noeuds.new("ShaderNodeSeparateXYZ")
    liens.new(direction, xyz.inputs[0])
    x, y, z = xyz.outputs
    tour = calcul("DIVIDE", calcul("SUBTRACT", math.pi / 2, calcul("ARCTAN2", y, x)), 2 * math.pi)
    u = calcul("ADD", calcul("DIVIDE", tour, VUE_LARGEUR), 0.5)
    elevation = calcul("ADD", calcul("DIVIDE", calcul("ARCSINE", z), math.pi), 0.5)
    v = calcul("DIVIDE", calcul("SUBTRACT", elevation, VUE_BAS), VUE_HAUT - VUE_BAS)
    place = noeuds.new("ShaderNodeCombineXYZ")
    liens.new(u, place.inputs[0])
    liens.new(v, place.inputs[1])
    vue = noeuds.new("ShaderNodeTexImage")
    vue.image = bpy.data.images.load(str(dossier / "jardin_vu.exr"))
    vue.image.colorspace_settings.name = "Linear Rec.709"
    vue.interpolation = "Cubic"
    vue.extension = "EXTEND"
    liens.new(place.outputs[0], vue.inputs[0])
    fond = noeuds.new("ShaderNodeBackground")
    liens.new(vue.outputs[0], fond.inputs[0])

    choix = noeuds.new("ShaderNodeMixShader")
    liens.new(noeuds.new("ShaderNodeLightPath").outputs["Is Camera Ray"], choix.inputs[0])
    liens.new(lumiere.outputs[0], choix.inputs[1])
    liens.new(fond.outputs[0], choix.inputs[2])
    sortie = next(n for n in noeuds if n.type == "OUTPUT_WORLD")
    liens.new(choix.outputs[0], sortie.inputs[0])


def mettre_au_point(appareil, distance, ouverture):
    """Point à `distance` (m), au nombre d'ouverture exact.

    Cycles garde le capteur à la distance focale, sans l'éloigner pour la mise
    au point : son flou serait trop faible, de 8 % à 64 cm. D'où la correction.
    """
    appareil.dof.focus_distance = distance
    appareil.dof.aperture_fstop = ouverture * (distance - FOCALE) / distance


def calculer(dossier, options):
    import bpy

    appareil, distances = monter_scene(dossier)
    # Là où le citron et la tasse sont aussi flous l'un que l'autre.
    distances["entre"] = 2 / (1 / distances["citron"] + 1 / distances["tasse"])
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = options.echantillons
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 8
    scene.cycles.sample_clamp_indirect = 8
    scene.render.resolution_x = options.largeur
    scene.render.resolution_y = options.largeur * 2 // 3
    scene.render.use_persistent_data = True
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = CONTRASTE
    scene.view_settings.exposure = EXPOSITION
    for sujet, distance in distances.items():
        for index in OUVERTURES:
            image = dossier / "serie" / f"{sujet}-{index:02d}.png"
            if image.exists() or options.point not in (None, sujet) or options.ouverture not in (None, index):
                continue
            mettre_au_point(appareil, distance, nombre_ouverture(index))
            # Nom provisoire : une image interrompue sera refaite.
            provisoire = image.with_suffix(".part.png")
            scene.render.filepath = str(provisoire)
            debut = time.time()
            bpy.ops.render.render(write_still=True)
            os.replace(provisoire, image)
            print(image.name, round(time.time() - debut), "s", flush=True)


# ── Contrôle du flou ──


def mesurer(dossier, options):
    """Mesure la tache d'un point lumineux, et la compare à `tacheFlouMm`."""
    import bpy
    import numpy as np

    largeur, hauteur = 1440, 960
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    objets = scene.collection.objects
    matiere = bpy.data.materials.new("lumiere")
    matiere.use_nodes = True
    noeuds = matiere.node_tree.nodes
    emission = noeuds.new("ShaderNodeEmission")
    emission.inputs[1].default_value = 2000
    sortie = next(n for n in noeuds if n.type == "OUTPUT_MATERIAL")
    matiere.node_tree.links.new(emission.outputs[0], sortie.inputs[0])
    appareil = bpy.data.cameras.new("appareil")
    appareil.lens = FOCALE * 1000
    appareil.sensor_width = CAPTEUR * 1000
    appareil.clip_end = 1e6
    appareil.dof.use_dof = True
    support = bpy.data.objects.new("appareil", appareil)
    objets.link(support)
    scene.camera = support
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 1500
    scene.cycles.use_denoising = False
    scene.cycles.pixel_filter_type = "BOX"
    scene.render.resolution_x, scene.render.resolution_y = largeur, hauteur
    scene.render.image_settings.file_format = "OPEN_EXR"
    chemin = str(dossier / "mesure.exr")

    # Point et plan (m), index d'ouverture.
    for point, plan, index in [(0.6427, 50, 3), (0.6427, 0.7195, 0), (0.7195, 50, 6)]:
        for o in [o for o in objets if o.type == "MESH"]:
            bpy.data.objects.remove(o)
        rayon = plan * CAPTEUR / FOCALE / largeur  # un pixel
        bpy.ops.mesh.primitive_uv_sphere_add(radius=rayon, location=(0, 0, -plan))
        bpy.context.object.data.materials.append(matiere)
        n = nombre_ouverture(index)
        mettre_au_point(appareil, point, n)
        scene.render.filepath = chemin
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(chemin)
        a = np.array(image.pixels[:]).reshape(hauteur, largeur, 4)[..., 0]
        bpy.data.images.remove(image)
        # Diamètre du disque de même variance, sans celle du pixel et de la
        # sphère.
        y, x = np.mgrid[0:hauteur, 0:largeur]
        total = a.sum()
        mx, my = (a * x).sum() / total, (a * y).sum() / total
        variance = (a * ((x - mx) ** 2 + (y - my) ** 2)).sum() / total - 1 / 6 - 0.5
        mesure = 2 * math.sqrt(2 * variance)
        attendu = FOCALE**2 / (n * (point - FOCALE)) * abs(1 - point / plan) / CAPTEUR * largeur
        print(
            f"point {point * 1000:.1f} mm, plan {plan * 1000:.1f} mm, f/{n:.2f} : {mesure:.1f} px, "
            f"attendu {attendu:.1f} px ({(mesure / attendu - 1) * 100:+.1f} %)"
        )
    os.remove(chemin)


def main():
    # Sous Blender, les options du script suivent « -- ».
    arguments = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    lecteur = argparse.ArgumentParser(
        prog="nature_morte.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    etapes = {"telecharger": telecharger, "decouper": decouper, "calculer": calculer, "mesurer": mesurer}
    lecteur.add_argument("etape", choices=etapes)
    lecteur.add_argument("dossier", type=Path)
    lecteur.add_argument("--modeles", default="4k", help="définition des textures")
    lecteur.add_argument("--vue", default="16k", help="définition du jardin")
    lecteur.add_argument("--largeur", type=int, default=1440, help="en px")
    lecteur.add_argument("--echantillons", type=int, default=110, help="par pixel")
    lecteur.add_argument("--point", choices=["citron", "entre", "tasse", "jardin"], help="ce point seulement")
    lecteur.add_argument("--ouverture", type=int, choices=OUVERTURES, help="cet index seulement")
    options = lecteur.parse_args(arguments)
    # Chemin absolu : Blender résout les siens à sa façon.
    etapes[options.etape](options.dossier.resolve(), options)


if __name__ == "__main__":
    main()
