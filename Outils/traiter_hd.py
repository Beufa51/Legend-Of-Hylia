"""Images HD du village (« belle 2D », moins pixelisée) -> Assets/HD/<nom>.png, 3 fois plus grandes que leur version jeu.
Le jeu (Scripts/ecran.gd::charger_hd) les affiche à leur taille « jeu » mais la fenêtre (1200x672 = 3 x 400x224) en montre tous les détails, lissés.
Une image sans version HD garde sa version pixel (Assets/Gemini/tuiles/). Pour revenir en arrière : supprimer le fichier HD.

Sources (originaux Gemini, grands) :
- village_objets.jpg : tonneau, caisse, étal, panneau, clôture, poteau, banc, puits, bannière, tonneau2, caisse2, seau, foin, pot de fleurs
- facade_aile_ouverte.jpg / facade_queue.jpg : les 3 façades de la Forteresse (1200x576)
- pierres_steles.jpg : les 2 pierres-stèles du Parvis (via Outils/traiter_pierres.py)
- NOUVELLES planches à venir (prompts Gemini) : sol, arbres, maisons... -> à ajouter ici.
À lancer APRÈS les autres outils du village (il lit les tailles des images jeu dans Assets/Gemini/tuiles/).
Usage : python3 Outils/traiter_hd.py
"""
import os
import shutil
import subprocess
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

F = 3
O = "Assets/Gemini/originaux/"
T = "Assets/Gemini/tuiles/"
HD = "Assets/HD/"
os.makedirs(HD, exist_ok=True)


def detourer(a, boite):
    """Découpe une pièce sur fond magenta : alpha DOUX (bords lissés, pas d'escalier)."""
    x0, y0, x1, y1 = boite
    c = a[y0:y1, x0:x1].astype(float)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    fond = (r > 150) & (b > 150) & (g < 120)
    lab, n = ndimage.label(~fond)
    tailles = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    m = np.isin(lab, [i + 1 for i, t in enumerate(tailles) if t > tailles.max() * 0.02])
    m &= ~ndimage.binary_dilation(fond, iterations=2) | ndimage.binary_erosion(m, iterations=3)
    al = ndimage.gaussian_filter(m.astype(float), 0.8)
    # le magenta qui bave sur les bords est remplacé par la couleur voisine de l'objet (pas de liseré rose)
    rose = (r > g + 40) & (b > g + 40)
    if rose.any():
        _, (iy, ix) = ndimage.distance_transform_edt(rose | ~m, return_indices=True)
        c[rose] = c[iy[rose], ix[rose]]
    rgba = np.dstack([c, al * 255]).clip(0, 255).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA")
    return im.crop(im.getbbox())


def taille_jeu(nom):
    return Image.open(T + nom + ".png").size


def reduire_hd(im, w, h):
    rgb = Image.merge("RGB", im.split()[:3]).resize((w, h), Image.LANCZOS).filter(ImageFilter.UnsharpMask(radius=1.0, percent=60, threshold=2))
    al = im.split()[3].resize((w, h), Image.LANCZOS).point(lambda v: 0 if v < 24 else min(255, int(v * 1.15)))
    return Image.merge("RGBA", (*rgb.split(), al))


def objets_village():
    a = np.array(Image.open(O + "village_objets.jpg").convert("RGB")).astype(int)
    objets = {   # mêmes découpes que Outils/traiter_lot3.py
        "v_tonneau": (30, 28, 192, 258), "v_caisse": (228, 28, 395, 258), "v_etal": (428, 28, 758, 382),
        "v_panneau": (786, 28, 968, 252), "v_cloture": (1003, 50, 1292, 222), "v_poteau": (1333, 52, 1382, 222),
        "v_banc": (62, 342, 332, 532), "v_puits": (428, 412, 698, 742), "v_banniere": (715, 420, 893, 695),
        "v_tonneau2": (32, 560, 172, 742), "v_caisse2": (204, 562, 362, 738),
        "v_seau": (902, 572, 1022, 738), "v_foin": (1048, 558, 1222, 738), "v_pot_fleurs": (1252, 552, 1378, 738),
    }
    for nom, boite in objets.items():
        w, h = taille_jeu(nom)
        reduire_hd(detourer(a, boite), w * F, h * F).save(HD + nom + ".png")
        print(nom, (w * F, h * F))


def facades():
    """Les 3 façades à 1200x576 (même mise en page que Outils/traiter_facades.py, sans réduction de palette)."""
    sys.path.insert(0, "Outils")
    import traiter_facades as tf
    tf.HAUTEUR, tf.LARGEUR, tf.BANDE, tf.SORTIE = 192 * F, 400 * F, 26 * F, HD
    quantize = Image.Image.quantize
    Image.Image.quantize = lambda self, *a, **k: self.convert("RGB")   # pas de réduction de palette en HD
    try:
        mur = np.array(Image.open(O + "facade_aile_ouverte.jpg").convert("RGB"))[612:690, 175:290]
        tf.construire("facade_queue.jpg", "v_facade_queue.png", False, None, mur)
        tf.construire("facade_aile_ouverte.jpg", "v_facade_aile_g.png", False, None, mur)
        tf.construire("facade_aile_ouverte.jpg", "v_facade_aile_d.png", True, None, mur)
        tf.construire("facade_aile_ouverte.jpg", "v_facade_aile_d_fermee.png", True, tf.herse, mur)
    finally:
        Image.Image.quantize = quantize


def pierres():
    """Les pierres-stèles : traiter_pierres.py en grand, puis on remet la version jeu."""
    noms = ["v_pierre_g_vide", "v_pierre_g_pleine", "v_pierre_d_vide", "v_pierre_d_pleine"]
    largeur = taille_jeu(noms[0])[0]
    sauve = {n: Image.open(T + n + ".png").copy() for n in noms}
    subprocess.run([sys.executable, "Outils/traiter_pierres.py", str(largeur * F)], check=True, stdout=subprocess.DEVNULL)
    for n in noms:
        shutil.move(T + n + ".png", HD + n + ".png")
        sauve[n].save(T + n + ".png")
        print(n, Image.open(HD + n + ".png").size)


if __name__ == "__main__":
    objets_village()
    facades()
    pierres()
