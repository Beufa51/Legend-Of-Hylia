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
# dalle rebouchée = face de la plaque, rognée du cadre de pierre
w, h = plaque.size
face = plaque.crop((int(w * .2), int(h * .2), int(w * .8), int(h * .8))).convert("RGBA")
face.resize((16, 16), Image.LANCZOS).save(OUT + "trou_comble.png")
print("ok")
