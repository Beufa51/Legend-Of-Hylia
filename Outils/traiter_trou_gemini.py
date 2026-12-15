"""Planche Gemini 'gouffre blocs.jpeg' -> tuiles de gouffre `trou_<bits>_<0..2>` + `trou_levre.png`.
A lancer APRES fabriquer_trou.py et traiter_gouffre_blocs.py. On prend le 1er trou de la planche (rebord de pierre, paroi de briques, fond sombre),
réduit à 16x16, et on l'assemble en 9 morceaux : rebord seulement sur les côtés SANS voisin (bits 1 N, 2 S, 4 O, 8 E = un autre trou ou un mur)."""
from PIL import Image
import numpy as np
import random
from scipy import ndimage

SRC = "Assets/Gemini/originaux/gouffre blocs.jpeg"
OUT = "Assets/Gemini/tuiles/"
RIM = 3            # épaisseur du rebord en px
HAUT_MUR = 5       # briques visibles sous le rebord nord (px)

im = Image.open(SRC).convert("RGB")
a = np.array(im).astype(int)
fond = ndimage.binary_dilation((a[..., 0] > 170) & (a[..., 2] > 170) & (a[..., 1] < 110), iterations=1)
lab, _ = ndimage.label(~fond)
boites = sorted((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop)
                for sl in ndimage.find_objects(lab)
                if sl[0].stop - sl[0].start > 100 and sl[1].stop - sl[1].start > 100)
x0, y0, x1, y1 = boites[0]
src = im.crop((x0 + 4, y0 + 4, x1 - 4, y1 - 4)).resize((16, 16), Image.LANCZOS)
S = np.array(src)
FOND_MOY = tuple(int(c) for c in S[10:13, 5:11].reshape(-1, 3).min(axis=0) * 0 + (15, 17, 29))
FOND_CLAIR = (26, 30, 48)


def tuile(bits, v):
    n, s, o, e = bool(bits & 1), bool(bits & 2), bool(bits & 4), bool(bits & 8)
    haut = (RIM + HAUT_MUR) if not n else 0
    bas = RIM if not s else 0
    gauche = RIM if not o else 0
    droite = RIM if not e else 0
    T = np.zeros((16, 16, 3), dtype=np.uint8)
    rnd = random.Random(bits * 31 + v * 7 + 3)
    for y in range(16):
        if y < haut: sy = y
        elif y >= 16 - bas: sy = 13 + (y - (16 - bas))
        else: sy = -1                                      # fond sombre
        for x in range(16):
            if sy < 0:
                if x < gauche: T[y, x] = S[10, x]
                elif x >= 16 - droite: T[y, x] = S[10, 13 + (x - (16 - droite))]
                else: T[y, x] = FOND_MOY if rnd.random() > 0.12 else FOND_CLAIR
                continue
            if x < gauche: sx = x
            elif x >= 16 - droite: sx = 13 + (x - (16 - droite))
            else: sx = 4 + ((x - gauche + v * 3) % 8)        # milieu de la source (colonnes 4-11)
            T[y, x] = S[sy, sx]
    return Image.fromarray(T)


for bits in range(16):
    for v in range(3):
        tuile(bits, v).save(OUT + "trou_%d_%d.png" % (bits, v))

# lèvre posée devant les blocs au bord sud (16x6) : rebord bas de la source + ombre portée translucide
lev = Image.new("RGBA", (16, 6), (0, 0, 0, 0))
for y in range(3):
    for x in range(16):
        lev.putpixel((x, y), tuple(S[13 + y, x]) + (255,))
for y in range(3, 6):
    for x in range(16):
        lev.putpixel((x, y), (0, 0, 0, (60, 36, 16)[y - 3]))
lev.save(OUT + "trou_levre.png")
print("ok", boites[0])
