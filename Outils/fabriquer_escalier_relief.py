"""Escalier des collines (v_escalier.png, 96x192 = 32x64 px de jeu x3) dessiné en pixels : 8 marches (dessus clair + contremarche
sombre), 2 murets de pierre sur les côtés, ombre au pied. Remplace le motif de briques à plat de traiter_hd.py::relief.
À lancer APRÈS traiter_hd.py."""
import random
from PIL import Image
W, H = 32, 64
im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
px = im.load()
random.seed(7)
TOP = [(214, 200, 150), (200, 186, 138), (186, 172, 126), (170, 157, 114), (156, 143, 104), (142, 130, 94), (130, 119, 86), (120, 110, 80)]
for k in range(8):
    y0 = k * 8
    clair = TOP[k]
    sombre = tuple(int(c * 0.55) for c in clair)
    moyen = tuple(int(c * 0.78) for c in clair)
    for y in range(8):
        for x in range(4, 28):
            if y == 0:
                c = tuple(min(255, int(v * 1.12)) for v in clair)      # arête éclairée
            elif y < 5:
                c = clair
                if random.random() < 0.06:
                    c = moyen                                           # grain
            elif y == 5:
                c = moyen                                               # lèvre de la marche
            else:
                c = sombre                                              # contremarche dans l'ombre
            px[x, y0 + y] = c + (255,)
    for x in range(4, 28):                                              # joints verticaux irréguliers sur le dessus
        pass
    for jx in (11 + (k % 3) * 3, 21 - (k % 2) * 4):
        for y in range(1, 5):
            px[jx, y0 + y] = moyen + (255,)
# murets de pierre sur les côtés
PIERRE = (150, 140, 118)
for x0, sens in ((0, 1), (28, -1)):
    for y in range(H):
        for dx in range(4):
            x = x0 + dx
            c = PIERRE
            if dx == (0 if sens == 1 else 3):
                c = (84, 76, 66)                                        # contour extérieur
            elif dx == (1 if sens == 1 else 2):
                c = (176, 166, 140)                                     # arête éclairée
            elif dx == (3 if sens == 1 else 0):
                c = (98, 90, 76)                                        # joint contre les marches
            if y % 9 == 8:
                c = tuple(int(v * 0.7) for v in c)                      # joints des pierres
            if y < 2:
                c = (196, 186, 158) if dx not in (0, 3) else (110, 100, 86)   # chapeau du muret
            px[x, y] = c + (255,)
# ombre au pied de l'escalier
for y in range(H - 3, H):
    for x in range(4, 28):
        r, g, b, a = px[x, y]
        f = 0.8 - 0.1 * (y - (H - 3))
        px[x, y] = (int(r * f), int(g * f), int(b * f), a)
im.resize((W * 3, H * 3), Image.NEAREST).save("Assets/HD/v_escalier.png")
print("escalier écrit")
