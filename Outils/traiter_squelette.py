"""Squelette (pack FREE Skeleton Asset Pack, Micaelle Britto ; usage commercial OK, crédit apprécié) -> Assets/Ennemis/squelette.png
au format de Scripts/ennemi.gd : 4 colonnes = directions (bas, haut, gauche, droite), cases de 64 px, 14 lignes :
0-3 marche, 4-7 attaque, 8-9 touché, 10-13 mort. Le pack n'a que 3 vues (face, dos, 3/4 vers la droite) : la gauche est la droite retournée.
Il n'a ni « touché » ni « mort » : le touché = l'image de repos secouée, la mort = le squelette qui s'affaisse."""
import os
from PIL import Image, ImageOps

RACINE = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(RACINE, "ennemies", "FREE_Skeleton_Asset_Pack_v1.0-Micaelle_Britto")
SORTIE = os.path.join(RACINE, "Assets", "Ennemis")
CASE = 64
VUES = {"bas": "F", "haut": "B", "droite": "34F"}   # le pack nomme le dos « Back » pour la course seulement


def image(dossier, nom, vue, i):
    fichier = "%s_%s.png" % (nom, "Back" if (nom == "Run" and vue == "B") else vue)
    planche = Image.open(os.path.join(SRC, dossier, fichier)).convert("RGBA")
    return planche.crop((i * CASE, 0, i * CASE + CASE, CASE))


def vue(direction, dossier, nom, i):
    if direction == "gauche":
        return ImageOps.mirror(image(dossier, nom, VUES["droite"], i))
    return image(dossier, nom, VUES[direction], i)


def decaler(c, dx, dy):
    r = Image.new("RGBA", c.size, (0, 0, 0, 0))
    r.alpha_composite(c, (dx, dy))
    return r


def affaisser(c, k):
    """Écrase l'image vers le bas (les pieds restent au sol) : k = 1 entière, 0 = plate."""
    b = c.getbbox()
    if b is None:
        return c
    morceau = c.crop(b)
    h = max(1, round(morceau.height * k))
    morceau = morceau.resize((morceau.width + round((1 - k) * 4), h), Image.NEAREST)
    r = Image.new("RGBA", c.size, (0, 0, 0, 0))
    r.alpha_composite(morceau, (b[0] - round((1 - k) * 2), b[3] - h))
    return r


def main():
    os.makedirs(SORTIE, exist_ok=True)
    ordre = ["bas", "haut", "gauche", "droite"]
    sortie = Image.new("RGBA", (4 * CASE, 14 * CASE), (0, 0, 0, 0))
    for col, d in enumerate(ordre):
        for r in range(4):
            sortie.alpha_composite(vue(d, "Run", "Run", r), (col * CASE, r * CASE))
            sortie.alpha_composite(vue(d, "Attack_Sword", "Attack_Sword", r), (col * CASE, (4 + r) * CASE))
        repos = vue(d, "Idle", "Idle", 0)
        sortie.alpha_composite(decaler(repos, 2 if d != "gauche" else -2, -1), (col * CASE, 8 * CASE))
        sortie.alpha_composite(decaler(repos, -2 if d != "gauche" else 2, 0), (col * CASE, 9 * CASE))
        base = vue("bas", "Idle", "Idle", 0)
        for r, k in enumerate([0.85, 0.6, 0.35, 0.15]):
            sortie.alpha_composite(affaisser(base, k), (col * CASE, (10 + r) * CASE))
    sortie.save(os.path.join(SORTIE, "squelette.png"))
    print("squelette.png", sortie.size)


main()
