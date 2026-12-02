"""Planche Gemini des CLÔTURES et HAIES du jardin -> Assets/HD/ (3x la taille jeu, comme traiter_hd.py).
À lancer APRÈS traiter_hd.py (utilise sa fonction `detourer`).
Source : Assets/Gemini/originaux/Gemini_Generated_Image_ivui9iivui9iivui.jpg (haie droite, coin, haie avec poteau, poteau seul,
clôture de bois, portillon, clôture en coin, massif de fleurs, poteau avec loquet ; fond magenta, étiquettes blanches).

Sortie (une case = 16 px de jeu = 48 px HD ; hauteur 20 px de jeu = 60 px HD, posées en bas de la case) :
  v_cloture_h       morceau de clôture qui se RACCORDE à gauche et à droite (2 pointes exactement : se répète sans couture)
  v_cloture_fin_g   bout GAUCHE d'une rangée (poteau au milieu, clôture vers la droite)
  v_cloture_fin_d   bout DROIT
  v_cloture_poteau  poteau seul (rangée verticale, ou morceau isolé)
  v_portillon       portillon (on le traverse : il s'ouvre devant le héros)
  v_haie_m          haie qui se raccorde des deux côtés (bords fondus : pas de couture), aussi pour une haie verticale
  v_haie_g / v_haie_d  bouts gauche / droit (arrondis)      v_haie_seule  haie d'une seule case
  v_massif_fleurs   massif de fleurs (3 cases de large)
La logique de raccord (quelle image selon les voisins) est dans Scripts/exterieur.gd (décors du jardin).
"""
import os, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import traiter_hd as H

SOURCE = os.path.join(H.O, "Gemini_Generated_Image_ivui9iivui9iivui.jpg")
HD = H.HD
CASE, HAUT = 48, 60

# boîtes (px de la planche) un peu larges : detourer() recadre sur l'objet
BOITES = {
    "haie": (150, 120, 960, 480),
    "poteau": (500, 610, 620, 910),
    "cloture": (1040, 610, 1740, 910),
    "portillon": (1890, 610, 2650, 910),
    "massif": (1140, 1110, 1680, 1360),
}


def detourer_bois(a, boite):
    """Comme traiter_hd.detourer, mais SANS la retouche des ombres : le bois de la planche a une teinte violacée
    (ex. 81,41,78) que detourer prendrait pour une ombre magenta. On la ramène vers un vrai brun."""
    from scipy import ndimage
    x0, y0, x1, y1 = boite
    c = a[y0:y1, x0:x1].astype(float)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    fond = (r > 150) & (b > 140) & (g < 110)
    lab, n = ndimage.label(~fond)
    tailles = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    m = np.isin(lab, [i + 1 for i, t in enumerate(tailles) if t > tailles.max() * 0.02])
    m &= ~ndimage.binary_dilation(fond, iterations=2) | ndimage.binary_erosion(m, iterations=3)
    al = ndimage.gaussian_filter(m.astype(float), 0.8)
    bois = r > g + 18                                  # (le loquet de fer, gris, n'est pas touché)
    c[..., 2] = np.where(bois, np.minimum(b, g * 0.8), b)
    rgba = np.dstack([c, al * 255]).clip(0, 255).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA")
    return im.crop(im.getbbox())


def redim(im, taille):
    """Redimensionne en alpha prémultiplié (pas de halo sombre ni rose sur les bords)."""
    return im.convert("RGBa").resize(taille, Image.LANCZOS).convert("RGBA")


def toile():
    return Image.new("RGBA", (CASE, HAUT), (0, 0, 0, 0))


def sauver(im, nom):
    im.save(os.path.join(HD, nom + ".png"))
    print(nom, im.size)


def periode(alpha_haut):
    """Pointes de la clôture : départ de chaque pointe (colonnes pleines dans la bande du haut) et période moyenne."""
    plein = alpha_haut.mean(0) > 128
    departs = [x for x in range(1, len(plein)) if plein[x] and not plein[x - 1]]
    p = float(np.median(np.diff(departs)))
    return departs, p


