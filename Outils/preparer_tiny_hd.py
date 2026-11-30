"""Fabrique Assets/HD/heros_tiny_hd.png : le héros « Tiny Questers » (épée) agrandi x3 et LISSÉ, pour qu'il soit moins pixelisé.

À lancer APRÈS preparer_tiny.py. Chaque case de 128 px est rognée sur la zone utile (80x96 px), agrandie 3 fois
(Lanczos sur alpha prémultiplié = pas de liseré sombre), puis affichée à l'échelle 1/3 avec un filtre linéaire (`player.gd`).
"""
import numpy as np
from PIL import Image, ImageFilter

SRC = "Assets/Heros/heros_tiny.png"
DST = "Assets/HD/heros_tiny_hd.png"
F = 3
ZONE = (24, 12, 104, 108)   # x0, y0, x1, y1 dans une case de 128 px (contient tout le perso, épée comprise)
LIGNES, COLONNES = 11, 20

im = Image.open(SRC).convert("RGBA")
w, h = ZONE[2] - ZONE[0], ZONE[3] - ZONE[1]
sortie = Image.new("RGBA", (COLONNES * w * F, LIGNES * h * F), (0, 0, 0, 0))
for r in range(LIGNES):
    for c in range(COLONNES):
        case = im.crop((c * 128 + ZONE[0], r * 128 + ZONE[1], c * 128 + ZONE[2], r * 128 + ZONE[3]))
        if case.getbbox() is None:
            continue
        a = np.array(case).astype(np.float32)
        a[..., :3] *= a[..., 3:4] / 255.0   # alpha prémultiplié
        pre = Image.fromarray(a.astype(np.uint8), "RGBA")
        grand = pre.resize((w * F, h * F), Image.LANCZOS)
        grand = grand.filter(ImageFilter.GaussianBlur(0.6))   # adoucit les marches d'escalier des contours
        g = np.array(grand).astype(np.float32)
        al = g[..., 3:4]
        g[..., :3] = np.where(al > 0, np.clip(g[..., :3] * 255.0 / np.maximum(al, 1), 0, 255), 0)
        sortie.paste(Image.fromarray(g.astype(np.uint8), "RGBA"), (c * w * F, r * h * F))
sortie.save(DST, optimize=True)
print(DST, sortie.size)
