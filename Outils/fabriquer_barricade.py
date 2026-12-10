"""Palissades de bois à brûler (plume 2b) + flammes.
- flamme_1..4.png : la FLAMME seule des braseros Gemini (différence brasero_k - brasero_eteint), alignée sur un même repère.
- palissade_1..3.png : 3 pieux de bois attachés par une corde (16x20, base sur le bas de la case), 3 variantes.
À lancer APRÈS traiter_braseros.py."""
import os, random
from PIL import Image, ImageChops
D = os.path.join(os.path.dirname(__file__), "..", "Assets", "Gemini", "tuiles")

# --- flammes : ce qui change entre le brasero allumé et le brasero éteint
eteint = Image.open(os.path.join(D, "brasero_eteint.png")).convert("RGBA")
cadres = []
for k in (1, 2, 3, 4):
    a = Image.open(os.path.join(D, "brasero_%d.png" % k)).convert("RGBA")
    f = Image.new("RGBA", a.size, (0, 0, 0, 0))
    pa, pe, pf = a.load(), eteint.load(), f.load()
    for y in range(a.height):
        for x in range(a.width):
            if pa[x, y][3] > 0 and (pe[x, y][3] == 0 or sum(abs(pa[x, y][i] - pe[x, y][i]) for i in range(3)) > 60):
                pf[x, y] = pa[x, y]
    cadres.append(f)
boite = None
for f in cadres:
    b = f.getbbox()
    if b: boite = b if boite is None else (min(boite[0], b[0]), min(boite[1], b[1]), max(boite[2], b[2]), max(boite[3], b[3]))
for k, f in enumerate(cadres, 1):
    f.crop(boite).save(os.path.join(D, "flamme_%d.png" % k))
print("flamme :", boite, "-> %dx%d" % (boite[2] - boite[0], boite[3] - boite[1]))

# --- palissade
CONTOUR = (38, 24, 16, 255)
BOIS = [(150, 100, 58, 255), (124, 80, 44, 255), (98, 62, 36, 255)]
CLAIR = (186, 134, 80, 255)
CORDE = (214, 188, 120, 255)
for v in (1, 2, 3):
    rnd = random.Random(v * 11)
    im = Image.new("RGBA", (16, 20), (0, 0, 0, 0))
    p = im.load()
    for i, x0 in enumerate((0, 5, 10)):
        haut = 2 + rnd.randint(0, 3) + (1 if i == 1 else 0)
        for y in range(haut, 19):
            for dx in range(5):
                x = x0 + dx
                if x > 15: continue
                p[x, y] = CONTOUR if dx in (0, 4) or y == 18 else BOIS[1 if dx != 1 else 0]
        for y in range(haut + 1, 18):                       # lumière à gauche, ombre à droite
            if x0 + 1 <= 15: p[x0 + 1, y] = CLAIR if (y + i) % 5 else BOIS[0]
            if x0 + 3 <= 15: p[x0 + 3, y] = BOIS[2]
        for d in range(3):                                   # pointe taillée
            for dx in range(d, 5 - d):
                if x0 + dx <= 15 and haut - 1 - (2 - d) >= 0: p[x0 + dx, haut - 1 - (2 - d)] = CONTOUR if dx in (d, 4 - d) or d == 2 else BOIS[1]
        for y in (haut + 4 + rnd.randint(0, 2),):            # nœud dans le bois
            if x0 + 2 <= 15: p[x0 + 2, min(y, 16)] = CONTOUR
    for y in (9, 14):                                        # deux cordes
        for x in range(0, 16):
            p[x, y] = CORDE if x % 3 else CONTOUR
    im.save(os.path.join(D, "palissade_%d.png" % v))
print("palissades OK")
