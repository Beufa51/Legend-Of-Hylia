"""PORTES NOIRES des maisons (comme dans Zelda) : écrit pour chaque maison une variante v_maison_<n>_noire.png (l'original à porte de bois reste pour les portes FERMÉES) où l'on remplace la porte de bois de chaque maison par une ouverture sombre (embrasure
bleu-nuit presque noire, linteau d'ombre en haut, seuil de pierre en bas). La porte est repérée comme la région « bois » entourée de
l'anneau de pierre grise, au-dessus de la case de porte (colonne 2 de l'emprise). À lancer APRÈS traiter_hd.py et rogner_grange.py."""
import numpy as np
from PIL import Image
from scipy import ndimage

HD = "Assets/HD/"
# nom : (largeur d'emprise en cases, colonne de la porte)
MAISONS = {"orange": (8, 2), "bleue": (5, 2), "rouge": (5, 2), "chaume": (5, 2), "caserne": (8, 3), "pierre": (8, 3), "bois": (6, 2)}


def _retirer_banniere(a, x0, x1, source_haut, miroir_bas):
    """Retire une bannière (corps rouge + tringle) de la zone x0..x1 : renvoie (image sans bannière, pixels de la bannière {(y, x): rgba}).
    Le mur laissé vide : en haut (y < 164) un morceau de mur propre pris à `x + source_haut`, en bas l'anneau de pierre en miroir
    (si miroir_bas) autour de l'axe de la porte, sinon le même morceau de mur."""
    h, w = a.shape[:2]
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    rouge = ((r > g + 90) & (g < 90)) | ((r > 200) & (g > 120) & (b < 90))
    zone = np.zeros((h, w), bool)
    zone[124:222, x0:x1] = True
    corps = ndimage.binary_dilation(rouge & zone, iterations=2) & zone
    tige = np.zeros((h, w), bool)
    sel = (abs(r - g) < 45) & (abs(g - b) < 45) & (r > 70) & (r < 252)
    tige[124:144, x0:x1] = sel[124:144, x0:x1]
    masque = (corps | ndimage.binary_dilation(tige, iterations=1)) & (a[..., 3] > 0)
    masque |= ndimage.binary_dilation(masque, iterations=2) & zone & (r < 120) & (g < 80)
    sortie = a.copy()
    ys, xs = np.nonzero(ndimage.binary_dilation(masque, iterations=2) & zone)
    for y, x in zip(ys, xs):
        if y >= 164 and miroir_bas:
            sortie[y, x] = a[y, int(round(285 - x))]
        else:
            sortie[y, x] = a[y, x + source_haut]
    ys, xs = np.nonzero(masque)
    return sortie, {(y, x): a[y, x].copy() for y, x in zip(ys, xs)}


def recentrer_caserne(a):
    """Dans l'image d'origine l'arche de la grande porte est décalée à gauche de l'axe de la façade. On la remet AU MILIEU (axe x = 195)
    avec une bannière de chaque côté : bannières retirées, arche déplacée de +53 px (le mur laissé vide est refait avec un morceau de mur
    propre pris à droite), bannières reposées symétriquement."""
    h, w = a.shape[:2]
    a, gauche = _retirer_banniere(a, 84, 150, 230, True)
    a, droite = _retirer_banniere(a, 244, 300, 60, False)
    bloc = a[160:h, 58:228].copy()
    for y in range(160, h):
        for x in range(58, 111):
            a[y, x] = a[y, x + 242]
    a[160:h, 111:281] = bloc
    for pixels, dx in ((gauche, -50), (droite, 54)):
        for (y, x), v in pixels.items():
            a[y, x + dx] = v
    return a


def porte_deja_centree(a):
    """Vrai si l'arche est déjà à l'axe (pas de bois de porte à x = 142, mais à x = 195)."""
    h = a.shape[0]
    def bois(x):
        r, g, b = a[h - 40, x, :3]
        return r > g + 12 and r > b + 30 and r < 215
    return bois(195) and not bois(142)


def grande_porte(nom):
    """La caserne a une grande porte à deux battants en arc, en partie cachée par une bannière : forme dessinée à la main."""
    p = HD + "v_maison_%s.png" % nom
    sortie = HD + "v_maison_%s_noire.png" % nom
    a = np.array(Image.open(p).convert("RGBA")).astype(int)
    if not porte_deja_centree(a):
        a = recentrer_caserne(a)
        Image.fromarray(a.astype(np.uint8), "RGBA").save(p)   # la version à porte de bois est aussi recentrée
    cx, rx, ry, ressaut, bas = 195.5, 60.0, 22.0, 206, 272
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
