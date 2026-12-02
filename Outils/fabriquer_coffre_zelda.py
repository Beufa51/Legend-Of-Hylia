"""Fabrique le COFFRE du village (Assets/HD/v_coffre_1..5.png, 60x66 = image de jeu 20x22 x3) : coffre de bois à couvercle bombé,
bandes de fer, coins et serrure dorés ; 5 images : fermé, entrouvert (fente de lumière), qui s'ouvre, ouvert avec des pièces, ouvert qui brille.
Dessin ORIGINAL. À lancer APRÈS traiter_hd.py (qui écrit les anciens coffres)."""
import math
from PIL import Image, ImageDraw, ImageFilter

S = 4
W, H = 60 * S, 66 * S
BOIS = (150, 92, 46); BOIS_C = (186, 120, 62); BOIS_F = (104, 62, 32); CONTOUR = (50, 28, 16)
FER = (96, 100, 118); FER_C = (150, 156, 176); OR = (246, 196, 60); OR_F = (176, 118, 28)


def corps(d):
    # base : face avant en planches
    d.rounded_rectangle((26, 132, 214, 244), radius=14, fill=BOIS, outline=CONTOUR, width=5)
    for y in (160, 188, 216):
        d.line((30, y, 210, y), fill=BOIS_F, width=3)
    d.rectangle((30, 136, 210, 146), fill=BOIS_C)          # arête claire du haut
    for x in (52, 188):                                    # bandes de fer
        d.rectangle((x - 11, 132, x + 11, 244), fill=FER, outline=CONTOUR, width=4)
        d.line((x - 6, 138, x - 6, 238), fill=FER_C, width=3)
    for x, y in ((52, 150), (188, 150), (52, 228), (188, 228)):   # rivets dorés
        d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=OR, outline=OR_F, width=2)


def serrure(d, haut):
    d.rounded_rectangle((100, haut, 140, haut + 46), radius=8, fill=OR, outline=OR_F, width=4)
    d.ellipse((113, haut + 12, 127, haut + 26), fill=CONTOUR)
    d.polygon([(117, haut + 24), (123, haut + 24), (125, haut + 38), (115, haut + 38)], fill=CONTOUR)


def couvercle_ferme(d, dy=0):
    d.rounded_rectangle((26, 70 + dy, 214, 142 + dy), radius=44, fill=BOIS_C, outline=CONTOUR, width=5,
                        corners=(True, True, False, False))
    for x in (52, 188):
        d.rectangle((x - 11, 92 + dy, x + 11, 142 + dy), fill=FER, outline=CONTOUR, width=4)
        d.line((x - 6, 96 + dy, x - 6, 138 + dy), fill=FER_C, width=3)
    d.arc((40, 78 + dy, 200, 150 + dy), 200, 290, fill=(222, 160, 96), width=5)   # reflet sur le dessus


def interieur(d, lumiere):
    d.ellipse((36, 112, 204, 150), fill=(36, 18, 10), outline=CONTOUR, width=4)
    if lumiere:
        for (x, y, r) in ((84, 124, 15), (116, 120, 18), (150, 126, 14), (100, 132, 12), (134, 134, 13)):
            d.ellipse((x - r, y - r // 2 - 4, x + r, y + r // 2 + 4), fill=OR, outline=OR_F, width=3)
            d.ellipse((x - r // 2, y - r // 3 - 3, x + r // 3, y - 1), fill=(255, 236, 150))


def halo(im, force):
    g = Image.new("RGBA", im.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    gd.ellipse((50, 70, 190, 170), fill=(255, 220, 90, int(150 * force)))
    g = g.filter(ImageFilter.GaussianBlur(14))
    return Image.alpha_composite(g, im)


def frame(n):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((14, 232, 226, 258), fill=(0, 0, 0, 70))      # ombre au sol
    if n == 1:
        corps(d); couvercle_ferme(d); serrure(d, 118)
    elif n == 2:                                           # entrouvert : fente de lumière
        corps(d)
        d.rectangle((30, 120, 210, 138), fill=(255, 226, 120))
        couvercle_ferme(d, -14); serrure(d, 104)
        im = halo(im, 0.45)
    else:
        # couvercle rabattu en arrière (vu de face : sa doublure rouge), de plus en plus haut
        haut = {3: 80, 4: 50, 5: 46}[n]          # le couvercle reste accroché à la charnière (bord arrière du coffre)
        d.rounded_rectangle((42, haut, 198, 122), radius=22, fill=(120, 40, 36), outline=CONTOUR, width=5,
                            corners=(True, True, False, False))
        d.rounded_rectangle((54, haut + 12, 186, 118), radius=14, fill=(150, 58, 46))
        corps(d)
        interieur(d, n >= 4)
        im = halo(im, {3: 0.5, 4: 0.8, 5: 1.0}[n])
    return im.resize((60, 66), Image.LANCZOS)


if __name__ == "__main__":
    ims = [frame(n) for n in range(1, 6)]
    for n, im in enumerate(ims, 1):
        im.save(f"Assets/HD/v_coffre_{n}.png")
    c = Image.new("RGBA", (60 * 5 * 3, 66 * 3), (96, 168, 60, 255))
    for i, im in enumerate(ims):
        j = im.resize((180, 198), Image.LANCZOS); c.paste(j, (i * 180, 0), j)
    c.save("Outils/apercus/coffre_zelda.png")
    print("5 images de coffre écrites")
