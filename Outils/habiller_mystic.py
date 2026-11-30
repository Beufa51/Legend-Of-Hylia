"""HABILLE le héros du pack « Mystic Woods » (Game Endeavor, version gratuite : usage NON COMMERCIAL, pas de redistribution) avec l'armure du héros manga :
casque intégral bleu-acier (fente des yeux, aération) + grand cimier rouge, tunique grise, col brun, ceinture, pantalon sombre, bottes brunes,
BOUCLIER rond et LANCE. Les animations de repos et de marche du pack sont gardées telles quelles (seules les couleurs changent, le casque suit la tête) ;
le coup est refait en COUP DE LANCE (corps de repos + lance qui glisse / se tend), car l'épée du pack ne va plus avec la lance.
Entrée : Assets/Heros/sprites/characters/player.png (cases de 48 px) ; sortie : Assets/HD/heros_mystic_hd.png (même format que preparer_mystic.py :
6 colonnes x 13 lignes de cases de 192 px = x4 par Scale2x). Aperçu : python3 Outils/habiller_mystic.py apercu.png"""
import sys
import numpy as np
from PIL import Image, ImageOps

SRC = "Assets/Heros/sprites/characters/player.png"
DST = "Assets/HD/heros_mystic_hd.png"
C, F = 48, 4
CX = 24   # colonne du centre du personnage dans une case de 48

K = (0, 0, 0)
ACIER = [(176, 192, 212), (146, 164, 188), (118, 138, 164), (96, 114, 140), (76, 92, 118), (58, 70, 92), (40, 48, 66)]
ROUGE, ROUGE_OMBRE, ROUGE_CLAIR = (214, 48, 48), (150, 26, 34), (240, 96, 96)
BRUN, BRUN_SOMBRE, BRUN_CLAIR = (118, 80, 46), (86, 56, 32), (150, 104, 60)
TUNIQUE, TUNIQUE_OMBRE = (150, 150, 156), (112, 112, 120)
PANTALON, PANTALON_OMBRE = (70, 70, 78), (48, 48, 56)
OR = (222, 176, 64)
PEAU = (193, 172, 143)
BOIS, BOIS_SOMBRE = (126, 84, 46), (92, 58, 30)
HAMPE, HAMPE_CLAIRE = (150, 104, 60), (190, 140, 84)
FER, FER_CLAIR = (186, 196, 210), (236, 240, 246)

COULEURS = {(87, 58, 35): "H", (64, 39, 23): "D", (33, 17, 13): "d", (193, 172, 143): "S", (172, 123, 93): "s",
            (164, 168, 181): "G", (120, 126, 151): "g", (44, 101, 181): "B", (29, 67, 138): "b", (0, 0, 0): "K"}


def lire_case(im, ligne, col):
    return np.array(im.crop((col * C, ligne * C, (col + 1) * C, (ligne + 1) * C)))


def classes(a):
    h, w = a.shape[:2]
    c = np.full((h, w), ".", dtype="<U1")
    for y in range(h):
        for x in range(w):
            if a[y, x, 3] > 200:
                c[y, x] = COULEURS.get(tuple(int(v) for v in a[y, x, :3]), "?")
    return c


def pose(a, x, y, couleur):
    if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]:
        a[y, x] = (*couleur, 255)


def vide(a, x, y):
    return 0 <= y < a.shape[0] and 0 <= x < a.shape[1] and a[y, x, 3] < 200


def noir(a, x, y):
    """Pose un pixel noir (contour) seulement sur un pixel vide."""
    if vide(a, x, y):
        a[y, x] = (*K, 255)


def contour(a, masque, remplissage):
    """Pose `masque` avec remplissage(y, x) et un contour noir sur les pixels vides voisins."""
    h, w = masque.shape
    for y, x in zip(*np.nonzero(masque)):
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            yy, xx = y + dy, x + dx
            if 0 <= yy < h and 0 <= xx < w and not masque[yy, xx] and a[yy, xx, 3] < 200:
                a[yy, xx] = (*K, 255)
    for y, x in zip(*np.nonzero(masque)):
        a[y, x] = (*remplissage(y, x), 255)


