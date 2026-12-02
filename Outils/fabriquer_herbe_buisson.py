"""Fabrique l'HERBE À COUPER « buisson rond à croisillons » (inspirée de la référence `Assets/Gemini/originaux/herbes(1).png` de l'utilisateur,
REDESSINÉE de zéro : on ne réutilise pas ses pixels) : un buisson vu de dessus, contour sombre, 9 lobes verts séparés par des rigoles sombres
en croix (1 lobe central, 4 lobes de côté, 4 petits lobes d'angle), lumière en haut à gauche.
Écrit Assets/HD/v_herbe_haute_1..3.png (48x48 = 16x16 jeu x3) + 16 px (Assets/Gemini/tuiles/). À lancer APRÈS fabriquer_herbe_zelda.py (qu'il remplace)."""
from PIL import Image, ImageDraw, ImageChops

S = 8
HD = 48
N = HD * S
CONTOUR = (18, 46, 24)
RIGOLE = (22, 58, 28)
PALETTES = [   # (ombre, moyen, clair, reflet)
    ((38, 130, 40), (66, 170, 52), (108, 206, 70), (170, 238, 110)),
    ((44, 124, 36), (78, 168, 46), (124, 204, 62), (186, 236, 100)),   # un peu plus jaune
    ((34, 134, 52), (60, 176, 70), (100, 212, 92), (166, 240, 130)),   # un peu plus bleue
]


def lobe(d, boite, pal):
    x0, y0, x1, y1 = boite
    r = (x1 - x0) * 0.28
    d.rounded_rectangle(boite, radius=r, fill=pal[1])
    # ombre en bas à droite, lumière en haut à gauche
    d.rounded_rectangle((x0 + (x1 - x0) * 0.10, y0 + (y1 - y0) * 0.45, x1, y1), radius=r, fill=pal[0])
    d.rounded_rectangle((x0, y0, x1 - (x1 - x0) * 0.12, y1 - (y1 - y0) * 0.28), radius=r, fill=pal[1])
    d.rounded_rectangle((x0 + (x1 - x0) * 0.12, y0 + (y1 - y0) * 0.10, x0 + (x1 - x0) * 0.62, y0 + (y1 - y0) * 0.50), radius=r * 0.7, fill=pal[2])
    d.ellipse((x0 + (x1 - x0) * 0.20, y0 + (y1 - y0) * 0.16, x0 + (x1 - x0) * 0.40, y0 + (y1 - y0) * 0.30), fill=pal[3])


def buisson(pal):
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx = N / 2
    cy = N * 0.55
    R = N * 0.43
    d.ellipse((cx - R * 0.95, cy + R * 0.62, cx + R * 0.95, cy + R * 1.0), fill=(0, 0, 0, 70))      # ombre au sol
    d.ellipse((cx - R - S * 2, cy - R - S * 2, cx + R + S * 2, cy + R + S * 2), fill=CONTOUR)       # contour
    corps = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    c = ImageDraw.Draw(corps)
    c.ellipse((cx - R, cy - R, cx + R, cy + R), fill=RIGOLE)                                         # fond = rigoles sombres
    u = R * 2 / 3.0                                                                                  # unité de la grille 3x3
    g = S * 1.4
    cases = [(-1, -1), (0, -1), (1, -1), (-1, 0), (0, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]
    for gx, gy in cases:
        x0 = cx + (gx - 0.5) * u * 1.0 * (1 if gx == 0 else 1)
        w = u * (1.0 if gx == 0 else 0.88)
        h = u * (1.0 if gy == 0 else 0.88)
        bx = cx + gx * u * 1.0 - w / 2
        by = cy + gy * u * 1.0 - h / 2
        lobe(c, (bx + g / 2, by + g / 2, bx + w - g / 2, by + h - g / 2), pal)
    masque = Image.new("L", (N, N), 0)
    ImageDraw.Draw(masque).ellipse((cx - R, cy - R, cx + R, cy + R), fill=255)
    corps.putalpha(ImageChops.multiply(corps.getchannel("A"), masque))
    im = Image.alpha_composite(im, corps)
    out = im.resize((HD, HD), Image.LANCZOS)
    px = out.load()
    for y in range(HD):
        for x in range(HD):
            r, g2, b, a = px[x, y]
            if 0 < a < 255:                                  # pas de frange claire au bord
                px[x, y] = (CONTOUR[0], CONTOUR[1], CONTOUR[2], a) if a > 40 else (0, 0, 0, a)
    return out


if __name__ == "__main__":
    ims = [buisson(p) for p in PALETTES]
    for n, im in enumerate(ims, 1):
        im.save(f"Assets/HD/v_herbe_haute_{n}.png")
        im.resize((16, 16), Image.LANCZOS).save(f"Assets/Gemini/tuiles/v_herbe_haute_{n}.png")
    c = Image.new("RGBA", (144 * 3, 144), (96, 168, 60, 255))
    for i, im in enumerate(ims):
        j = im.resize((144, 144), Image.NEAREST); c.paste(j, (i * 144, 0), j)
    c.save("Outils/apercus/herbe_buisson.png")
    print("3 buissons écrits")
