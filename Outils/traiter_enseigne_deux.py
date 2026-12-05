"""Enseigne à deux panneaux (planche Gemini `enseigne deux panneaux.jpg`) -> Assets/HD/v_enseigne_deux.png (3x la taille de jeu).
On garde les 2 panneaux + chaînes (la poutre du haut est coupée). À lancer après traiter_hd.py."""
import json
import numpy as np
from PIL import Image
im = Image.open("Assets/Gemini/originaux/enseigne deux panneaux.jpg").convert("RGB")
a = np.asarray(im).astype(int)
fond = (a[..., 0] > 200) & (a[..., 1] < 90) & (a[..., 2] > 200)
al = np.where(fond, 0, 255).astype(np.uint8)
rgba = np.dstack([a.astype(np.uint8), al])
img = Image.fromarray(rgba, "RGBA")
ys = np.where((al > 0).sum(axis=1) > 600)[0]          # rangées largement remplies = panneaux / poutre
groupes, debut = [], ys[0]
for i in range(1, len(ys)):
    if ys[i] != ys[i - 1] + 1:
        groupes.append((debut, ys[i - 1])); debut = ys[i]
groupes.append((debut, ys[-1]))
print("blocs (poutre, panneau 1, panneau 2) :", groupes)
(_, _), (p1a, p1b), (p2a, p2b) = groupes[0], groupes[1], groupes[2]
cols = np.where(al.any(axis=0))[0]
x0, x1 = cols[0], cols[-1] + 1
y0, y1 = p1a, p2b + 1                                   # la poutre du haut est coupée
rogne = img.crop((x0, y0, x1, y1))
L = 156                                                 # 52 px de jeu
echelle = L / rogne.width
h = round(rogne.height * echelle)
rogne = rogne.resize((L, h), Image.LANCZOS)
rogne.save("Assets/HD/v_enseigne_deux.png")
print("hauteur de jeu :", h / 3, "panneau 1 : 0-%.1f, panneau 2 : %.1f-%.1f" % ((p1b + 1 - y0) * echelle / 3, (p2a - y0) * echelle / 3, h / 3))