# ----------------------------------------------------------------------------------------------------------------------
def habiller(a, vue, lance=True, bouclier=True):
    """Habille UNE image du pack (`vue` : bas, haut ou droite). Rend l'image habillée ; ne dessine pas la lance (voir ajouter_lance)."""
    a = a.copy()
    c = classes(a)
    cheveux = (c == "H") | (c == "D")
    ys = np.nonzero(cheveux.any(1))[0]
    haut = int(ys.min()) - 1             # rangée du contour du dessus de la tête
    bas_tete = haut + 12                 # dernière rangée de la tête (menton / nuque)
    tete = np.zeros(c.shape, bool)
    for y in range(haut + 1, bas_tete + 1):
        tete[y] = (c[y] != ".") & (c[y] != "K")
    xs = np.nonzero(tete.any(0))[0]
    x0, x1 = int(xs.min()), int(xs.max())
    yeux = [y for y in range(haut + 1, bas_tete + 1) if (c[y] == "d").any()]
    # --- casque : toute la tête devient de l'acier, ombré du haut-gauche vers le bas-droite
    for y, x in zip(*np.nonzero(tete)):
        t = (y - haut - 1) / 11.0
        u = (x - x0) / max(x1 - x0, 1)
        if vue == "haut" and False:
            pass
        k = 0 if (t < 0.25 and u < 0.7) else 1 if (t < 0.5 and u < 0.55) else 4 if (t > 0.8 or u > 0.88) else 3 if u > 0.62 else 2
        if abs(x - (x0 + x1) / 2.0) < 0.6 and t > 0.15 and vue != "droite":
            k = min(k + 1, 5)   # arête centrale
        a[y, x, :3] = ACIER[k]
    if vue != "haut":
        # fente des yeux (dans la zone de la peau), fentes d'aération sous elle, bord bas de la visière plus sombre
        peau = [(y, x) for y, x in zip(*np.nonzero(tete)) if c[y, x] in "Ssd"]
        if peau:
            py0 = min(p[0] for p in peau)
            ye = yeux[0] if yeux else py0 + 2
            sx0, sx1 = min(p[1] for p in peau), max(p[1] for p in peau)
            for x in range(sx0, sx1 + 1):
                if tete[ye, x]:
                    a[ye, x, :3] = ACIER[6]
            for x in range(sx0 + 1, sx1, 2):     # 3 petites fentes d'aération (1 px) sous la fente des yeux
                if tete[bas_tete - 3, x]:
                    a[bas_tete - 3, x, :3] = ACIER[5]
    for x in range(x0, x1 + 1):
        if tete[bas_tete, x]:
            a[bas_tete, x, :3] = ACIER[4]
    # --- cimier rouge
    cx = (x0 + x1) // 2
    m = np.zeros(c.shape, bool)
    if vue in ("bas", "droite"):
        sens = 1 if vue == "bas" else -1       # de profil il file vers l'ARRIÈRE (à gauche pour un héros tourné vers la droite)
        pente = 0.3 if vue == "bas" else 0.5
        for k, w in enumerate([4, 4, 3, 3, 2, 1]):
            g = cx - w // 2 + int(round(sens * k * pente))
            for x in range(g, g + w):
                if 0 <= haut - k < c.shape[0]:
                    m[haut - k, x] = True
        gauche, droite = {}, {}
        for y, x in zip(*np.nonzero(m)):
            gauche[y] = min(gauche.get(y, 999), x)
            droite[y] = max(droite.get(y, -1), x)
        ombre_a_droite = sens > 0
        contour(a, m, lambda y, x: ROUGE_OMBRE if x == (droite[y] if ombre_a_droite else gauche[y])
                else (ROUGE_CLAIR if x == (gauche[y] if ombre_a_droite else droite[y]) and haut - 8 <= y <= haut - 1 else ROUGE))
    else:   # de dos : une traînée rouge le long du casque + un bouquet au sommet
        for y in range(haut - 2, haut + 9):
            w = 3 if y < haut + 3 else 2 if y < haut + 6 else 1
            for x in range(cx - w // 2, cx - w // 2 + w):
                m[y, x] = True
        contour(a, m, lambda y, x: ROUGE_OMBRE if x > cx else ROUGE)
    # --- corps : tunique grise, col brun, ceinture, pantalon sombre, bottes brunes
    corps = np.zeros(c.shape, bool)
    corps[bas_tete + 1:] = True
    rec = {"G": TUNIQUE, "g": TUNIQUE_OMBRE, "B": PANTALON, "b": PANTALON_OMBRE, "H": BRUN, "D": BRUN_SOMBRE}
    for y, x in zip(*np.nonzero(corps & (c != ".") & (c != "K"))):
        if c[y, x] in rec:
            a[y, x, :3] = rec[c[y, x]]
    pantalon = [y for y in range(bas_tete + 1, c.shape[0]) if ((c[y] == "B") | (c[y] == "b")).any()]
    if pantalon:   # 1re rangée de pantalon = ceinture, avec une boucle dorée au centre (de face)
        yb = pantalon[0]
        for x in range(c.shape[1]):
            if c[yb, x] in "Bb":
                a[yb, x, :3] = BRUN_SOMBRE
        if vue == "bas":
            bx = [x for x in range(c.shape[1]) if c[yb, x] in "Bb"]
            if bx:
                pose(a, bx[len(bx) // 2], yb, OR)
    # --- bouclier rond côté « bras gauche » du héros
    if bouclier:
        yc = bas_tete + 2
        xc = [x for x in range(c.shape[1]) if c[bas_tete + 2, x] not in (".", "K")]
        if xc:
            if vue == "bas":
                bx = max(xc) - 1
            elif vue == "haut":
                bx = min(xc) - 4
            else:
                bx = min(xc) - 3          # de profil : le bouclier dépasse derrière le dos
            masque = np.zeros(c.shape, bool)
            for j, (gauche, largeur) in enumerate([(1, 3), (0, 5), (0, 5), (0, 5), (0, 5), (1, 3)]):
                masque[yc + j, bx + gauche: bx + gauche + largeur] = True
            if vue == "droite":   # derrière le corps : on ne recouvre pas le personnage
                masque &= (a[..., 3] < 200)
            def tissu(y, x):
                if not masque[y - 1, x] or not masque[y + 1, x] or not masque[y, x - 1] or not masque[y, x + 1]:
                    return ACIER[2]
                return FER_CLAIR if (y == yc + 2 and x == bx + 2) else (BOIS_SOMBRE if x == bx + 2 else BOIS)
            contour(a, masque, tissu)
    return a, haut, (x0, x1), bas_tete


def ajouter_lance(a, vue, haut, x0, x1, bas_tete, glisse=0, tendue=0):
    """Dessine la lance : tenue droite à côté du corps (repos, marche) ; `glisse` = décalage (px) le long de la lance (coup vers le bas / le haut) ;
    `tendue` > 0 = lance couchée vers la droite (coup de profil), la pointe à `tendue` px devant le corps."""
    if vue == "droite" and tendue:
        yh = bas_tete + 2
        xm = x1 + 1                      # devant le corps
        pose(a, xm - 1, yh, PEAU)       # la main qui tient la lance
        pose(a, xm, yh, PEAU)
        for dx in range(1, tendue):
            pose(a, xm + dx, yh, HAMPE if dx % 2 else HAMPE_CLAIRE)
            noir(a, xm + dx, yh + 1)
            noir(a, xm + dx, yh - 1)
        noir(a, xm + 1, yh + 1)
        for j, w in enumerate([3, 3, 2, 1]):   # pointe de fer, plus longue
            for i in range(w):
                pose(a, xm + tendue + j, yh - w // 2 + i, FER_CLAIR if i == 0 and j == 1 else FER)
            noir(a, xm + tendue + j, yh - w // 2 - 1)
            noir(a, xm + tendue + j, yh - w // 2 + w)
        noir(a, xm + tendue + 4, yh)
        return
    if vue == "droite":
        xs = x1 - 1   # de profil, tenue contre le corps, devant lui
    elif vue == "bas":
        xs = x0 + 1   # collée au bras, la main dessus
    else:
        xs = x1 - 1
    y_pointe = haut - 1 + glisse
    y_pied = bas_tete + 7 + glisse
    for y in range(y_pointe + 5, y_pied):
        pose(a, xs, y, HAMPE if (y % 2) else HAMPE_CLAIRE)
        noir(a, xs - 1, y)
        noir(a, xs + 1, y)
    pose(a, xs, y_pied, K)
    for j, w in enumerate([1, 3, 3, 3, 2]):   # pointe
        for i in range(w):
            pose(a, xs - w // 2 + i, y_pointe + j, FER if i else FER_CLAIR)
    pose(a, xs, y_pointe - 1, K)
    for j, w in enumerate([1, 3, 3, 3, 2]):
        noir(a, xs - w // 2 - 1, y_pointe + j)
        noir(a, xs - w // 2 + w, y_pointe + j)
    # poing sur la hampe
    yg = bas_tete + 3
    for x in range(min(xs, x0 - 1), max(xs, x1 + 1) + 1):
        if a[yg, x, 3] < 200 and abs(x - xs) <= 2 and vue != "droite":
            pose(a, x, yg, PEAU)
    pose(a, xs, yg, PEAU)


def scale2x(a):
    """Scale2x (EPX) : double un pixel art en ARRONDISSANT les marches d'escalier."""
    h, w = a.shape[:2]
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode="edge")
    P, A, D, Cc, B = a, p[0:h, 1:w + 1], p[2:h + 2, 1:w + 1], p[1:h + 1, 0:w], p[1:h + 1, 2:w + 2]
    eq = lambda x, y: (x == y).all(-1)
    diff = ~eq(Cc, B) & ~eq(A, D)
    s = np.zeros((h * 2, w * 2, a.shape[2]), a.dtype)
    s[0::2, 0::2] = np.where((eq(Cc, A) & diff)[..., None], A, P)
    s[0::2, 1::2] = np.where((eq(A, B) & diff)[..., None], B, P)
    s[1::2, 0::2] = np.where((eq(Cc, D) & diff)[..., None], Cc, P)
    s[1::2, 1::2] = np.where((eq(B, D) & diff)[..., None], D, P)
    return s


def agrandir(a):
    return Image.fromarray(scale2x(scale2x(a)), "RGBA")


def decaler(a, dx, dy):
    sortie = np.zeros_like(a)
    h, w = a.shape[:2]
    ys, xs = slice(max(dy, 0), h + min(dy, 0)), slice(max(dx, 0), w + min(dx, 0))
    yo, xo = slice(max(-dy, 0), h + min(-dy, 0)), slice(max(-dx, 0), w + min(-dx, 0))
    sortie[ys, xs] = a[yo, xo]
    return sortie


def fabriquer():
    im = Image.open(SRC).convert("RGBA")
    lignes = {"repos": {"bas": 0, "droite": 1, "haut": 2}, "marche": {"bas": 3, "droite": 4, "haut": 5}}
    cases = {}   # (ligne de sortie, colonne) -> image habillée 48x48
    sortie_lignes = {("repos", "bas"): 0, ("repos", "droite"): 1, ("repos", "haut"): 2, ("marche", "bas"): 3, ("marche", "droite"): 4,
                     ("marche", "haut"): 5, ("attaque", "bas"): 6, ("attaque", "droite"): 7, ("attaque", "haut"): 8, ("touche", "bas"): 9,
                     ("repos", "gauche"): 10, ("marche", "gauche"): 11, ("attaque", "gauche"): 12}
    for (anim, d), ligne in sortie_lignes.items():
        if d == "gauche":
            continue
        vue = {"bas": "bas", "droite": "droite", "haut": "haut"}[d]
        for col in range(6):
            if anim in ("repos", "marche"):
                src = lire_case(im, lignes[anim][d], col)
                a, haut, (x0, x1), bt = habiller(src, vue)
                ajouter_lance(a, vue, haut, x0, x1, bt)
            elif anim == "attaque":
                if col >= 4:
                    continue
                src = lire_case(im, lignes["repos"][d], 0)
                a, haut, (x0, x1), bt = habiller(src, vue)
                if d == "droite":
                    tendue = [2, 9, 11, 4][col]
                    a = decaler(a, [0, 1, 2, 1][col], 0)
                    ajouter_lance(a, vue, haut, x0 + [0, 1, 2, 1][col], x1 + [0, 1, 2, 1][col], bt, tendue=tendue)
                else:
                    glisse = [0, 4, 7, 2][col] * (1 if d == "bas" else -1)
                    ajouter_lance(a, vue, haut, x0, x1, bt, glisse=glisse)
                    a = decaler(a, 0, [0, 1, 1, 0][col] * (1 if d == "bas" else -1))
            else:   # touché : le héros de face, secoué (2 images)
                if col >= 2:
                    continue
                src = lire_case(im, 0, 0)
                a, haut, (x0, x1), bt = habiller(src, "bas")
                ajouter_lance(a, "bas", haut, x0, x1, bt)
                a = decaler(a, [-1, 1][col], 0)
            cases[(ligne, col)] = a
    # lignes de gauche = droite retournée
    for anim, ldroite, lgauche in (("repos", 1, 10), ("marche", 4, 11), ("attaque", 7, 12)):
        for col in range(6):
            if (ldroite, col) in cases:
                cases[(lgauche, col)] = np.ascontiguousarray(cases[(ldroite, col)][:, ::-1])
    sortie = Image.new("RGBA", (6 * C * F, 13 * C * F), (0, 0, 0, 0))
    for (ligne, col), a in cases.items():
        sortie.paste(agrandir(a), (col * C * F, ligne * C * F))
    sortie.save(DST, optimize=True)
    print(DST, sortie.size)
    return cases


if __name__ == "__main__":
    sys.path.insert(0, "Outils")
    cases = fabriquer()
    if len(sys.argv) > 1:
        ordre = [(0, 0), (1, 0), (2, 0), (3, 1), (4, 1), (5, 1), (6, 0), (6, 1), (6, 2), (6, 3), (7, 0), (7, 1), (7, 2), (7, 3), (8, 1), (8, 2), (12, 1)]
        zone = (8, 2, 44, 46)
        w, h = zone[2] - zone[0], zone[3] - zone[1]
        S = 6
        fond = Image.new("RGBA", (len(ordre) * w * S, h * S), (70, 110, 70, 255))
        for i, k in enumerate(ordre):
            if k in cases:
                p = Image.fromarray(cases[k], "RGBA").crop(zone).resize((w * S, h * S), Image.NEAREST)
                fond.alpha_composite(p, (i * w * S, 0))
        fond.crop((0, 0, 9 * w * S, h * S)).save(sys.argv[1])
        fond.crop((9 * w * S, 0, len(ordre) * w * S, h * S)).save(sys.argv[1].replace(".png", "_b.png"))
