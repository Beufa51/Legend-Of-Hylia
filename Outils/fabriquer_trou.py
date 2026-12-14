"""Outil de développement (APRÈS traiter_gemini.py) : fabrique `trou_<bits>_<variante>.png` (16x16) = un GOUFFRE AVEC UN FOND dans le sol du donjon (énigme du pont, Plume 3b).
On voit le fond (éboulis de pierre) et, sur le bord nord, la PAROI du trou (briques) : un bloc qui tombe dedans le comble vraiment.
Bits : 1 = gouffre (ou mur) au nord, 2 = au sud, 4 = à l'ouest, 8 = à l'est. Les côtés SANS voisin ont une lèvre de pierre.
3 variantes par forme (pour que le fond ne se répète pas)."""
import os, random
from PIL import Image, ImageDraw

SORTIE = os.path.join(os.path.dirname(__file__), "..", "Assets", "Gemini", "tuiles")
CONTOUR, LEVRE, LEVRE_OMBRE = (20, 22, 34), (118, 130, 154), (80, 90, 114)
LEVRE_CLAIRE = (160, 172, 194)
# le fond est TRÈS sombre (presque noir bleuté) : c'est ce contraste avec le sol clair qui donne la profondeur
FOND = (15, 17, 29)
FOND_CLAIR, FOND_SOMBRE, VEINE = (24, 27, 44), (9, 10, 18), (60, 96, 170)
BRIQUE, BRIQUE2, JOINT = (74, 84, 112), (60, 69, 96), (30, 34, 52)
HAUT_PAROI = 3
HAUTEUR_PAROI = 11


def assombrir(c, f):
    return tuple(int(v * f) for v in c)


def eclaircir(c, f):
    return tuple(min(255, int(v + (255 - v) * f)) for v in c)


