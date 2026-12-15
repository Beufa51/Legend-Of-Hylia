"""Planche Gemini 'gouffre blocs.jpeg' reprise TELLE QUELLE, en HD (pas réduite à 16 px). A lancer APRÈS traiter_gouffre_blocs.py.
Écrit dans Assets/HD/ (images 3 fois plus grandes que la taille de jeu ; Ecran._image les prend automatiquement) :
  bloc_pierre.png / bloc_pierre_actif.png (48x63 = bloc de 16x21), trou_gem_vide.png (puits à cadre de pierre, 48x48),
  trou_gem_7 / _6 / _2.png (le bloc au fond, de plus en plus près), trou_comble.png (puits comblé, à fleur)."""
from PIL import Image
import numpy as np
from scipy import ndimage

SRC = "Assets/Gemini/originaux/gouffre blocs.jpeg"
OUT = "Assets/HD/"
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
assert len(boites) == 7, len(boites)

def detoure(b):
    x0, y0, x1, y1, i = b
    rgba = im.crop((x0, y0, x1, y1)).convert("RGBA")
    m = ndimage.binary_fill_holes(lab[y0:y1, x0:x1] == i)
    rgba.putalpha(Image.fromarray((m * 255).astype("uint8")))
    return rgba

def taille(img, t):
    img = img.resize(t, Image.LANCZOS)
    img.putalpha(img.getchannel("A").point(lambda v: 255 if v > 128 else 0))
    return img

# ordre de la planche : 0 vide, 1 bloc moyen (2), 2 comblé (3), 3 bloc seul, 4 bloc qui entre, 5 bloc petit (6), 6 bloc minuscule (7)
taille(detoure(boites[0]), (48, 48)).save(OUT + "trou_gem_vide.png")
taille(detoure(boites[1]), (48, 48)).save(OUT + "trou_gem_2.png")
taille(detoure(boites[2]), (48, 48)).save(OUT + "trou_comble.png")
taille(detoure(boites[5]), (48, 48)).save(OUT + "trou_gem_6.png")
taille(detoure(boites[6]), (48, 48)).save(OUT + "trou_gem_7.png")
BLOC_ECHELLE = 0.8    # le bloc est un peu plus petit que la case : il rentre à l'aise dans l'ouverture du puits
petit = taille(detoure(boites[3]), (round(48 * BLOC_ECHELLE), round(63 * BLOC_ECHELLE)))
bloc = Image.new("RGBA", (48, 63), (0, 0, 0, 0))
bloc.alpha_composite(petit, ((48 - petit.width) // 2, 63 - petit.height))   # centré, pieds en bas de la case
bloc.save(OUT + "bloc_pierre.png")
act = bloc.copy(); px = act.load()
al = np.array(act.getchannel("A")) > 0
bord = al & ~ndimage.binary_erosion(al, iterations=4)
for y in range(63):
    for x in range(48):
        if bord[y, x]:
            r, g, b, _ = px[x, y]
            px[x, y] = (min(255, r // 2 + 140), min(255, g // 2 + 110), b // 3, 255)
act.save(OUT + "bloc_pierre_actif.png")
print("ok")
