"""Planche Gemini `fleurs_hd.jpg` (6 fleurs x 5 stades, sur terre) -> Assets/HD/jardin_<fleur>_<0..4>.png.
Même méthode que `traiter_hd2.py::jardin()` : chaque fleur est DÉTOURÉE de sa terre (palette de la terre = couleurs de la case vide)
puis posée sur une toile de 80x96 (la terre du jardin = le carré 48x48 du bas : la fleur est dessinée PAR-DESSUS la terre du jeu).
À lancer APRÈS traiter_hd.py (module H). Aperçu : Outils/apercus/fleurs_jardin.png
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.cluster.vq import kmeans2

sys.path.insert(0, os.path.dirname(__file__))
import traiter_hd as H

O, HD = H.O, H.HD
FLEURS = ["rose", "tulipe", "marguerite", "lavande", "pivoine", "bleuet"]
# hauteur de la terre de chaque rangée (px de la planche 2816x1536) : (haut, bas)
SOLS = [(204, 268), (352, 496), (594, 739), (838, 981), (1077, 1218), (1342, 1486)]
COLONNES = [(0, 700), (700, 1180), (1180, 1640), (1640, 2090), (2090, 2816)]   # 5 stades
TX, TY, TOILE = 16, 48, (80, 96)
ECHELLE = 60 / 396    # une grosse fleur fait ~50 px HD de large (la terre : 48)


def main():
    a = np.array(Image.open(O + "fleurs_hd.jpg").convert("RGB")).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    fond = (r > 190) & (b > 190) & (g < 90)
    # palette de la terre : un morceau de terre vide (bord gauche de la 4e terre de la rangée « tulipe »)
    t = a[372:480, 1700:1790].reshape(-1, 3)
    cent, _ = kmeans2(t, 10, seed=1, minit="++")
    d = np.min(np.linalg.norm(a[..., None, :] - cent[None, None], axis=-1), axis=-1)
    brut = ~fond & (d >= 30)
    noyau = ndimage.binary_opening(brut, iterations=4)
    plante = ndimage.binary_dilation(noyau, iterations=4) & brut
    lab, n = ndimage.label(ndimage.binary_dilation(plante, iterations=2))
    grosses, petites = [], []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        m = plante & (lab == i + 1)
        if m.sum() < 30:
            continue
        ys, xs = np.where(m)
        y1, cx = ys.max(), (xs.min() + xs.max()) / 2
        ligne = next((k for k, (y0, yb) in enumerate(SOLS) if y0 - 40 <= y1 <= yb + 50), None)
        col = next((k for k, (u, v) in enumerate(COLONNES) if u <= cx < v), None)
        boite = (xs.min(), ys.min(), xs.max(), ys.max())
        if m.sum() >= 1500 and ligne is not None and col is not None:
            grosses.append((ligne, col, m, boite))
        else:
            petites.append((m, boite))
    cases = {}
    for ligne, col, m, _ in grosses:
        cases.setdefault((ligne, col), np.zeros_like(fond)).__ior__(m)
    for m, (x0, y0, x1, y1) in petites:   # un pétale détaché : rejoint la grosse pièce la plus proche
        def ecart(g):
            gx0, gy0, gx1, gy1 = g[3]
            return max(gx0 - x1, x0 - gx1, 0) ** 2 + max(gy0 - y1, y0 - gy1, 0) ** 2
        if grosses:
            proche = min(grosses, key=ecart)
            if ecart(proche) < 40 ** 2:
                cases[(proche[0], proche[1])] |= m
    apercu = Image.new("RGBA", (5 * 90, 6 * 100), (150, 200, 120, 255))
    for ligne, nom in enumerate(FLEURS):
        y0s, y1s = SOLS[ligne]
        for col in range(5):
            if (ligne, col) not in cases:
                print("manque", nom, col)
                continue
            m = ndimage.binary_fill_holes(cases[(ligne, col)])
            ys, xs = np.where(m)
            x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
            c = a.copy()
            bord = ndimage.binary_dilation(m, iterations=3) & ~ndimage.binary_erosion(m, iterations=4)
            frange = bord & (c[..., 0] > c[..., 1] + 45) & (c[..., 2] > c[..., 1] + 45) & (c[..., 1] < 110)
            if frange.any():
                _, (iy, ix) = ndimage.distance_transform_edt(frange | ~m, return_indices=True)
                c[frange] = c[iy[frange], ix[frange]]
            rgba = np.dstack([c, ndimage.gaussian_filter(m.astype(float), 0.8) * 255]).clip(0, 255).astype(np.uint8)
            piece = Image.fromarray(rgba[y0:y1 + 1, x0:x1 + 1], "RGBA")
            w, h = max(1, round(piece.width * ECHELLE)), max(1, round(piece.height * ECHELLE))
            w, h = min(w, TOILE[0]), min(h, TOILE[1] - 6)
            piece = H.reduire_hd(piece, w, h)
            toile = Image.new("RGBA", TOILE, (0, 0, 0, 0))
            frac = min(max((y1 - y0s) / (y1s - y0s), 0.15), 0.85)
            bas = TY + frac * 48
            px = TX + 24 - w / 2
            toile.alpha_composite(piece, (round(max(0, min(TOILE[0] - w, px))), round(max(0, bas - h))))
            toile.save(HD + "jardin_%s_%d.png" % (nom, col))
            apercu.alpha_composite(toile.resize((90, 100), Image.LANCZOS), (col * 90, ligne * 100))
    os.makedirs(os.path.join(os.path.dirname(__file__), "apercus"), exist_ok=True)
    apercu.save(os.path.join(os.path.dirname(__file__), "apercus", "fleurs_jardin.png"))
    print("fleurs du jardin : 6 fleurs x 5 stades")


if __name__ == "__main__":
    main()
