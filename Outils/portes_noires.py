"""PORTES NOIRES des maisons (comme dans Zelda) : écrit pour chaque maison une variante v_maison_<n>_noire.png (l'original à porte de bois reste pour les portes FERMÉES) où l'on remplace la porte de bois de chaque maison par une ouverture sombre (embrasure
bleu-nuit presque noire, linteau d'ombre en haut, seuil de pierre en bas). La porte est repérée comme la région « bois » entourée de
l'anneau de pierre grise, au-dessus de la case de porte (colonne 2 de l'emprise). À lancer APRÈS traiter_hd.py et rogner_grange.py."""
import numpy as np
from PIL import Image
from scipy import ndimage

HD = "Assets/HD/"
# nom : (largeur d'emprise en cases, colonne de la porte)
MAISONS = {"orange": (8, 2), "bleue": (5, 2), "rouge": (5, 2), "chaume": (5, 2), "caserne": (8, 3), "pierre": (8, 3), "bois": (6, 2)}


def deplacer_banniere(a, dx=-76):
    """La bannière de gauche pendait devant l'ouverture noire : on la décale sur le mur de gauche. Le mur laissé vide est reconstitué :
    en haut par un morceau de mur propre pris à droite, en bas par l'anneau de pierre de l'arche (symétrique autour de la porte)."""
    h, w = a.shape[:2]
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    rouge = ((r > g + 90) & (g < 90)) | ((r > 200) & (g > 120) & (b < 90))
    zone = np.zeros((h, w), bool)
    zone[124:222, 84:150] = True
    corps = ndimage.binary_dilation(rouge & zone, iterations=2) & zone
    tige = np.zeros((h, w), bool)
    sel = (abs(r - g) < 45) & (abs(g - b) < 45) & (r > 70) & (r < 252)
    tige[124:144, 84:150] = sel[124:144, 84:150]
    masque = (corps | ndimage.binary_dilation(tige, iterations=1)) & (a[..., 3] > 0)
    # contour sombre de la bannière : on l'ajoute (pixels foncés voisins du corps rouge)
    masque |= ndimage.binary_dilation(masque, iterations=2) & zone & (r < 120) & (g < 80)
    sortie = a.copy()
    cx = 142.5
    zone_restau = ndimage.binary_dilation(masque, iterations=2) & zone
    ys, xs = np.nonzero(zone_restau)
    for y, x in zip(ys, xs):
        if y >= 164:
            sortie[y, x] = a[y, int(round(2 * cx - x))]
        else:
            sortie[y, x] = a[y, x + 230]
    ys, xs = np.nonzero(masque)
    for y, x in zip(ys, xs):
        if 0 <= x + dx < w:
            sortie[y, x + dx] = a[y, x]
    return sortie


def grande_porte(nom):
    """La caserne a une grande porte à deux battants en arc, en partie cachée par une bannière : forme dessinée à la main."""
    p = HD + "v_maison_%s.png" % nom
    sortie = HD + "v_maison_%s_noire.png" % nom
    a = np.array(Image.open(p).convert("RGBA")).astype(int)
    cx, rx, ry, ressaut, bas = 142.5, 60.0, 22.0, 206, 272
    a = deplacer_banniere(a)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    h = a.shape[0]
    for y in range(184, min(bas, h - 1) + 1):
        if y >= ressaut:
            demi = rx
        else:
            demi = rx * (1 - ((ressaut - y) / ry) ** 2) ** 0.5
        t = (y - 184) / (bas - 184)
        for x in range(int(cx - demi), int(cx + demi) + 1):
            c = (10 + 10 * t, 10 + 12 * t, 24 + 20 * t)
            if y >= bas - 5:
                c = (150, 140, 120) if y < bas - 2 else (110, 102, 88)
            a[y, x, :3] = c
            a[y, x, 3] = 255
    Image.fromarray(a.astype(np.uint8), "RGBA").save(sortie)
    print(nom, "grande porte dessinée")


def traiter(nom, emprise, col):
    p = HD + "v_maison_%s.png" % nom
    sortie = HD + "v_maison_%s_noire.png" % nom
    im = Image.open(p).convert("RGBA")
    a = np.array(im).astype(int)
    h, w = a.shape[:2]
    cx = int(round(w / 2 - emprise * 24 + (col + 0.5) * 48))
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    bois = (al > 200) & (r > g + 12) & (r > b + 30) & (r < 252)
    # graine : un pixel de bois proche du centre de la porte, dans les 60 px du bas
    graine = None
    for y in range(h - 14, h - 70, -1):
        if bois[y, cx]:
            graine = (y, cx)
            break
    if graine is None:
        print(nom, ": porte non trouvée")
        return
    lab, _ = ndimage.label(ndimage.binary_opening(bois, iterations=1))
    k = lab[graine]
    if k == 0:
        print(nom, ": graine hors région")
        return
    m = lab == k
    m = ndimage.binary_fill_holes(ndimage.binary_closing(m, iterations=3))
    for y in range(h):                                  # remplit chaque rangée d'un bord à l'autre (poignée, reflets)
        xx = np.nonzero(m[y])[0]
        if len(xx):
            m[y, xx.min():xx.max() + 1] = True
    ys, xs = np.nonzero(m)
    print(nom, "porte", xs.min(), xs.max(), ys.min(), ys.max(), "taille", m.sum())
    if m.sum() > 9000 or (xs.max() - xs.min()) > 110:
        print(nom, ": région trop grande, ignorée")
        return
    # ouverture sombre : dégradé du haut (très sombre) vers le bas (un peu plus clair), léger bord éclairé à gauche
    y0, y1 = ys.min(), ys.max()
    x0, x1 = xs.min(), xs.max()
    out = a.copy()
    for y, x in zip(ys, xs):
        t = (y - y0) / max(1, y1 - y0)
        c = np.array([10 + 10 * t, 10 + 12 * t, 24 + 20 * t])
        if x - x0 < 3:
            c = c + 10
        out[y, x, :3] = c
        out[y, x, 3] = 255
    # seuil de pierre : 4 px clairs au bas de l'ouverture
    for y in range(max(y0, y1 - 5), y1 + 1):
        for x in range(x0, x1 + 1):
            if m[y, x]:
                out[y, x, :3] = (150, 140, 120) if y < y1 - 2 else (110, 102, 88)
    Image.fromarray(out.astype(np.uint8), "RGBA").save(sortie)


for n, (e, c) in MAISONS.items():
    if n in ("caserne", "pierre"):
        grande_porte(n)
    else:
        traiter(n, e, c)
