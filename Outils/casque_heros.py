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
ACIER_BASE = ACIER = [(205, 211, 220), (178, 186, 198), (152, 161, 175), (126, 135, 150), (100, 108, 122), (76, 83, 96), (58, 63, 74)]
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
    elif vue in "FD":
        for k in range(4):                      # plume verticale (3 de large, 4 de haut, arrondie)
            largeur = 1 if k == 3 else 2
            for dx in range(-largeur, largeur):
                point(cx + dx, y0 - 1 - k, ROUGE_OMBRE if dx == largeur - 1 else ROUGE)
            point(cx - largeur - 1, y0 - 1 - k, NOIR); point(cx + largeur, y0 - 1 - k, NOIR)
        for dx in (-1, 0): point(cx + dx, y0 - 5, NOIR)
    else:
        sens = -1 if vue == "R" else 1           # la queue du cimier part vers l'ARRIERE de la tête
        for dx in range(-3, 4):                  # crête (2 de haut) le long du dessus
            point(cx + dx, y0 - 1, ROUGE_OMBRE); point(cx + dx, y0 - 2, ROUGE); point(cx + dx, y0 - 3, NOIR)
        for k, dx in enumerate(range(4, 8)):     # queue qui retombe derrière la tête
            point(cx + sens * dx, y0 - 2 + k, ROUGE); point(cx + sens * dx, y0 - 1 + k, ROUGE_OMBRE)
            point(cx + sens * dx, y0 - 3 + k, NOIR)
    if visage is not None and ligne != 10:
        redessiner_visage(a, visage, vue == "F")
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