def trou(bits, variante):
    n, s, o, e = bool(bits & 1), bool(bits & 2), bool(bits & 4), bool(bits & 8)
    rnd = random.Random(bits * 31 + variante * 7 + 5)
    t = Image.new("RGBA", (16, 16), FOND + (255,))
    d = ImageDraw.Draw(t)
    # le FOND : éboulis très sombre (quelques grains seulement), une veine luminescente rare
    for _ in range(26):
        d.point((rnd.randrange(16), rnd.randrange(16)), fill=rnd.choice((FOND_CLAIR, FOND_SOMBRE, FOND_SOMBRE)) + (255,))
    for _ in range(2):
        x, y = rnd.randrange(2, 13), rnd.randrange(2, 13)
        d.rectangle((x, y, x + 2, y + 1), fill=(30, 34, 54, 255))
        d.point((x, y), fill=(48, 54, 80, 255))
    if rnd.random() < 0.55:
        x, y = rnd.randrange(3, 13), rnd.randrange(5, 13)
        d.point((x, y), fill=VEINE + (255,)); d.point((x + 1, y), fill=assombrir(VEINE, 0.55) + (255,))
    # OMBRE D'OCCLUSION : le fond s'assombrit contre chaque paroi (rien n'est éclairé au pied d'un mur)
    def ombrer(x0, y0, x1, y1, f):
        for yy in range(y0, y1 + 1):
            for xx in range(x0, x1 + 1):
                base = t.getpixel((xx, yy))[:3]
                d.point((xx, yy), fill=assombrir(base, f) + (255,))
    # la PAROI nord du trou (briques vues de face, hautes) quand il n'y a pas de gouffre au nord
    if not n:
        for y in range(HAUT_PAROI, HAUT_PAROI + HAUTEUR_PAROI):
            ligne = y - HAUT_PAROI
            facteur = 1.0 - 0.72 * (ligne / HAUTEUR_PAROI) ** 0.85    # la lumière du haut s'éteint vers le fond
            decal = 4 if (ligne // 4) % 2 else 0
            for x in range(16):
                joint = ligne % 4 == 3 or (x + decal) % 8 == 7
                base = JOINT if joint else (BRIQUE if ((x + decal) // 8 + ligne // 4) % 2 == 0 else BRIQUE2)
                d.point((x, y), fill=assombrir(base, facteur) + (255,))
        # une ligne de lumière rasante tout en haut de la paroi, juste sous le rebord
        for x in range(16):
            d.point((x, HAUT_PAROI), fill=eclaircir(assombrir(BRIQUE, 1.0), 0.18) + (255,))
        # l'ombre portée de la paroi sur le fond : dégradé sur 5 px
        for i, f in enumerate((0.45, 0.58, 0.72, 0.86)):
            y = HAUT_PAROI + HAUTEUR_PAROI + i
            if y < 16:
                ombrer(0, y, 15, y, f)
        # rebord : face supérieure claire, arête, puis ombre
        d.rectangle((0, 0, 15, 0), fill=LEVRE_CLAIRE + (255,)); d.rectangle((0, 1, 15, 1), fill=LEVRE + (255,))
        d.rectangle((0, 2, 15, 2), fill=CONTOUR + (255,))
    if not o:
        ombrer(3, HAUT_PAROI if not n else 0, 7, 15, 0.8)
        ombrer(3, HAUT_PAROI if not n else 0, 4, 15, 0.7)
        d.rectangle((0, 0, 0, 15), fill=LEVRE_CLAIRE + (255,)); d.rectangle((1, 0, 1, 15), fill=LEVRE + (255,)); d.rectangle((2, 0, 2, 15), fill=CONTOUR + (255,))
    if not e:
        ombrer(8, HAUT_PAROI if not n else 0, 12, 15, 0.82)
        ombrer(11, HAUT_PAROI if not n else 0, 12, 15, 0.72)
        d.rectangle((15, 0, 15, 15), fill=LEVRE + (255,)); d.rectangle((14, 0, 14, 15), fill=LEVRE_OMBRE + (255,)); d.rectangle((13, 0, 13, 15), fill=CONTOUR + (255,))
    if not s:
        ombrer(0, 11, 15, 15, 0.62)   # l'ombre de la lèvre sud (sprite séparé) sur le fond
    return t         # la lèvre SUD est un sprite séparé (trou_levre.png), posé AU-DESSUS des blocs : un bloc poussé dans le trou passe derrière


for b in range(16):
    for v in range(3):
        trou(b, v).save(os.path.join(SORTIE, "trou_%d_%d.png" % (b, v)))
levre = Image.new("RGBA", (16, 6), (0, 0, 0, 0))
dl = ImageDraw.Draw(levre)
dl.rectangle((0, 0, 15, 0), fill=CONTOUR + (255,))                  # arête intérieure (le trou)
dl.rectangle((0, 1, 15, 1), fill=LEVRE_OMBRE + (255,))
dl.rectangle((0, 2, 15, 2), fill=LEVRE + (255,))
for i, a_ in enumerate((90, 60, 34)):                              # ombre portée de la lèvre sur le sol (translucide)
    dl.rectangle((0, 3 + i, 15, 3 + i), fill=(10, 12, 24, a_))
levre.save(os.path.join(SORTIE, "trou_levre.png"))
# la case COMBLÉE : une dalle de pierre qui affleure le sol (comme un trou rebouché dans un Zelda 2D : on ne garde pas le bloc, la case redevient du sol),
# avec un biseau clair en haut/à gauche, ombre en bas/à droite, joints, quelques éclats : elle se lit comme du sol rapporté, pas comme une texture plate
rd = random.Random(99)
dalle = Image.new("RGBA", (16, 16), (98, 112, 136, 255))
dd = ImageDraw.Draw(dalle)
for _ in range(40):
    dd.point((rd.randrange(16), rd.randrange(16)), fill=rd.choice(((90, 104, 128, 255), (106, 120, 144, 255), (94, 108, 132, 255))))
dd.rectangle((0, 0, 15, 1), fill=(128, 142, 166, 255)); dd.rectangle((0, 0, 1, 15), fill=(120, 134, 158, 255))      # biseau clair
dd.rectangle((0, 14, 15, 15), fill=(62, 74, 98, 255)); dd.rectangle((14, 0, 15, 15), fill=(70, 82, 106, 255))      # ombre
dd.point((15, 0), fill=(100, 114, 138, 255)); dd.point((0, 15), fill=(100, 114, 138, 255))
for (x, y) in ((4, 5), (5, 5), (5, 6), (6, 6), (10, 10), (11, 10), (11, 11)):                                         # fissures
    dd.point((x, y), fill=(66, 78, 102, 255))
for (x, y) in ((8, 3), (3, 11), (12, 6)):                                                                              # éclats clairs
    dd.point((x, y), fill=(132, 146, 170, 255))
dalle.save(os.path.join(SORTIE, "trou_comble.png"))
# lèvres LATÉRALES (3 px) : le bord du sol face à un trou resté ouvert, à gauche (o) ou à droite (e) de la dalle
for nom, cols in (("o", (CONTOUR, LEVRE_OMBRE, LEVRE)), ("e", (LEVRE, LEVRE_OMBRE, CONTOUR))):
    lat = Image.new("RGBA", (3, 16), (0, 0, 0, 0))
    dl2 = ImageDraw.Draw(lat)
    for i, c in enumerate(cols):
        dl2.rectangle((i, 0, i, 15), fill=c + (255,))
    lat.save(os.path.join(SORTIE, "trou_levre_%s.png" % nom))
print("gouffres à fond fabriqués (16 formes x 3 variantes)")
