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
h1 = round((p1b + 1 - p1a) * echelle)                   # panneaux ramenés à 27 px HD (9 px de jeu) pour tenir sous la fenêtre du pignon
p1 = img.crop((x0, p1a, x1, p1b + 1)).resize((L, 27), Image.LANCZOS)
ch = img.crop((x0, p1b + 1, x1, p2a)).resize((L, 6), Image.LANCZOS)
p2 = img.crop((x0, p2a, x1, p2b + 1)).resize((L, 27), Image.LANCZOS)
out = Image.new("RGBA", (L, 60), (0, 0, 0, 0))
out.alpha_composite(p1, (0, 0)); out.alpha_composite(ch, (0, 27)); out.alpha_composite(p2, (0, 33))
out.save("Assets/HD/v_enseigne_deux.png")
print("enseigne 52x20 px de jeu : panneau 1 = 0-9, panneau 2 = 11-20")
