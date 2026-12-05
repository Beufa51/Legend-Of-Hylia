"""Escalier des collines (v_escalier.png, 96x192 = 32x64 px de jeu x3) dessiné en pixels : 8 marches de pierre claire (dessus + contremarche
sombre, arête éclairée), 2 talus de terre brune (même couleur que la falaise) bordés d'une petite pierre, ombre au pied.
Pas de motif au hasard (il se lisait comme des runes). À lancer APRÈS traiter_hd.py."""
import random
from PIL import Image
W, H = 32, 64
im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
px = im.load()
random.seed(7)
# marches : du haut (clair) vers le bas (un peu plus sombre), 8 px chacune : 5 de dessus + 3 de contremarche
for k in range(8):
    y0 = k * 8
    clair = (222 - k * 5, 208 - k * 5, 166 - k * 5)
    sombre = tuple(int(c * 0.58) for c in clair)
    moyen = tuple(int(c * 0.86) for c in clair)
    for y in range(8):
        for x in range(5, 27):
            if y == 0:
                c = tuple(min(255, int(v * 1.1)) for v in clair)      # arête éclairée
            elif y < 5:
                c = clair if y < 4 else moyen                         # dessus, léger dégradé
            elif y == 5:
                c = moyen
            else:
                c = sombre                                             # contremarche dans l'ombre
            if x in (5, 26):
                c = tuple(int(v * 0.8) for v in c)                    # bord de la marche
            px[x, y0 + y] = c + (255,)
# talus de terre sur les côtés (comme la falaise), liseré d'herbe en haut, petits cailloux
TERRE = (126, 95, 66)
for x0, sens in ((0, 1), (27, -1)):
    for y in range(H):
        for dx in range(5):
            x = x0 + dx
            d = dx if sens == 1 else 4 - dx                           # d = 0 : côté extérieur
            c = TERRE
            if d == 0:
                c = (84, 62, 44)                                       # contour
            elif d == 1:
                c = (146, 112, 78)                                     # lumière
            elif d == 4:
                c = (92, 68, 48)                                       # ombre contre les marches
            if y < 4:
                c = (163, 196, 115) if d > 0 else (96, 130, 70)       # herbe du dessus de la terrasse
            elif random.random() < 0.05 and 0 < d < 4:
                c = (150, 142, 128)                                    # caillou
            px[x, y] = c + (255,)
# ombre au pied de l'escalier
for y in range(H - 3, H):
    for x in range(5, 27):
        r, g, b, a = px[x, y]
        f = 0.82 - 0.1 * (y - (H - 3))
        px[x, y] = (int(r * f), int(g * f), int(b * f), a)
im.resize((W * 3, H * 3), Image.NEAREST).save("Assets/HD/v_escalier.png")
print("escalier écrit")
