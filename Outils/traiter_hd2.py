"""Planches Gemini de la boutique / du jardin / de la déco -> Assets/HD/ (3x la taille jeu, comme traiter_hd.py).
À lancer APRÈS traiter_hd.py. Ici : cultures du jardin (jardin()), puis les décors (decors()).
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.cluster.vq import kmeans2

sys.path.insert(0, os.path.dirname(__file__))
import traiter_hd as H

O, HD, F = H.O, H.HD, H.F


def fond_magenta(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (r > 150) & (b > 150) & (g < 120)


# --- CULTURES : 4 plantes x 4 stades. Chaque plante est DÉTOURÉE de sa terre (couleur de la terre = palette de la case vide),
# puis posée sur une toile de 80x96 (la terre = le carré 48x48 en bas, la plante peut dépasser en haut et sur les côtés).
LIGNES_SOL = [(144, 430), (490, 776), (833, 1119), (1174, 1463)]   # hauteur de la terre de chaque culture (px de la planche)
LARG_SOL = 396                                                      # largeur d'une terre « étroite »
CULTURES = ["navet", "carotte", "tournesol", "citrouille"]
COLONNES_X = [(0, 520), (520, 990), (990, 1450), (1450, 2250)]       # colonnes 1-4 (centre de la plante)
COLONNES_X_R4 = [(0, 520), (520, 995), (995, 1590), (1590, 2250)]    # la citrouille est plus large
TX, TY, TOILE = 16, 48, (80, 96)                                    # position de la terre dans la toile


def jardin():
    im = Image.open(O + "cultures_hd.jpg").convert("RGB")
    a = np.array(im).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    fond = (r > 190) & (b > 190) & (g < 90)       # magenta franc seulement : le bulbe rose du navet n'est pas du fond
    t = a[500:766, 2320:2700].reshape(-1, 3)
    cent, _ = kmeans2(t, 10, seed=1, minit="++")
    d = np.min(np.linalg.norm(a[..., None, :] - cent[None, None], axis=-1), axis=-1)
    brut = ~fond & (d >= 30)
    noyau = ndimage.binary_opening(brut, iterations=5)           # enlève les liserés fins (cadre de la terre)
    plante = ndimage.binary_dilation(noyau, iterations=5) & brut  # puis rend aux plantes leurs bords
    plante[:, 2200:] = False                      # (la case vide et l'herbe à droite ne sont pas des plantes)
    lab, n = ndimage.label(ndimage.binary_dilation(plante, iterations=2))
    boites = ndimage.find_objects(lab)
    s = 48 / LARG_SOL
    cases = {}
    for i, sl in enumerate(boites):
        m = plante & (lab == i + 1)
        if m.sum() < 400:
            continue
        ys, xs = np.where(m)
        y1 = ys.max()
        cx = (xs.min() + xs.max()) / 2
        ligne = next((k for k, (y0, yb) in enumerate(LIGNES_SOL) if y0 - 30 <= y1 <= yb + 40), None)
        if ligne is None:
            continue
        colx = COLONNES_X_R4 if ligne == 3 else COLONNES_X
        col = next(k for k, (u, v) in enumerate(colx) if u <= cx < v)
        cases.setdefault((ligne, col), []).append((cx, m, (xs.min(), ys.min(), xs.max(), ys.max())))
    # la plante de la 4e colonne = la plus à droite (la plus grande) ; la 3e/4e du tournesol, etc.
    soil = Image.fromarray(a[500:766, 2312:2708].astype(np.uint8)).resize((48, 48), Image.LANCZOS)
    soil.save(HD + "jardin_terre.png")
    for ligne, nom in enumerate(CULTURES):
        y0s, y1s = LIGNES_SOL[ligne]
        for col in range(4):
            if (ligne, col) not in cases:
                print("manque", nom, col)
                continue
            cx, m, (x0, y0, x1, y1) = max(cases[(ligne, col)], key=lambda c: c[0])
            m = ndimage.binary_fill_holes(m)       # les yeux bruns du tournesol, etc. : bouchés avec leurs vraies couleurs
            c = a.copy()
            bord = ndimage.binary_dilation(m, iterations=3) & ~ndimage.binary_erosion(m, iterations=4)
            frange = bord & (c[..., 0] > c[..., 1] + 45) & (c[..., 2] > c[..., 1] + 45) & (c[..., 1] < 110)   # liseré violet du magenta qui bave
            if frange.any():
                _, (iy, ix) = ndimage.distance_transform_edt(frange | ~m, return_indices=True)
                c[frange] = c[iy[frange], ix[frange]]
            rgba = np.dstack([c, ndimage.gaussian_filter(m.astype(float), 0.8) * 255]).clip(0, 255).astype(np.uint8)
            piece = Image.fromarray(rgba[y0:y1 + 1, x0:x1 + 1], "RGBA")
            w, h = max(1, round(piece.width * s)), max(1, round(piece.height * s))
            piece = H.reduire_hd(piece, w, h)
            toile = Image.new("RGBA", TOILE, (0, 0, 0, 0))
            bas = TY + (y1 - y0s) / (y1s - y0s) * 48
            px = TX + 24 - w / 2
            toile.alpha_composite(piece, (round(max(0, min(TOILE[0] - w, px))), round(max(0, bas - h))))
            toile.save(HD + "jardin_%s_%d.png" % (nom, col))
    print("jardin : 16 stades + terre")


# --- DÉCORS : chaque objet d'une planche est repéré par le centre approximatif qu'il a sur l'aperçu 1056x576 (cx, cy) ;
# il est détouré (tout le magenta devient transparent, liseré rose remplacé par la couleur voisine), réduit à `dim` px JEU
# (« w » = largeur, « h » = hauteur) puis écrit à 3x dans Assets/HD/v_<id>.png. L'emprise en cases s'affiche à la fin.
# (id, planche, (cx, cy), "w"|"h", px, verre)
DECORS = [
    # plantes
    ("ficus", "plantes_hd", (145, 166), "h", 32), ("cactus", "plantes_hd", (403, 192), "h", 16), ("vase_fleurs", "plantes_hd", (652, 155), "h", 24),
    ("fougere_suspendue", "plantes_hd", (906, 158), "h", 30), ("bonsai", "plantes_hd", (151, 441), "w", 22), ("herbes", "plantes_hd", (403, 429), "w", 30),
    ("tournesol_seau", "plantes_hd", (651, 426), "h", 30), ("jacinthe", "plantes_hd", (908, 434), "h", 26),
    # déco murale
    ("tableau_colline", "deco_murale_hd", (164, 90), "w", 28), ("tableau_coq", "deco_murale_hd", (418, 102), "w", 24), ("tableau_fruits", "deco_murale_hd", (675, 98), "w", 28),
    ("horloge", "deco_murale_hd", (921, 149), "h", 34), ("carte", "deco_murale_hd", (193, 281), "w", 40), ("etagere_murale", "deco_murale_hd", (532, 275), "w", 28),
    ("lanterne_murale", "deco_murale_hd", (756, 273), "h", 26), ("bouclier_coq", "deco_murale_hd", (429, 462), "w", 26), ("epees_croisees", "deco_murale_hd", (668, 461), "w", 28),
    ("rosette", "deco_murale_hd", (913, 445), "h", 26),
    # vitrine (le verre devient translucide) et rubans
    ("vitrine", "vitrine_hd", (279, 290), "h", 44, True), ("rubans_mur", "vitrine_hd", (776, 279), "w", 40),
    # tapis (v_tapis_rond remplace l'ancien tapis rond du jeu)
    ("tapis_rond", "tapis_hd", (204, 293), "w", 46), ("tapis_bleu", "tapis_hd", (528, 291), "h", 46), ("peau_ours", "tapis_hd", (851, 332), "w", 42),
    # boutique
    ("comptoir", "boutique_hd", (144, 96), "w", 56), ("etal_fruits", "boutique_hd", (407, 117), "w", 44), ("etagere_bocaux", "boutique_hd", (664, 113), "w", 46),
    ("etagere_graines", "boutique_hd", (924, 120), "w", 38), ("presentoir", "boutique_hd", (110, 276), "w", 34), ("tonneau_pommes", "boutique_hd", (295, 314), "h", 26),
    ("caisse_legumes", "boutique_hd", (477, 318), "w", 28), ("enseigne", "boutique_hd", (677, 306), "w", 30), ("balance_marchand", "boutique_hd", (146, 461), "w", 34),
    ("sac_grains", "boutique_hd", (471, 482), "h", 20), ("panier_oeufs", "boutique_hd", (691, 482), "h", 22), ("lanterne_table", "boutique_hd", (921, 482), "h", 24),
    # la propriété (dehors) : remise en état et terrain envahi
    ("epouvantail", "propriete_hd", (637, 122), "h", 34), ("brouette_neuve", "propriete_hd", (932, 86), "w", 32), ("foin_rond", "propriete_hd", (959, 215), "w", 18),
    ("arrosoir", "propriete_hd", (770, 219), "w", 16), ("boite_lettres", "propriete_hd", (631, 342), "h", 24), ("banc_jardin", "propriete_hd", (932, 358), "w", 32),
    ("tas_bois", "propriete_hd", (631, 500), "w", 18),
    ("ronces_g", "propriete_hd", (244, 82), "w", 30), ("ronces_m", "propriete_hd", (138, 95), "w", 18), ("mauvaises_herbes", "propriete_hd", (428, 111), "w", 30),
    ("vieille_brouette", "propriete_hd", (434, 304), "w", 30), ("panneau_penche", "propriete_hd", (434, 470), "h", 26),
]


def composantes(a, dil=8, mini=3000):
    fond = (a[..., 0] > 190) & (a[..., 2] > 190) & (a[..., 1] < 90)
    lab, n = ndimage.label(ndimage.binary_dilation(~fond, iterations=dil))
    out = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        if (lab[sl] == i + 1).sum() > mini:
            out.append((sl[1].start + dil, sl[0].start + dil, sl[1].stop - dil, sl[0].stop - dil))
    return out


def decouper(a, boite, verre=False):
    x0, y0, x1, y1 = boite
    c = a[max(0, y0 - 6):y1 + 6, max(0, x0 - 6):x1 + 6].astype(float).copy()
    fond = (c[..., 0] > 190) & (c[..., 2] > 190) & (c[..., 1] < 90)
    m = ~fond
    m = ndimage.binary_opening(m, iterations=1)
    lab, n = ndimage.label(m)
    if n > 1:   # on ne garde que les grosses pièces (pas les petites poussières de JPEG)
        tailles = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        m = np.isin(lab, [i + 1 for i, t in enumerate(tailles) if t > max(60, tailles.max() * 0.004)])
    bord = ndimage.binary_dilation(m, iterations=3) & ~ndimage.binary_erosion(m, iterations=4)
    frange = bord & (c[..., 0] > c[..., 1] + 45) & (c[..., 2] > c[..., 1] + 45) & (c[..., 1] < 110)
    if frange.any():
        _, (iy, ix) = ndimage.distance_transform_edt(frange | ~m, return_indices=True)
        c[frange] = c[iy[frange], ix[frange]]
    al = ndimage.gaussian_filter(m.astype(float), 0.8)
    if verre:   # le verre (gris-bleu clair, sans brun) laisse voir derrière
        vitre = m & (c[..., 2] > c[..., 0] + 6) & (c[..., 1] > c[..., 0])
        al = np.where(vitre, al * 0.5, al)
    im = Image.fromarray(np.dstack([c, al * 255]).clip(0, 255).astype(np.uint8), "RGBA")
    return im.crop(im.getbbox())


def decors():
    feuilles = {}
    emprises = {}
    for ligne in DECORS:
        ident, planche, (cx, cy), axe, px = ligne[:5]
        verre = len(ligne) > 5
        if planche not in feuilles:
            a = np.array(Image.open(O + planche + ".jpg").convert("RGB")).astype(int)
            feuilles[planche] = (a, composantes(a))
        a, boites = feuilles[planche]
        k = a.shape[1] / 1056
        b = min(boites, key=lambda b: ((b[0] + b[2]) / 2 - cx * k) ** 2 + ((b[1] + b[3]) / 2 - cy * k) ** 2)
        im = decouper(a, b, verre)
        e = px * F / (im.width if axe == "w" else im.height)
        im = H.reduire_hd(im, max(1, round(im.width * e)), max(1, round(im.height * e)))
        im.save(HD + "v_%s.png" % ident)
        emprises[ident] = (-(-im.width // (16 * F)), -(-im.height // (16 * F)), im.width // F, im.height // F)
    for ident, (w, h, pw, ph) in emprises.items():
        print("%-18s %2dx%-2d px jeu  emprise %dx%d" % (ident, pw, ph, w, h))


def enseigne_boutique():
    """L'enseigne de la boutique : l'enseigne de bois vierge + une grosse gemme verte (un rubis) peinte sur la planche, pour qu'on voie que c'est un magasin."""
    ens = Image.open(HD + "v_enseigne.png").convert("RGBA")
    gem = Image.open(HD + "rubis_vert.png").convert("RGBA")
    h = round(ens.height * 0.46)
    gem = gem.resize((round(gem.width * h / gem.height), h), Image.LANCZOS)
    # la planche = la moitié basse de l'image (la potence est en haut)
    ens.alpha_composite(gem, (round(ens.width * 0.56 - gem.width / 2), round(ens.height * 0.64 - gem.height / 2)))
    ens.save(HD + "v_enseigne_boutique.png")
    print("enseigne_boutique", ens.size)


if __name__ == "__main__":
    jardin()
    decors()
    enseigne_boutique()
