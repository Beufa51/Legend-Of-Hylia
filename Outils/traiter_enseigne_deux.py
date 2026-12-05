"""Enseigne de la boutique = planche Gemini `panneau poteau.jpg` (poteau + bras + 2 panneaux suspendus + touffe d'herbe)
-> Assets/HD/v_enseigne_deux.png (3x la taille de jeu). Le texte est écrit par le code (exterieur.gd).
On coupe une bande du poteau (trop long) et on estompe l'herbe autour du pied. À lancer après traiter_hd.py."""
import numpy as np
from PIL import Image

src = np.asarray(Image.open("Assets/Gemini/originaux/panneau poteau.jpg").convert("RGB")).astype(int)
r, g, b = src[..., 0], src[..., 1], src[..., 2]
fond = ((r - g) > 80) & ((b - g) > 80)                      # magenta (et son liseré JPEG)
alpha = np.where(fond, 0, 255).astype(float)
# herbe autour du pied : estompée en ellipse (pas de bord franc)
yy, xx = np.mgrid[0:src.shape[0], 0:src.shape[1]]
pied_x, pied_y = 1070, 1320
d = np.sqrt(((xx - pied_x) / 330.0) ** 2 + ((yy - pied_y) / 95.0) ** 2)
vert = (g > r + 8) | ((g > 90) & (g > b + 30))
alpha = np.where(vert & (yy > 1150), alpha * np.clip(1.25 - d, 0, 1), alpha)
rgba = np.dstack([src.astype(np.uint8), np.clip(alpha, 0, 255).astype(np.uint8)])
img = Image.fromarray(rgba, "RGBA")

X0, X1 = 885, 2000
Y0, CUT0, CUT1, Y1 = 192, 1040, 1240, 1350
haut = img.crop((X0, Y0, X1, CUT0))
bas = img.crop((X0, CUT1, X1, Y1))
tout = Image.new("RGBA", (X1 - X0, haut.height + bas.height), (0, 0, 0, 0))
tout.alpha_composite(haut, (0, 0))
tout.alpha_composite(bas, (0, haut.height))
S = 0.0723                                               # px de jeu par px d'origine (panneau ~46 px de large)
W, H = round(tout.width * S * 3), round(tout.height * S * 3)
out = tout.resize((W, H), Image.LANCZOS)
out.save("Assets/HD/v_enseigne_deux.png")
f = S
print("enseigne : %.1f x %.1f px de jeu" % (W / 3, H / 3))
print("poteau x = %.1f" % ((pied_x - X0) * f))
print("panneau 1 : x %.1f..%.1f  y %.1f..%.1f" % ((1236 - X0) * f, (1873 - X0) * f, (439 - Y0) * f, (676 - Y0) * f))
print("panneau 2 : x %.1f..%.1f  y %.1f..%.1f" % ((1211 - X0) * f, (1922 - X0) * f, (742 - Y0) * f, (1004 - Y0) * f))
