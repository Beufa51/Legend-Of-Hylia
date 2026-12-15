"""Planche Gemini 'gouffre blocs.jpeg' -> bloc de pierre debout (sans symbole) et dalle rebouchée.
A lancer APRES traiter_blocs_gemini.py. Écrit dans Assets/Gemini/tuiles/ :
  bloc_pierre.png, bloc_pierre_actif.png (16x21, cadre doré), trou_comble.png (16x16, face du bloc)."""
from PIL import Image, ImageFilter
import numpy as np
from scipy import ndimage

SRC = "Assets/Gemini/originaux/gouffre blocs.jpeg"
OUT = "Assets/Gemini/tuiles/"
im = Image.open(SRC).convert("RGB")
a = np.array(im).astype(int)
fond = (a[..., 0] > 170) & (a[..., 2] > 170) & (a[..., 1] < 110)
fond = ndimage.binary_dilation(fond, iterations=1)
lab, n = ndimage.label(~fond)
boites = []
for i, sl in enumerate(ndimage.find_objects(lab), 1):
    h = sl[0].stop - sl[0].start; w = sl[1].stop - sl[1].start
    if h > 100 and w > 100:
        boites.append((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop, i))
boites.sort()
print(len(boites), "formes")

def detoure(b):
    x0, y0, x1, y1, i = b
    rgba = im.crop((x0, y0, x1, y1)).convert("RGBA")
    m = (lab[y0:y1, x0:x1] == i)
    m = ndimage.binary_fill_holes(m)
    alpha = Image.fromarray((m * 255).astype("uint8"))
    rgba.putalpha(alpha)
    return rgba

def reduire(img, taille):
    img = img.resize(taille, Image.LANCZOS)
    al = img.getchannel("A").point(lambda v: 255 if v > 128 else 0)
    img.putalpha(al)
    return img

bloc = detoure(boites[3])          # 4e forme = bloc debout
plaque = detoure(boites[2])        # 3e = trou comblé
bloc16 = reduire(bloc, (16, 21))
bloc16.save(OUT + "bloc_pierre.png")
# bloc actif : liseré doré sur le contour intérieur
act = bloc16.copy(); px = act.load()
al = np.array(act.getchannel("A")) > 0
bord = al & ~ndimage.binary_erosion(al, iterations=2)
for y in range(21):
    for x in range(16):
        if bord[y, x]:
            r, g, b, _ = px[x, y]
            px[x, y] = (min(255, r // 2 + 140), min(255, g // 2 + 110), b // 3, 255)
act.save(OUT + "bloc_pierre_actif.png")
# dalle rebouchée = DALLE DE PIERRE EN RELIEF (dessinée en pixels, même pierre bleu-gris que le bloc) : biseau clair en haut / à gauche,
# face avant plus sombre en bas (l'épaisseur de la dalle), joints, panneau creux, fissure et éclats : plus d'aplat uni
import random
rnd = random.Random(7)
d = Image.new("RGBA", (16, 16), (0, 0, 0, 255)); q = d.load()
CONTOUR, CLAIR, FACE, CREUX, EPAIS, EPAIS2 = (34, 44, 62), (158, 180, 196), (112, 136, 154), (96, 118, 138), (72, 90, 110), (54, 68, 88)
for y in range(16):
    for x in range(16):
        c = FACE
        if y >= 13: c = EPAIS if y < 15 else EPAIS2        # tranche de la dalle (3 px)
        elif 3 <= x <= 12 and 3 <= y <= 11: c = CREUX     # panneau légèrement creusé
        if y == 0 or x == 0: c = CLAIR                     # biseau éclairé (haut / gauche)
        if y == 12 and x > 0: c = (84, 104, 124)            # arête avant
        if x == 15 or y == 15: c = CONTOUR                  # contour sombre (droite / bas)
        if x == 14 and y < 13: c = (88, 108, 128)           # ombre intérieure droite
        # panneau : bord haut/gauche plus sombre (creux), bas/droite plus clair
        if 3 <= x <= 12 and 3 <= y <= 11:
            if y == 3 or x == 3: c = (78, 98, 118)
            if y == 11 or x == 12: c = (128, 152, 168)
        q[x, y] = c + (255,)
for _ in range(28):                                         # grain de pierre
    x, y = rnd.randrange(1, 14), rnd.randrange(1, 12)
    r, g, b, _a = q[x, y]; k = rnd.choice((-9, 7)); q[x, y] = (r + k, g + k, b + k, 255)
for (x, y) in ((5, 5), (6, 6), (6, 7), (7, 8), (8, 8), (9, 9)):   # fissure
    q[x, y] = (62, 78, 98, 255)
for (x, y) in ((2, 2), (13, 2), (2, 12), (13, 12)):         # rivets / éclats aux coins
    q[x, y] = (176, 196, 208, 255) if (x, y) != (13, 12) else (60, 76, 96, 255)
d.save(OUT + "trou_comble.png")
print("ok")
