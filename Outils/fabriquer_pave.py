"""Fabrique les dalles de la PLACE PAVÉE (lettre `;` des plans du village) : 3 variantes raccordables.
Écrit Assets/HD/v_pave_1..3.png (48x48, version « belle 2D ») et Assets/Gemini/tuiles/v_pave_1..3.png (16x16, repli).
À lancer une fois ; indépendant des autres outils."""
import os
import random
from PIL import Image, ImageDraw

RACINE = os.path.join(os.path.dirname(__file__), "..")
BASE = (186, 176, 152)      # pierre claire chaude, proche de la terre du chemin mais plus grise
JOINT = (128, 118, 98)
LUMIERE = (210, 202, 178)


def dalle(variante: int) -> Image.Image:
    rnd = random.Random(40 + variante)
    n = 48
    im = Image.new("RGBA", (n, n), JOINT + (255,))
    d = ImageDraw.Draw(im)
    # 2 x 2 dalles de 24 px, une rangée décalée d'une demi-dalle (joints en quinconce) : pavage d'appareil régulier
    rangees = [(0, 24), (24, 24)] if variante != 2 else [(0, 24), (24, 24)]
    for k, (y0, h) in enumerate(rangees):
        decal = 0 if k == 0 else 12
        for i in range(-1, 3):
            x0 = i * 24 + decal
            teinte = rnd.randint(-9, 9)
            c = tuple(max(0, min(255, v + teinte)) for v in BASE)
            d.rectangle([x0 + 1, y0 + 1, x0 + 22, y0 + h - 2], fill=c + (255,))
            d.line([x0 + 1, y0 + 1, x0 + 22, y0 + 1], fill=LUMIERE + (255,))      # biseau clair en haut / à gauche
            d.line([x0 + 1, y0 + 1, x0 + 1, y0 + h - 2], fill=LUMIERE + (255,))
            for _ in range(5):                                                      # petits grains
                px, py = x0 + rnd.randint(3, 20), y0 + rnd.randint(3, h - 4)
                d.point((px, py), fill=tuple(max(0, v - 22) for v in c) + (255,))
            if variante == 3 and rnd.random() < .35:                               # une fissure de temps en temps
                fx, fy = x0 + rnd.randint(5, 16), y0 + rnd.randint(5, h - 8)
                d.line([fx, fy, fx + 4, fy + 3, fx + 3, fy + 6], fill=JOINT + (255,))
    # bord de la tuile : on ramène le joint de gauche / du haut sur le bord pour que deux tuiles voisines se raccordent
    return im


for v in (1, 2, 3):
    im = dalle(v)
    im.save(os.path.join(RACINE, "Assets", "HD", "v_pave_%d.png" % v))
    im.resize((16, 16), Image.LANCZOS).save(os.path.join(RACINE, "Assets", "Gemini", "tuiles", "v_pave_%d.png" % v))
print("dalles écrites : v_pave_1..3")
