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
# PANNEAU SUR POTEAU : poutre du haut + chaînes + 2 panneaux, au-dessus d'un poteau de bois planté dans l'herbe
def morceau(a, b, h):
    return img.crop((x0, a, x1, b)).resize((L, h), Image.LANCZOS)
poutre = morceau(groupes[0][0], groupes[0][1] + 1, 12)
chaine1 = morceau(groupes[0][1] + 1, p1a, 12)
p1 = morceau(p1a, p1b + 1, 27)
chaine2 = morceau(p1b + 1, p2a, 6)
p2 = morceau(p2a, p2b + 1, 27)
H_HAUT = 12 + 12 + 27 + 6 + 27
H_POTEAU = 45
out = Image.new("RGBA", (L, H_HAUT + H_POTEAU), (0, 0, 0, 0))
y = 0
for m in (poutre, chaine1, p1, chaine2, p2):
    out.alpha_composite(m, (0, y)); y += m.height
# poteau (centré, sous les panneaux) : bois sombre, reflet à gauche, ombre à droite, pied dans l'herbe
px = out.load()
cx = L // 2
for yy in range(H_HAUT - 27 - 6 - 27 + 18, H_HAUT + H_POTEAU):    # part de derrière les panneaux
    for xx in range(cx - 7, cx + 8):
        if px[xx, yy][3] != 0 and yy < H_HAUT:
            continue                                            # les panneaux restent devant le poteau
        d = xx - (cx - 7)
        c = (40, 22, 12) if d in (0, 14) else ((150, 100, 56) if d < 4 else (116, 76, 42) if d < 10 else (86, 54, 30))
        px[xx, yy] = c + (255,)
for xx in range(cx - 12, cx + 13):                              # petit tertre de terre au pied
    for yy in range(H_HAUT + H_POTEAU - 6, H_HAUT + H_POTEAU):
        if abs(xx - cx) < 12 - (H_HAUT + H_POTEAU - 1 - yy) // 2:
            px[xx, yy] = (96, 72, 44, 255) if yy < H_HAUT + H_POTEAU - 2 else (70, 52, 32, 255)
out.save("Assets/HD/v_enseigne_deux.png")
print("enseigne sur poteau : %.0f x %.0f px de jeu, panneau 1 = 8-17, panneau 2 = 21-30 (en px de jeu)" % (L / 3, out.height / 3))