def main():
    a = np.array(Image.open(SOURCE).convert("RGB"))
    pieces = {k: (H.detourer(a, b) if k in ("haie", "massif") else detourer_bois(a, b)) for k, b in BOITES.items()}

    # --- CLÔTURE : un morceau de 2 pointes exactement, coupé au milieu d'un vide (les traverses continuent)
    cl = pieces["cloture"]
    al = np.array(cl)[..., 3]
    departs, p = periode(al[: al.shape[0] // 5])
    debut = int(departs[1] - (p - 68) / 2 - 2)          # milieu du vide avant la 2e pointe (pointe ~68 px de large)
    largeur = int(round(2 * p))
    morceau = cl.crop((debut, 0, debut + largeur, cl.height))
    h = redim(morceau, (CASE, HAUT))
    sauver(h, "v_cloture_h")
    poteau = redim(pieces["poteau"], (max(1, round(pieces["poteau"].width * CASE / largeur)), HAUT))
    seul = toile()
    seul.alpha_composite(poteau, ((CASE - poteau.width) // 2, 0))
    sauver(seul, "v_cloture_poteau")
    # bouts de rangée : on coupe la clôture d'un côté du poteau central
    for nom, garde in (("v_cloture_fin_g", "droite"), ("v_cloture_fin_d", "gauche")):
        t = np.array(h)
        milieu = CASE // 2
        if garde == "droite":
            t[:, : milieu, 3] = 0
        else:
            t[:, milieu:, 3] = 0
        im = Image.fromarray(t, "RGBA")
        im.alpha_composite(poteau, ((CASE - poteau.width) // 2, 0))
        sauver(im, nom)

    # --- PORTILLON : la porte (au centre de la planche) + un peu de traverse de chaque côté
    po = pieces["portillon"]
    al = np.array(po)[..., 3]
    plein = al[: al.shape[0] // 5].mean(0) > 128
    # la porte = le plus long bloc plein de la bande du haut
    blocs, x = [], 0
    while x < len(plein):
        if plein[x]:
            y = x
            while y < len(plein) and plein[y]:
                y += 1
            blocs.append((y - x, x, y))
            x = y
        else:
            x += 1
    _, x0, x1 = max(blocs)
    centre = (x0 + x1) // 2
    porte = po.crop((centre - largeur // 2, 0, centre + largeur // 2, po.height))
    sauver(redim(porte, (CASE, HAUT)), "v_portillon")

    # --- HAIE : 3 cases de large (bout gauche, milieu, bout droit)
    haie = redim(pieces["haie"], (3 * CASE, HAUT))
    sauver(haie.crop((0, 0, CASE, HAUT)), "v_haie_g")
    sauver(haie.crop((2 * CASE, 0, 3 * CASE, HAUT)), "v_haie_d")
    seule = toile()
    seule.alpha_composite(haie.crop((0, 0, CASE // 2, HAUT)), (0, 0))
    seule.alpha_composite(haie.crop((3 * CASE - CASE // 2, 0, 3 * CASE, HAUT)), (CASE // 2, 0))
    sauver(seule, "v_haie_seule")
    # milieu raccordable : les 8 dernières colonnes se fondent dans les colonnes qui PRÉCÈDENT le morceau,
    # donc le bord droit d'un morceau continue exactement le bord gauche du suivant (pas de couture)
    f = 8
    src = np.array(haie.crop((CASE - f, 0, 2 * CASE, HAUT))).astype(float)
    m = src[:, f:].copy()
    for i in range(f):
        k = (i + 0.5) / f
        m[:, CASE - f + i] = m[:, CASE - f + i] * (1 - k) + src[:, i] * k
    sauver(Image.fromarray(m.clip(0, 255).astype(np.uint8), "RGBA"), "v_haie_m")

    # --- MASSIF DE FLEURS : 3 cases de large
    ma = pieces["massif"]
    sauver(redim(ma, (3 * CASE, round(ma.height * 3 * CASE / ma.width / 3) * 3)), "v_massif_fleurs")


if __name__ == "__main__":
    main()
