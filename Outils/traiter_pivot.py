"""Découpe la planche Gemini `originaux/pivot.jpg` (piédestal à rose des vents : éteint / brillant, texte en bas ignoré)
-> Assets/HD/pivot.png et pivot_on.png (même cadre, 3x la taille du jeu : 66 px de large = 22 px de jeu).
A lancer après traiter_hd.py (indépendant)."""
import os
import numpy as np
from PIL import Image
RACINE = os.path.join(os.path.dirname(__file__), "..")
im = Image.open(os.path.join(RACINE, "Assets/Gemini/originaux/pivot.jpg")).convert("RGB")

def detourer(img):
    a = np.asarray(img).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g              # « magenta-ité » : fond = très haute, or / pierre = basse
    alpha = np.clip((120 - m) / 60.0, 0, 1)
    out = np.dstack([a, alpha * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")

gauche = detourer(im.crop((100, 180, 900, 900)))
droite = detourer(im.crop((1100, 180, 1900, 900)))
boite = None
for p in (gauche, droite):
    bb = p.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    boite = bb if boite is None else (min(boite[0], bb[0]), min(boite[1], bb[1]), max(boite[2], bb[2]), max(boite[3], bb[3]))
L = 66
for nom, p in (("pivot", gauche), ("pivot_on", droite)):
    c = p.crop(boite)
    h = round(c.height * L / c.width)
    c = c.resize((L, h), Image.LANCZOS)
    c.save(os.path.join(RACINE, "Assets/HD", nom + ".png"))
    print(nom, c.size)
