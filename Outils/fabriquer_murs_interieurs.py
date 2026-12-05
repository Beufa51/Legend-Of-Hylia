#!/usr/bin/env python3
"""MURS des intérieurs du village (caserne, stand de tir) dessinés en pixels, au même format que les papiers peints de la maison achetée :
  v_papier_8.png / v_papier_cote_8.png   PIERRE (caserne) : grosses pierres grises à joints décalés + soubassement de pierre sombre
  v_papier_9.png / v_papier_cote_9.png   PLANCHES (stand de tir) : planches de bois verticales + lambris de planches sombres
Ces deux murs ne sont PAS en vente (indices 8 et 9, hors de Decors.PAPIERS) : ils servent aux pièces à `papier_fixe` d'interieur.gd.
À lancer APRÈS traiter_papiers_fenetres.py (il réutilise sa fonction `cote`)."""
import os
import random
import sys
import numpy as np
from PIL import Image

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RACINE, "Outils"))
import traiter_papiers_fenetres as tp

W, H = 23 * 16, 48          # pixels du jeu : 23 cases de large, 3 de haut (2 rangées de mur + 1 de soubassement)


def pierre():
    rng = random.Random(3)
    im = Image.new("RGB", (W, H))
    px = im.load()
    for r in range(4):                       # 4 rangées de pierres de 8 px de haut dans les 32 px du haut
        y0 = r * 8
        x = -(8 if r % 2 else 0)
        while x < W:
            larg = rng.choice([14, 16, 18])
            ton = rng.choice([(150, 146, 140), (142, 138, 134), (156, 152, 146), (136, 134, 132)])
            for yy in range(y0, y0 + 8):
                for xx in range(max(0, x), min(W, x + larg)):
                    c = ton
                    if yy == y0 + 7 or xx == x + larg - 1:
                        c = (96, 92, 90)                      # joint
                    elif yy == y0:
                        c = tuple(min(255, v + 14) for v in ton)   # arête éclairée
                    elif rng.random() < 0.04:
                        c = tuple(v - 14 for v in ton)             # grain
                    px[xx, yy] = c
            x += larg
    for yy in range(32, 48):                  # soubassement : grandes dalles sombres + liseré clair
        for xx in range(W):
            c = (88, 86, 88)
            if yy == 32:
                c = (170, 166, 158)
            elif yy == 33:
                c = (120, 118, 118)
            elif yy == 47:
                c = (62, 60, 62)
            elif xx % 32 == 0:
                c = (68, 66, 68)
            px[xx, yy] = c
    return im


def planches():
    rng = random.Random(5)
    im = Image.new("RGB", (W, H))
    px = im.load()
    teintes = [(176, 128, 78), (168, 120, 72), (184, 136, 84), (162, 116, 70)]
    for xx in range(W):
        ton = teintes[(xx // 8) % 4]
        for yy in range(32):
            c = ton
            if xx % 8 == 0:
                c = (110, 74, 44)                   # joint entre planches
            elif xx % 8 == 1:
                c = tuple(min(255, v + 10) for v in ton)
            elif rng.random() < 0.05:
                c = tuple(v - 16 for v in ton)      # veine du bois
            px[xx, yy] = c
    for yy in range(32, 48):                        # lambris : planches sombres horizontales + moulure claire
        for xx in range(W):
            c = (122, 82, 50) if (yy // 4) % 2 == 0 else (112, 74, 44)
            if yy == 32:
                c = (214, 170, 112)
            elif yy == 33:
                c = (90, 58, 36)
            elif yy == 47:
                c = (70, 44, 28)
            px[xx, yy] = c
    return im


def main():
    for n, im in ((8, pierre()), (9, planches())):
        m = im.resize((W * 3, H * 3), Image.NEAREST)
        arr = np.array(m).astype(float)
        dg = np.clip(1.0 - np.linspace(0.18, 0, 15), 0, 1)       # un peu d'ombre sous le plafond (comme les autres papiers)
        arr[:15] *= dg[:, None, None]
        m = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGB")
        m.save(os.path.join(tp.SORTIE, "v_papier_%d.png" % n))
        tp.cote(m).save(os.path.join(tp.SORTIE, "v_papier_cote_%d.png" % n))
        print("mur", n)


if __name__ == "__main__":
    main()
