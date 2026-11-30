"""Pack d'ennemis Craftpix (dossier ennemies/) -> planches au format de Scripts/ennemi.gd : 4 COLONNES = directions (bas, haut, gauche, droite), lignes = images de marche.
  - 3 plantes carnivores (Plant1..3, pixel art 64x64, 6 images) -> Assets/Ennemis/plante_<rouge|bleue|violette>.png (le pack range les directions en LIGNES : on transpose)
  - 3 gobelins (mâle, femelle, chef ; images vectorielles 480x480) -> Assets/Ennemis/<gobelin|gobeline|chef_gobelin>.png : 4 images de marche par direction,
    cases de 96 px (3x la taille jeu), personnage recadré sur l'ensemble de ses images (pieds alignés en bas), affiché à l'échelle 1/3 en filtre linéaire.
Licence Craftpix : usage dans un jeu autorisé, pas de redistribution des fichiers seuls (dépôt privé)."""
import os
from PIL import Image

RACINE = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(RACINE, "ennemies")
SORTIE = os.path.join(RACINE, "Assets", "Ennemis")
os.makedirs(SORTIE, exist_ok=True)

PLANTES = {"plante_rouge": "Plant1", "plante_bleue": "Plant2", "plante_violette": "Plant3"}
GOBELINS = {"gobelin": ("Male Goblin", 22), "gobeline": ("Female Goblin", 22), "chef_gobelin": ("Chief Goblin", 28)}   # (dossier, hauteur en px jeu)
VUES = ["Front", "Back", "Left", "Right"]        # bas, haut, gauche, droite
IMAGES = [0, 5, 10, 15]                           # 4 images sur les 20 de la marche
CASE = 128


def plantes():
    for nom, p in PLANTES.items():
        im = Image.open(os.path.join(SRC, "Tiled_files", p + "_Walk_full.png")).convert("RGBA")
        sortie = Image.new("RGBA", (4 * 64, 6 * 64), (0, 0, 0, 0))
        for d in range(4):          # ligne d du pack = direction ; colonne = image
            for f in range(6):
                sortie.alpha_composite(im.crop((f * 64, d * 64, f * 64 + 64, d * 64 + 64)), (d * 64, f * 64))
        sortie.save(os.path.join(SORTIE, nom + ".png"))
        print(nom)


ATTAQUE = [0, 3, 6, 9]      # images de l'attaque (sur 10) : lignes 4-7 (une par direction)
TOUCHE = [2, 6]             # images « touché » (sur 10) : lignes 8-9 (colonne = direction)
MORT = [0, 3, 6, 9]         # images de la mort (sur 10, sans direction : même séquence dans les 4 colonnes) : lignes 10-13
LIGNES = 14


def gobelins():
    """Planche : lignes 0-3 marche, 4-7 attaque (par direction), 8-9 touché, 10-13 mort. Même échelle que la marche."""
    def charger(dossier, vue, action, i):
        return Image.open(os.path.join(SRC, dossier, "PNG", "PNG Sequences", ("%s - %s" % (vue, action)) if vue else action, ("%s - %s_%03d.png" % (vue, action, i)) if vue else ("%s_%03d.png" % (action, i)))).convert("RGBA")
    for nom, (dossier, hauteur) in GOBELINS.items():
        marche = {(v, i): charger(dossier, v, "Walking", i) for v in VUES for i in IMAGES}
        attaque = {(v, i): charger(dossier, v, "Attacking", i) for v in VUES for i in ATTAQUE}
        touche = {(v, i): charger(dossier, v, "Hurt", i) for v in VUES for i in TOUCHE}
        mort = {i: charger(dossier, None, "Dying", i) for i in MORT}
        bm = [c.getbbox() for c in marche.values()]
        x0, y0 = min(b[0] for b in bm), min(b[1] for b in bm)
        x1, y1 = max(b[2] for b in bm), max(b[3] for b in bm)
        e = hauteur * 3 / (y1 - y0)                 # échelle fixée par la MARCHE (inchangée)
        toutes = list(marche.values()) + list(attaque.values()) + list(touche.values()) + list(mort.values())
        bt = [c.getbbox() for c in toutes]
        X0, X1 = min(b[0] for b in bt), max(b[2] for b in bt)
        Y0 = min(b[1] for b in bt)
        Y1 = y1                                      # les pieds restent alignés sur ceux de la marche
        largeur = (X1 - X0) * e
        sortie = Image.new("RGBA", (4 * CASE, LIGNES * CASE), (0, 0, 0, 0))
        def poser(c, d, r):
            c = c.crop((X0, Y0, X1, Y1))
            c = c.resize((max(1, round(c.width * e)), max(1, round(c.height * e))), Image.LANCZOS)
            sortie.alpha_composite(c, (d * CASE + (CASE - c.width) // 2, r * CASE + CASE - 8 - c.height))
        for d, v in enumerate(VUES):
            for r, i in enumerate(IMAGES): poser(marche[(v, i)], d, r)
            for r, i in enumerate(ATTAQUE): poser(attaque[(v, i)], d, 4 + r)
            for r, i in enumerate(TOUCHE): poser(touche[(v, i)], d, 8 + r)
            for r, i in enumerate(MORT): poser(mort[i], d, 10 + r)
        sortie.save(os.path.join(SORTIE, nom + ".png"))
        print(nom, sortie.size, "largeur utile", round(largeur))


if __name__ == "__main__":
    plantes()
    gobelins()
