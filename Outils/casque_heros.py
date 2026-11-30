"""Donne un CASQUE DE GARDE au héros « Tiny Questers » : sur chaque image de Assets/Heros/heros_tiny.png, les cheveux bruns deviennent
de l'acier (même ombrage), une visière sombre marque le front, un nasal descend sur le visage (vue de face) et un cimier rouge
orne le dessus. Écrit Assets/Heros/heros_tiny_casque.png (même format) ; `preparer_tiny_hd.py` le préfère s'il existe.
À lancer APRÈS preparer_tiny.py, AVANT preparer_tiny_hd.py.   Aperçu : python3 Outils/casque_heros.py apercu.png"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

SRC, DST = "Assets/Heros/heros_tiny.png", "Assets/Heros/heros_tiny_casque.png"
C = 128
# vue de chaque ligne de la feuille : F = face, D = dos, G = gauche, R = droite
VUES = "FDFDGRFDGRF"
ACIER = [(205, 211, 220), (178, 186, 198), (152, 161, 175), (126, 135, 150), (100, 108, 122), (76, 83, 96), (58, 63, 74)]
HAIR = np.array([(161, 97, 57), (146, 92, 49), (139, 82, 47), (117, 74, 40), (116, 65, 36), (88, 53, 25), (71, 43, 20)])
SOURCE_PEAU = [(252, 203, 159), (244, 171, 119), (209, 131, 87)]
ROUGE, ROUGE_OMBRE, NOIR = (214, 48, 48), (150, 26, 34), (10, 7, 7)


def est_brun(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    return (a[..., 3] > 200) & (r > g) & (g > b) & (r - b >= 28) & (r <= 205) & (g <= 135)


def casque(case, vue, ligne10=False):
    a = np.array(case)
    brun = est_brun(a)
    if not brun.any():
        return case
    lab, n = ndimage.label(brun, structure=np.ones((3, 3)))
    principal = 0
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
        # nasal (face) : un trait d'acier le long du nez
        if vue == "F":
            cx = (x0 + x1) // 2
            bas = np.nonzero(cheveux[:, cx])[0].max()
            for k in (1, 2):
                if a[bas + k, cx, 3] > 200:
                    a[bas + k, cx, :3] = ACIER[2]
    # cimier rouge (avec contour sombre) sur le dessus
    cx = (x0 + x1) // 2
    def point(x, y, couleur):
        if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]:
            a[y, x] = (*couleur, 255)
    if vue in "FD":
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
    return Image.fromarray(a, "RGBA")


def main():
    im = Image.open(SRC).convert("RGBA")
    out = im.copy()
    for r in range(11):
        for c in range(im.width // C):
            case = im.crop((c * C, r * C, (c + 1) * C, (r + 1) * C))
            if case.getbbox() is None:
                continue
            out.paste(casque(case, VUES[r]), (c * C, r * C))
    out.save(DST)
    print(DST)
    if len(sys.argv) > 1:   # aperçu : la 1re image de chaque ligne, avant / après, x6
        Z = (24, 12, 104, 108)
        bb = (28, 36, 60, 66)
        ap = Image.new("RGBA", (11 * 32 * 5, 2 * 30 * 5), (70, 110, 70, 255))
        for r in range(11):
            for k, src in enumerate((im, out)):
                p = src.crop((Z[0] + 0, r * C + Z[1], Z[2], r * C + Z[3])).crop(bb).resize((160, 150), Image.NEAREST)
                ap.alpha_composite(p, (r * 160, k * 150))
        ap.save(sys.argv[1])


main()
