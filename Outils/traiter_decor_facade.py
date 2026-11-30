"""Planche Gemini « décor de façade » (bûches, bac à fleurs, banc, jarres, échelle, panier de linge) -> Assets/HD/v_*.png.
À lancer APRÈS traiter_hd2.py. Source : Assets/Gemini/originaux/decor_facade.jpg (copie de la planche reçue)."""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
import traiter_hd as H
import traiter_hd2 as H2

# (ordre de lecture : rangée du haut puis du bas) -> (identifiant, largeur en px jeu)
OBJETS = [("buches", 20), ("bac_fleurs", 24), ("banc_place", 24), ("jarres", 16), ("echelle", 28), ("panier_linge", 15)]

def main():
    a = np.array(Image.open(H.O + "decor_facade.jpg").convert("RGB")).astype(int)
    boites = H2.composantes(a, dil=10, mini=8000)
    boites.sort(key=lambda b: (int(((b[1] + b[3]) / 2) > a.shape[0] / 2), (b[0] + b[2]) / 2))
    assert len(boites) == len(OBJETS), "objets détectés : %d" % len(boites)
    for (ident, px), b in zip(OBJETS, boites):
        im = H2.decouper(a, b)
        e = px * H.F / im.width
        im = H.reduire_hd(im, max(1, round(im.width * e)), max(1, round(im.height * e)))
        im.save(H.HD + "v_%s.png" % ident)
        print(ident, im.size)

if __name__ == "__main__":
    main()
