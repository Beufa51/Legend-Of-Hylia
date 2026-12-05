#!/usr/bin/env python3
"""Pack « Pixel_16_interiors_v2_free » (16 px) : découpe les meubles -> Assets/HD/v_p16_<nom>.png (x3 sans lissage, comme les autres décors HD).
À lancer APRÈS traiter_pack_interieur.py. Les ids du catalogue sont `p16_<nom>` (scripts/decors.gd)."""
import os
import numpy as np
from PIL import Image
RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(RACINE, "Assets/Pixel_16_interiors_v2_free/tiles and items.png")
SORTIE = os.path.join(RACINE, "Assets/HD")
# nom : (x0, y0, x1, y1) dans la planche d'origine 200x200
BOITES = {
    "lit_vert": (14, 94, 41, 127), "lit_bleu": (14, 127, 41, 161),
    "table": (48, 105, 80, 130), "tabouret": (82, 101, 95, 114), "tabouret_bas": (82, 116, 95, 130),
    "chevet": (97, 113, 113, 130), "livres": (66, 129, 77, 145), "plante": (48, 138, 62, 161), "lampe": (66, 146, 78, 161),
    "canape": (80, 129, 127, 158), "petite_table": (128, 145, 144, 161), "chaise": (144, 140, 160, 161), "chaise_cote": (160, 139, 176, 161),
    "tapis_ovale_beige": (161, 64, 190, 80), "tapis_ovale_gris": (161, 80, 190, 96), "tapis_or": (127, 79, 161, 97), "tapis_vert": (132, 100, 170, 124),
    "fenetre": (144, 52, 161, 65),
}


def main():
    im = Image.open(SRC).convert("RGBA")
    for nom, (x0, y0, x1, y1) in BOITES.items():
        c = im.crop((x0, y0, x1, y1))
        b = c.getbbox()
        c = c.crop(b)
        c = c.resize((c.size[0] * 3, c.size[1] * 3), Image.NEAREST)
        c.save(os.path.join(SORTIE, f"v_p16_{nom}.png"))
        print(nom, "jeu", c.size[0] // 3, "x", c.size[1] // 3)


if __name__ == "__main__":
    main()
