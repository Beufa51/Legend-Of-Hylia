"""Donne un CASQUE DE GARDE au héros « Tiny Questers » : sur chaque image de Assets/Heros/heros_tiny.png, les cheveux bruns deviennent
de l'acier (même ombrage), une visière sombre marque le front, un nasal descend sur le visage (vue de face) et un cimier rouge
orne le dessus. Écrit Assets/Heros/heros_tiny_casque.png (même format) ; `preparer_tiny_hd.py` le préfère s'il existe.
À lancer APRÈS preparer_tiny.py, AVANT preparer_tiny_hd.py.   Aperçu : python3 Outils/casque_heros.py apercu.png"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

SRC = "Assets/Heros/heros_tiny.png"
DST = {"base": "Assets/Heros/heros_tiny_casque.png", "or": "Assets/Heros/heros_tiny_or.png"}   # acier + cimier rouge / armure et casque dorés
C = 128
# vue de chaque ligne de la feuille : F = face, D = dos, G = gauche, R = droite
VUES = "FDFDGRFDGRF"
ACIER_BASE = ACIER = [(176, 192, 212), (146, 164, 188), (118, 138, 164), (96, 114, 140), (76, 92, 118), (58, 70, 92), (40, 48, 66)]   # acier BLEUTÉ du héros manga
ARGENT = [(206, 211, 224), (170, 176, 194), (132, 138, 158)]       # cheveux gris argenté qui dépassent sous le casque
BRUN_COL = [(132, 88, 52), (104, 66, 38), (78, 48, 28)]            # col, bottes (cuir brun)
ROUGE_CLAIR = (240, 96, 96)
HAIR = np.array([(161, 97, 57), (146, 92, 49), (139, 82, 47), (117, 74, 40), (116, 65, 36), (88, 53, 25), (71, 43, 20)])
SOURCE_PEAU = [(252, 203, 159), (244, 171, 119), (209, 131, 87)]
ROUGE, ROUGE_OMBRE, NOIR = (214, 48, 48), (150, 26, 34), (10, 7, 7)
OR = [(240, 222, 160), (222, 196, 124), (200, 170, 96), (170, 138, 72), (130, 102, 54), (94, 72, 40), (66, 50, 30)]   # or pâle, bronze
MAILLE = [(150, 168, 188), (118, 136, 160), (92, 108, 132), (66, 80, 104)]   # mailles bleu-gris des manches
MARINE = [(52, 56, 88), (36, 40, 66), (24, 26, 46)]                           # short sombre
POINTE, POINTE_CLAIRE, POINTE_OMBRE = (214, 138, 40), (250, 204, 96), (150, 92, 24)   # pointe du casque
VISAGE_GEMINI = int(__import__("os").environ.get("VISAGE", "-1"))   # -1 = yeux d'origine de 2 px (comme de profil) + trait de bouche ; 0 neutre ... 5 concentré = visages de la planche originaux/visages.png
_VISAGES = []


def masque_visage(k, w, h):
    """Le visage numéro k de la planche Gemini (6 visages, fond magenta) : masque des traits sombres, réduit à w x h pixels (moyenne par zone, seuil 40 %)."""
    if not _VISAGES:
        im = np.array(Image.open("Assets/Gemini/originaux/visages.png").convert("RGB")).astype(int)
        peau = (abs(im[..., 0] - 250) < 25) & (abs(im[..., 1] - 200) < 30) & (abs(im[..., 2] - 150) < 35)
        lab, n = ndimage.label(ndimage.binary_closing(peau, iterations=3))
        boites = sorted([o for o in ndimage.find_objects(lab) if o[0].stop - o[0].start > 150], key=lambda o: (o[0].start // 200, o[1].start))
        for o in boites:
            _VISAGES.append(((im[o[0], o[1]].sum(-1) < 200).astype(np.float32)))
    petit = Image.fromarray((_VISAGES[k] * 255).astype(np.uint8)).resize((w, h), Image.BOX)
    return np.array(petit) > 100


OR_CIMIER, OR_CIMIER_OMBRE = (255, 226, 96), (196, 140, 36)
BOUCHE, YEUX = (122, 62, 52), (44, 26, 28)


def est_brun(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    return (a[..., 3] > 200) & (r > g) & (g > b) & (r - b >= 28) & (r <= 205) & (g <= 135)


def redessiner_visage(a, visage, vue_face=True):
    """Efface la « barre » plate qui servait de bouche, dessine un petit sourire, et donne aux yeux (points isolés de 1 px) 2 px de haut."""
    ys, xs = np.nonzero(visage)
    fx0, fx1, fy0, fy1 = xs.min(), xs.max(), ys.min(), ys.max()
    PEAU = (252, 203, 159)
    claire = visage & (a[..., :3] == PEAU).all(-1)
    # traits du visage : ceux de la planche Gemini (vue de face), placés dans la zone de peau sous la visière
    if vue_face and VISAGE_GEMINI >= 0:
        yeux_existants = [(y, x) for y in range(fy0, fy1 + 1) for x in range(fx0 + 1, fx1) if a[y, x, 3] > 200 and int(a[y, x, :3].max()) < 70 and visage[y - 1, x] and visage[y + 1, x] and visage[y, x - 1] and visage[y, x + 1]]
        for y, x in yeux_existants:
            a[y, x, :3] = PEAU
        # la zone du dessin = la peau visible : on retire la bande du menton (2 dernières rangées) et on garde la largeur de la face
        hauteur = max(fy1 - fy0 - 1, 4)
        largeur = fx1 - fx0 + 1
        trait = masque_visage(VISAGE_GEMINI, largeur, hauteur + 1)
        for j in range(trait.shape[0]):
            for i in range(trait.shape[1]):
                if trait[j, i] and visage[fy0 + j, fx0 + i]:
                    a[fy0 + j, fx0 + i, :3] = YEUX
    else:
        for y in range(fy0 + 1, fy1):
            for x in range(fx0 + 1, fx1):
                if a[y, x, 3] > 200 and int(a[y, x, :3].max()) < 70 and visage[y - 1, x] and visage[y + 1, x] and visage[y, x - 1] and visage[y, x + 1]:
                    a[y, x, :3] = YEUX
                    a[y + 1, x, :3] = YEUX
    # bouche : petit morceau de peau foncée entouré de peau claire (largeur 2 à 6, hauteur <= 2), pas la bande du menton
    foncee = visage & (((a[..., :3] == (209, 131, 87)).all(-1)) | ((a[..., :3] == (244, 171, 119)).all(-1)))
    lab, n = ndimage.label(foncee)
    bouche = None
    for i in range(1, n + 1):
        yy, xx = np.nonzero(lab == i)
        l, h = xx.max() - xx.min() + 1, yy.max() - yy.min() + 1
        if 2 <= l <= 6 and h <= 2 and yy.max() < fy1 - 1 and claire[yy.min() - 1, xx.min():xx.max() + 1].any() and claire[yy.max() + 1, xx.min():xx.max() + 1].any():
            bouche = (int(round(xx.mean())), int(round(yy.mean())))
            for y, x in zip(yy, xx):
                a[y, x, :3] = PEAU
            break
    # bouche : un petit trait horizontal sombre (3 px de face, 2 px de profil), visible mais sans sourire
    if bouche is not None:
        mx, my = bouche
        largeur = 3 if vue_face else 2
        for dx in range(-(largeur // 2), largeur - largeur // 2):
            a[my, mx + dx, :3] = BOUCHE


def doree_armure(a, visage, tete):
    """Style « garde doré » : plastron or pâle, mailles bleu-gris sur les côtés, short marine, jambières dorées (même ombrage que le gris d'origine)."""
    x0, x1, y1 = tete
    if visage is not None:
        ys, xs = np.nonzero(visage)
        x0, x1, y1 = xs.min() - 1, xs.max() + 1, max(ys.max(), y1)
    for y in range(y1 + 1, y1 + 15):
        for x in range(x0 - 1, x1 + 2):
            r, g, b = (int(v) for v in a[y, x, :3])
            if not (a[y, x, 3] > 200 and abs(r - g) <= 5 and abs(g - b) <= 5 and 30 <= r <= 190):
                continue
            k = 0 if r > 130 else 1 if r > 100 else 2 if r > 85 else 3 if r > 60 else 4
            dy = y - y1
            cote = x <= x0 or x >= x1
            if dy <= 6:    # buste
                a[y, x, :3] = MAILLE[min(k, 3)] if cote else OR[min(k, 5)]
            elif dy <= 9:  # short
                a[y, x, :3] = MARINE[min(max(k - 1, 0), 2)]
            else:          # jambières
                a[y, x, :3] = OR[min(k + 1, 5)]


def dessiner(a, masque, couleur):
    """Pose `masque` (booléens) avec couleur(y, x) et un contour noir sur les pixels vides voisins."""
    contour = ndimage.binary_dilation(masque, structure=ndimage.generate_binary_structure(2, 1)) & ~masque & (a[..., 3] < 200)
    a[contour] = (*NOIR, 255)
    for y, x in zip(*np.nonzero(masque)):
        a[y, x] = (*couleur(y, x), 255)


def plume_manga(a, vue, cx, y0, y1):
    """Le grand cimier rouge du héros manga : une plume haute qui se recourbe (face), une traînée le long du dos (dos), une longue queue qui flotte (profil)."""
    m = np.zeros(a.shape[:2], bool)
    def px(x, y):
        if 0 <= y < m.shape[0] and 0 <= x < m.shape[1]:
            m[y, x] = True
    if vue in "FGR":   # de face et de 3/4 : plume haute qui se recourbe (vers l'arrière de la tête en 3/4)
        sens = 1 if vue == "F" else (1 if vue == "G" else -1)
        pente = 0.4 if vue == "F" else 0.65
        largeurs = [6, 6, 6, 5, 5, 4, 3, 2, 1]
        for k, w in enumerate(largeurs):
            g = cx - w // 2 + int(round(sens * k * pente))
            for x in range(g, g + w):
                px(x, y0 - 1 - k)
        gauche, droite = {}, {}
        for y, x in zip(*np.nonzero(m)):
            gauche[y] = min(gauche.get(y, 999), x)
            droite[y] = max(droite.get(y, -1), x)
        def col(y, x):
            if x == (droite[y] if sens > 0 else gauche[y]): return ROUGE_OMBRE
            if x == (gauche[y] if sens > 0 else droite[y]) and y0 - 8 <= y <= y0 - 2: return ROUGE_CLAIR
            return ROUGE
        dessiner(a, m, col)
    elif vue == "D":
        for y in range(y0 - 3, y0 + int((y1 - y0) * 0.72) + 1):
            w = 3 if y < y0 + 2 else 2 if y < y0 + 4 else 1
            for x in range(cx - w // 2, cx - w // 2 + w):
                px(x, y)
        dessiner(a, m, lambda y, x: ROUGE_OMBRE if x > cx else ROUGE)


def fentes_visiere(a, vue, cheveux, x0, x1, y0, y1):
    """Les fentes verticales sombres de la visière (1 px de large, 3 px de haut), comme sur le dessin manga."""
    cx = (x0 + x1) // 2
    if vue == "F":
        xs = list(range(x0 + 2, x1 - 1, 2))
    elif vue == "R":
        xs = list(range(cx + 1, x1 - 1, 2))
    else:
        xs = list(range(x0 + 2, cx, 2))
    for x in xs:
        for y in range(max(y0 + 2, y1 - 4), y1 - 1):
            if cheveux[y, x]:
                a[y, x, :3] = ACIER_BASE[6]


def frange_argent(a, visage, vue_face):
    """Cheveux gris argentés : une frange en dents de scie au-dessus des yeux et les pattes sur les côtés du visage."""
    ys, xs = np.nonzero(visage)
    fx0, fx1, fy0 = xs.min(), xs.max(), ys.min()
    for x in range(fx0, fx1 + 1):
        if visage[fy0, x]:
            if vue_face and (x - fx0) % 3 == 1:
                a[fy0, x, :3] = ARGENT[1]
            elif vue_face:
                a[fy0, x, :3] = ARGENT[0] if (x - fx0) % 3 == 2 else ARGENT[2]
    for y in range(fy0, fy0 + 3):
        for x in (fx0, fx1):
            if visage[y, x] and vue_face:
                a[y, x, :3] = ARGENT[1]


def visiere_baissee(a, visage, vue):
    """Casque INTÉGRAL : la visière est baissée, le visage disparaît sous l'acier (mêmes tons que la calotte), avec une fente pour les yeux
    et quelques fentes d'aération verticales, comme sur le dessin manga."""
    ys, xs = np.nonzero(visage)
    fx0, fx1, fy0, fy1 = xs.min(), xs.max(), ys.min(), ys.max()
    h, w = fy1 - fy0 + 1, fx1 - fx0 + 1
    for y, x in zip(ys, xs):
        t, u = (y - fy0) / max(h - 1, 1), (x - fx0) / max(w - 1, 1)
        k = 1 if (u < 0.4 and t < 0.5) else 2 if u < 0.72 else 3
        if y == fy1: k = 4     # bord bas de la visière
        a[y, x, :3] = ACIER[k]
    avant = (lambda x: True) if vue == "F" else ((lambda x: x < (fx0 + fx1) / 2 + 1) if vue == "G" else (lambda x: x > (fx0 + fx1) / 2 - 1))
    oeil = fy0 + max(1, int(h * 0.3))
    for x in range(fx0 + 1, fx1):                         # fente des yeux : 2 rangées sombres
        if visage[oeil, x] and avant(x):
            a[oeil, x, :3] = ACIER[6]
            if visage[oeil + 1, x]:
                a[oeil + 1, x, :3] = ACIER[5]
    for x in range(fx0 + 2, fx1 - 1, 2):                   # fentes d'aération
        for y in (fy0 + int(h * 0.62), fy0 + int(h * 0.62) + 1):
            if y < fy1 and visage[y, x] and avant(x):
                a[y, x, :3] = ACIER[6]


def col_et_bottes(a, x0, x1, haut, base):
    """Col brun sous le menton (les 2 premières rangées de tunique grise) et bottes brunes (les 3 dernières rangées utiles)."""
    for y in range(haut, haut + 2):
        for x in range(x0 - 1, x1 + 2):
            r, g, b = (int(v) for v in a[y, x, :3])
            if a[y, x, 3] > 200 and abs(r - g) <= 6 and abs(g - b) <= 6 and 60 <= r <= 200:
                a[y, x, :3] = BRUN_COL[0] if y == haut else BRUN_COL[1]
    ys, xs = np.nonzero((a[..., 3] > 200) & (a[..., :3].max(-1) > 45))
    colonne = (xs >= x0 - 3) & (xs <= x1 + 3)
    if colonne.any():
        bas = ys[colonne].max()
        for y in range(bas - 2, bas + 1):
            for x in range(x0 - 3, x1 + 4):
                r, g, b = (int(v) for v in a[y, x, :3])
                if a[y, x, 3] > 200 and abs(r - g) <= 8 and abs(g - b) <= 8 and 40 <= r <= 200:
                    a[y, x, :3] = BRUN_COL[min(2, bas - y)]


def casque(case, vue, variante="base", ligne=0):
    global ACIER, ROUGE, ROUGE_OMBRE
    gold = variante == "or"
    ramp = OR if gold else ACIER_BASE
    ACIER = ramp
    ROUGE, ROUGE_OMBRE = (OR_CIMIER, OR_CIMIER_OMBRE) if gold else ((214, 48, 48), (150, 26, 34))
    a = np.array(case)
    brun = est_brun(a)
    if not brun.any():
        return case
    lab, n = ndimage.label(brun, structure=np.ones((3, 3)))
    principal = 0
    visage = None
    if vue in "FGR":   # visage = plus grand morceau de peau ; la chevelure le touche et se trouve au-dessus de son centre
        peau = np.zeros(brun.shape, bool)
        for col in SOURCE_PEAU:
            peau |= (a[..., :3] == col).all(-1) & (a[..., 3] > 200)
        pl, pn = ndimage.label(peau)
        if pn:
            tailles = ndimage.sum(peau, pl, range(1, pn + 1))
            visage = pl == (int(np.argmax(tailles)) + 1)
            proche = ndimage.binary_dilation(visage, iterations=3)
            cy = np.nonzero(visage)[0].mean()
            meilleurs = 0
            for i in range(1, n + 1):
                m = lab == i
                if (m & proche).any() and np.nonzero(m)[0].mean() < cy + 2 and m.sum() > meilleurs:
                    principal, meilleurs = i, m.sum()
    if principal == 0:   # dos (ou rien trouvé) : le morceau brun le plus haut
        ys, xs = np.nonzero(brun)
        haut = ys.min()
        principal = lab[haut, xs[ys == haut][0]]
    ys, xs = np.nonzero(lab == principal)
    haut = ys.min()
    boite = [i for i in range(1, n + 1) if (lab == i).sum() >= 3]
    cheveux = lab == principal
    px0, px1 = np.nonzero(cheveux)[1].min(), np.nonzero(cheveux)[1].max()
    py1 = np.nonzero(cheveux)[0].max()
    for i in boite:
        m = lab == i
        yy, xx = np.nonzero(m)
        if i != principal and yy.min() <= py1 and xx.min() >= px0 - 2 and xx.max() <= px1 + 2 and yy.max() <= py1 + 3:
            cheveux |= m
    yy, xx = np.nonzero(cheveux)
    y0, y1, x0, x1 = yy.min(), yy.max(), xx.min(), xx.max()
    # acier lisse : reflet en haut à gauche, ombre en bas et à droite, arête centrale
    cxm = (x0 + x1) / 2.0
    for y, x in zip(yy, xx):
        t = (y - y0) / max(y1 - y0, 1)
        u = (x - x0) / max(x1 - x0, 1)
        if t < 0.28 and u < 0.7:
            k = 0
        elif t < 0.55 and u < 0.5:
            k = 1
        elif t > 0.75 or u > 0.88:
            k = 4
        elif u > 0.65:
            k = 3
        else:
            k = 2
        if vue in "FD" and abs(x - cxm) < 0.6 and t > 0.2:
            k = min(k + 1, 5)   # arête centrale du casque
        a[y, x, :3] = ACIER[k]
    # visière : une rangée sombre au bas de la calotte, au-dessus du visage (face et profils)
    if vue in "FGR":
        for x in range(x0, x1 + 1):
            colonne = np.nonzero(cheveux[:, x])[0]
            if len(colonne):
                a[colonne.max(), x, :3] = ACIER[5]
    # cimier rouge (avec contour sombre) sur le dessus
    cx = (x0 + x1) // 2
    def point(x, y, couleur):
        if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]:
            a[y, x] = (*couleur, 255)
    if gold:                                     # casque doré : une POINTE en losange au sommet
        for yy_, xs_, col in ((y0 - 1, (-1, 0, 1), POINTE), (y0 - 2, (-1, 0, 1), POINTE), (y0 - 3, (0,), POINTE)):
            for dx in xs_:
                point(cx + dx, yy_, POINTE_OMBRE if dx == 1 else (POINTE_CLAIRE if dx == -1 and yy_ == y0 - 2 else col))
        for dx in (-2, 2): point(cx + dx, y0 - 1, NOIR); point(cx + dx, y0 - 2, NOIR)
        for dx in (-1, 1): point(cx + dx, y0 - 3, NOIR)
        point(cx, y0 - 4, NOIR); point(cx, y0, NOIR) if False else None
    else:                                        # grand cimier rouge du héros manga
        pass   # (les fentes verticales de la calotte sont remplacées par celles de la visière baissée)
        plume_manga(a, vue, cx, y0, y1)
    if visage is not None:
        visiere_baissee(a, visage, vue)
    if not gold:
        haut_torse = (np.nonzero(visage)[0].max() + 1) if visage is not None else y1 + 2
        col_et_bottes(a, x0, x1, haut_torse, None)
    if gold:
        doree_armure(a, visage, (x0, x1, y1))
    return Image.fromarray(a, "RGBA")


def fabriquer(variante):
    im = Image.open(SRC).convert("RGBA")
    out = im.copy()
    for r in range(11):
        for c in range(im.width // C):
            case = im.crop((c * C, r * C, (c + 1) * C, (r + 1) * C))
            if case.getbbox() is None:
                continue
            out.paste(casque(case, VUES[r], variante, r), (c * C, r * C))
    out.save(DST[variante])
    print(DST[variante])
    return im, out


def main():
    im, base = fabriquer("base")
    _, dore = fabriquer("or")
    if len(sys.argv) > 1:   # aperçu : la 1re image de chaque ligne : avant / casque / or, x5
        Z = (24, 12, 104, 108)
        bb = (28, 36, 60, 66)
        ap = Image.new("RGBA", (11 * 160, 3 * 150), (70, 110, 70, 255))
        for r in range(11):
            for k, src in enumerate((im, base, dore)):
                p = src.crop((Z[0], r * C + Z[1], Z[2], r * C + Z[3])).crop(bb).resize((160, 150), Image.NEAREST)
                ap.alpha_composite(p, (r * 160, k * 150))
        ap.save(sys.argv[1])


main()
