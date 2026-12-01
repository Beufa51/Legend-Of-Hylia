"""POULES à partir des planches Chicken_Sprite_Sheet*.png (Assets/PNG : 4 colonnes x 4 lignes de 32 px, la poule regarde à GAUCHE).
Sortie : Assets/HD/animal_poule_<blanche|rousse|brune|noire>.png = 6 images côte à côte (marche x4, repos, pique), retournées pour regarder à DROITE
(comme toutes les planches d'animaux : Scripts/animal.gd retourne l'image quand l'animal va à gauche). Image ramenée à l'échelle HD du village (x1,3).
Lancer : python3 Outils/preparer_poules.py"""
import os
from PIL import Image

RACINE = os.path.join(os.path.dirname(__file__), "..")
VARIANTES = {"blanche": "Chicken_Sprite_Sheet.png", "rousse": "Chicken_Sprite_Sheet_Light_Brown.png",
             "brune": "Chicken_Sprite_Sheet_Dark_Brown.png", "noire": "Chicken_Sprite_Sheet_Black.png"}
IMAGES = [(0, 0), (0, 1), (0, 2), (0, 3), (2, 0), (1, 2)]   # (ligne, colonne) : 4 images de marche, repos debout, picore (tête basse)
K = 1.3

for nom, fichier in VARIANTES.items():
    src = Image.open(os.path.join(RACINE, "Assets", "PNG", fichier)).convert("RGBA")
    cellules = []
    for r, c in IMAGES:
        f = src.crop((c * 32, r * 32, c * 32 + 32, r * 32 + 31)).transpose(Image.FLIP_LEFT_RIGHT)
        cellules.append(f.resize((round(32 * K), round(31 * K)), Image.LANCZOS))
    w, h = cellules[0].size
    planche = Image.new("RGBA", (w * len(cellules), h))
    for i, c in enumerate(cellules):
        planche.paste(c, (i * w, 0))
    planche.save(os.path.join(RACINE, "Assets", "HD", "animal_poule_%s.png" % nom))
    print("écrit : animal_poule_%s.png" % nom, planche.size)
