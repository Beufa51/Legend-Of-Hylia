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
CASE = 96


def plantes():
    for nom, p in PLANTES.items():
        im = Image.open(os.path.join(SRC, "Tiled_files", p + "_Walk_full.png")).convert("RGBA")
        sortie = Image.new("RGBA", (4 * 64, 6 * 64), (0, 0, 0, 0))
        for d in range(4):          # ligne d du pack = direction ; colonne = image
            for f in range(6):
                sortie.alpha_composite(im.crop((f * 64, d * 64, f * 64 + 64, d * 64 + 64)), (d * 64, f * 64))
        sortie.save(os.path.join(SORTIE, nom + ".png"))
        print(nom)


def gobelins():
    for nom, (dossier, hauteur) in GOBELINS.items():
        cadres = {}
        for v in VUES:
            for i in IMAGES:
                chemin = os.path.join(SRC, dossier, "PNG", "PNG Sequences", "%s - Walking" % v, "%s - Walking_%03d.png" % (v, i))
                cadres[(v, i)] = Image.open(chemin).convert("RGBA")
        boites = [c.getbbox() for c in cadres.values()]
        x0, y0 = min(b[0] for b in boites), min(b[1] for b in boites)
        x1, y1 = max(b[2] for b in boites), max(b[3] for b in boites)
        e = hauteur * 3 / (y1 - y0)
        sortie = Image.new("RGBA", (4 * CASE, 4 * CASE), (0, 0, 0, 0))
        for d, v in enumerate(VUES):
            for r, i in enumerate(IMAGES):
                c = cadres[(v, i)].crop((x0, y0, x1, y1))
                c = c.resize((max(1, round(c.width * e)), max(1, round(c.height * e))), Image.LANCZOS)
                sortie.alpha_composite(c, (d * CASE + (CASE - c.width) // 2, r * CASE + CASE - 8 - c.height))
        sortie.save(os.path.join(SORTIE, nom + ".png"))
        print(nom, sortie.size)


if __name__ == "__main__":
    plantes()
    gobelins()
