"""Fabrique Assets/HD/heros_tiny_hd.png : le héros « Tiny Questers » (épée) agrandi x3 et LISSÉ, pour qu'il soit moins pixelisé.

À lancer APRÈS preparer_tiny.py. Chaque case de 128 px est rognée sur la zone utile (80x96 px), agrandie 3 fois
(Lanczos sur alpha prémultiplié = pas de liseré sombre), puis affichée à l'échelle 1/3 avec un filtre linéaire (`player.gd`).
"""
import numpy as np
from PIL import Image, ImageFilter

import os

F = 3
ZONE = (24, 12, 104, 108)   # x0, y0, x1, y1 dans une case de 128 px (contient tout le perso, épée comprise)
LIGNES, COLONNES = 11, 20

def scale2x(a):
    """Scale2x (EPX) : double la taille d'un pixel art en ARRONDISSANT les marches d'escalier au lieu de les agrandir en blocs."""
    h, w = a.shape[:2]
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode="edge")
    P, A, D, C, B = a, p[0:h, 1:w + 1], p[2:h + 2, 1:w + 1], p[1:h + 1, 0:w], p[1:h + 1, 2:w + 2]
    eq = lambda x, y: (x == y).all(-1)
    diff = ~eq(C, B) & ~eq(A, D)
    sortie = np.zeros((h * 2, w * 2, a.shape[2]), a.dtype)
    sortie[0::2, 0::2] = np.where((eq(C, A) & diff)[..., None], A, P)
    sortie[0::2, 1::2] = np.where((eq(A, B) & diff)[..., None], B, P)
    sortie[1::2, 0::2] = np.where((eq(D, C) & diff)[..., None], C, P)
    sortie[1::2, 1::2] = np.where((eq(B, D) & diff)[..., None], D, P)
    return sortie


VARIANTES = [("Assets/Heros/heros_tiny_casque.png", "Assets/HD/heros_tiny_hd.png"),   # acier + cimier rouge
             ("Assets/Heros/heros_tiny_or.png", "Assets/HD/heros_tiny_or_hd.png")]      # armure et casque dorés (voir casque_heros.py)


def fabriquer(SRC, DST):
    im = Image.open(SRC).convert("RGBA")
    w, h = ZONE[2] - ZONE[0], ZONE[3] - ZONE[1]
    sortie = Image.new("RGBA", (COLONNES * w * F, LIGNES * h * F), (0, 0, 0, 0))
    for r in range(LIGNES):
        for c in range(COLONNES):
            case = im.crop((c * 128 + ZONE[0], r * 128 + ZONE[1], c * 128 + ZONE[2], r * 128 + ZONE[3]))
            if case.getbbox() is None:
                continue
            a = scale2x(scale2x(np.array(case)))   # x4 aux bords arrondis, puis réduit à x3 par Lanczos
            case = Image.fromarray(a, "RGBA")
            a = a.astype(np.float32)
            a[..., :3] *= a[..., 3:4] / 255.0   # alpha prémultiplié
            pre = Image.fromarray(a.astype(np.uint8), "RGBA")
            grand = pre.resize((w * F, h * F), Image.LANCZOS)   # (x4 -> x3)
            # pas de flou : contours lissés par le seul Lanczos
            g = np.array(grand).astype(np.float32)
            al = g[..., 3:4]
            g[..., :3] = np.where(al > 0, np.clip(g[..., :3] * 255.0 / np.maximum(al, 1), 0, 255), 0)
            sortie.paste(Image.fromarray(g.astype(np.uint8), "RGBA"), (c * w * F, r * h * F))
    sortie.save(DST, optimize=True)
    print(DST, sortie.size)



for src, dst in VARIANTES:
    fabriquer(src if os.path.exists(src) else "Assets/Heros/heros_tiny.png", dst)
