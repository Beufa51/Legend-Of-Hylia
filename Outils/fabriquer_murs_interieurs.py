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


def cadre():
    """Mur façon « maison de Zelda 3 » : cadre plat de plâtre beige, poutre brune en haut, liserés sombres (indice 10)."""
    rng = random.Random(9)
    im = Image.new("RGB", (W, H))
    px = im.load()
    for yy in range(H):
        for xx in range(W):
            if yy < 3:
                c = (92, 62, 40)                                   # poutre du haut : contour
            elif yy < 7:
                c = (150, 104, 66) if yy != 3 else (176, 128, 84)   # poutre brune éclairée
            elif yy < 9:
                c = (110, 76, 48)                                  # ombre sous la poutre
            elif yy < 32:
                c = (226, 194, 144)                                # plâtre
                if xx % 16 == 0:
                    c = (206, 172, 122)                            # joint de planche verticale
                elif rng.random() < 0.025:
                    c = (214, 180, 130)
            elif yy == 32:
                c = (244, 220, 172)                                # moulure claire
            elif yy < 45:
                c = (196, 154, 104) if (yy // 4) % 2 == 0 else (188, 146, 98)   # soubassement de planches
                if xx % 16 == 0:
                    c = (150, 110, 70)
            elif yy == 45:
                c = (130, 92, 60)
            else:
                c = (84, 54, 34)                                   # liseré sombre qui borde le sol
            px[xx, yy] = c
    return im


def cote_cadre():
    """Mur de côté PLAT, comme sur Zelda 3 : il monte JUSQU'EN HAUT du cadre (même poutre que le mur du fond, sans cassure au coin), puis une bande beige
    entre deux liserés sombres. 16 px de large, 10 cases de haut (160 px) : de la poutre du haut jusqu'au mur du bas."""
    haut = 160
    im = Image.new("RGB", (16, haut))
    px = im.load()
    for yy in range(haut):
        for xx in range(16):
            if yy < 9:                                   # la poutre du haut continue dans le coin
                if yy < 3:
                    c = (92, 62, 40)
                elif yy < 7:
                    c = (150, 104, 66) if yy != 3 else (176, 128, 84)
                else:
                    c = (110, 76, 48)
                if xx < 2:
                    c = (92, 62, 40)
            elif xx < 2:
                c = (92, 62, 40)
            elif xx < 4:
                c = (150, 104, 66)
            elif xx < 13:
                c = (226, 194, 144)
                if xx == 7 or (xx == 8 and yy % 16 < 2):
                    c = (206, 172, 122)
            elif xx == 13:
                c = (176, 134, 92)
            else:
                c = (84, 54, 34)
            px[xx, yy] = c
    return im


def mur_bas():
    """Le mur du bas (devant nous) : même bande beige, liseré sombre en bas."""
    im = Image.new("RGB", (16, 16), (226, 194, 144))
    px = im.load()
    for xx in range(16):
        px[xx, 0] = (84, 54, 34)
        px[xx, 1] = (176, 134, 92)
        px[xx, 14] = (150, 104, 66)
        px[xx, 15] = (92, 62, 40)
    for yy in range(16):
        px[0, yy] = (206, 172, 122)
    return im


def sol_planches(v):
    """Sol de planches brunes (indices 1 et 2 : joints décalés)."""
    rng = random.Random(40 + v)
    im = Image.new("RGB", (16, 16))
    px = im.load()
    for yy in range(16):
        rangee = yy // 8
        for xx in range(16):
            c = (150, 100, 62) if yy % 8 < 7 else (104, 66, 40)    # planche + joint horizontal sombre
            if yy % 8 == 0:
                c = (166, 116, 74)                                # arête éclairée
            joint = (xx + (8 if (rangee + v) % 2 else 0)) % 16 == 0
            if joint and yy % 8 != 7:
                c = (112, 72, 44)
            elif rng.random() < 0.06:
                c = (138, 90, 56)
            px[xx, yy] = c
    return im


def main():
    m = cadre().resize((W * 3, H * 3), Image.NEAREST)
    m.save(os.path.join(tp.SORTIE, "v_papier_10.png"))
    cote_cadre().resize((48, 480), Image.NEAREST).save(os.path.join(tp.SORTIE, "v_papier_cote_10.png"))
    mur_bas().resize((48, 48), Image.NEAREST).save(os.path.join(tp.SORTIE, "v_mur_cadre.png"))
    for v in (1, 2):
        sol_planches(v).resize((48, 48), Image.NEAREST).save(os.path.join(tp.SORTIE, "v_sol_planches_%d.png" % v))
    print("mur cadre 10 + sol de planches")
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
