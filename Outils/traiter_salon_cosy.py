#!/usr/bin/env python3
"""Découpe la planche Gemini « salon cosy » (originaux/salon cosy.jpg) en décors HD pour la maison achetée.
À lancer APRÈS traiter_hd.py (aucune dépendance sinon). Sortie : Assets/HD/v_<id>.png (3 fois la taille du jeu).
Les emprises (cases) sont dans Scripts/decors.gd ; la taille d'affichage (px du jeu) est dans TAILLES ci-dessous.
Aperçu : Outils/apercus/salon_cosy.png"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(RACINE, "Assets/Gemini/originaux/salon cosy.jpg")
SORTIE = os.path.join(RACINE, "Assets/HD")
FACTEUR = 3

# (x, y) du coin haut-gauche de l'objet dans la planche -> (id, largeur OU hauteur voulue en px du jeu)
OBJETS = {
    (1670, 110): ("poele", ("h", 52)),
    (1983, 128): ("bibliotheque", ("w", 48)),
    (112, 134): ("canape", ("w", 64)),
    (1436, 134): ("lampadaire", ("h", 46)),
    (728, 140): ("fauteuil_osier", ("w", 30)),
    (1064, 140): ("fauteuil_osier_d", ("w", 32)),
    (2532, 168): ("applique", ("h", 20)),
    (2496, 482): ("horloge_comtoise", ("h", 54)),
    (492, 496): ("lampe_gueridon", ("h", 28)),
    (117, 513): ("fauteuil_osier_g", ("w", 30)),
    (829, 519): ("table_basse", ("w", 48)),
    (1404, 708): ("portemanteau", ("h", 40)),
    (1623, 737): ("commode_telephone", ("w", 32)),
    (2250, 759): ("tableau_fleurs", ("w", 24)),
    (1951, 760): ("globe", ("w", 19)),
    (123, 913): ("tapis_grand", ("w", 96)),
    (1208, 1107): ("tapis_moyen", ("w", 80)),
    (2166, 1174): ("tapis_petit", ("w", 48)),
}


def detourer(c):
    c = c.astype(float)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    fond = (r > 150) & (b > 150) & (g < 130)
    m = ~fond
    lab, n = ndi.label(m)
    t = ndi.sum(np.ones_like(lab), lab, range(1, n + 1))
    m = np.isin(lab, [i + 1 for i, v in enumerate(t) if v > t.max() * 0.05])
    al = ndi.gaussian_filter(m.astype(float), 0.7)
    rose = (r > g + 35) & (b > g + 35) & ~ndi.binary_erosion(m, iterations=9)
    if rose.any():
        _, (iy, ix) = ndi.distance_transform_edt(rose | ~m, return_indices=True)
        c[rose] = c[iy[rose], ix[rose]]
    im = Image.fromarray(np.dstack([c, al * 255]).clip(0, 255).astype(np.uint8), "RGBA")
    return im.crop(im.getbbox())


def main():
    src = np.array(Image.open(SOURCE).convert("RGB"))
    fond = (src[..., 0] > 150) & (src[..., 2] > 150) & (src[..., 1] < 130)
    fg = ndi.binary_dilation(ndi.binary_opening(~fond, iterations=2), iterations=6)
    lab, n = ndi.label(fg)
    boites = {}
    for s in ndi.find_objects(lab):
        y, x = s
        if (y.stop - y.start) * (x.stop - x.start) > 8000:
            boites[(x.start, y.start)] = (x.start, y.start, x.stop, y.stop)
    os.makedirs(SORTIE, exist_ok=True)
    feuille = Image.new("RGB", (1500, 560), (70, 60, 80))
    px = 10
    for cle, (nom, (axe, valeur)) in OBJETS.items():
        proche = min(boites, key=lambda k: abs(k[0] - cle[0]) + abs(k[1] - cle[1]))
        if abs(proche[0] - cle[0]) + abs(proche[1] - cle[1]) > 60:
            print("INTROUVABLE", nom, cle); continue
        x0, y0, x1, y1 = boites[proche]
        im = detourer(src[y0:y1, x0:x1])
        w, h = im.size
        k = (valeur * FACTEUR) / (w if axe == "w" else h)
        im = im.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
        im.save(os.path.join(SORTIE, f"v_{nom}.png"))
        print(nom, "->", im.size, "(jeu", round(im.size[0] / 3, 1), "x", round(im.size[1] / 3, 1), ")")
        if px + im.size[0] < 1490:
            feuille.paste(im, (px, 10), im)
            px += im.size[0] + 10
    feuille.save(os.path.join(RACINE, "Outils/apercus/salon_cosy.png"))


if __name__ == "__main__":
    main()
