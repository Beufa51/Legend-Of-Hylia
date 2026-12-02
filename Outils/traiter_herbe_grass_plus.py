"""Herbe À COUPER = les buissons ronds de la planche `Assets/Gemini/originaux/GRASS+.png` (400x224 pixels, fond transparent).
Les 4 buissons sont sur la rangée y 176-192 (cases de 16 px aux x 160, 176, 192, 208). Chacun est recadré sur ses pixels visibles,
posé en bas d'une case 16x16 (le pied sur le bas de la case), puis agrandi x3 SANS lissage (pixels nets) -> Assets/HD/v_herbe_haute_1..4.png (48x48)
+ version 16 px dans Assets/Gemini/tuiles/. À lancer APRÈS fabriquer_herbe_buisson.py (qu'il remplace)."""
import colorsys
from PIL import Image

SRC = "Assets/Gemini/originaux/GRASS+.png"
BUISSONS = [(160, 176), (176, 176), (192, 176), (208, 176)]   # coin haut-gauche des 4 cases

def verdir(im):
    """Les buissons de la planche sont un peu bleutés et sombres : on les ramène au vert franc du village (teinte -> jaune, plus clair)."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, sat, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            h = min(0.30, max(0.0, h - 0.07)) if h > 0.30 else h
            sat = min(1.0, sat * 0.95)
            v = min(1.0, v * 1.32)
            r2, g2, b2 = colorsys.hsv_to_rgb(h, sat, v)
            px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return im


if __name__ == "__main__":
    pl = Image.open(SRC).convert("RGBA")
    ims = []
    for n, (x, y) in enumerate(BUISSONS, 1):
        case = pl.crop((x, y, x + 16, y + 16))
        boite = case.getbbox()
        sprite = case.crop(boite)
        out = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        out.paste(sprite, ((16 - sprite.width) // 2, 15 - sprite.height), sprite)   # pied sur le bas de la case
        out = verdir(out)
        out.save(f"Assets/Gemini/tuiles/v_herbe_haute_{n}.png")
        out.resize((48, 48), Image.NEAREST).save(f"Assets/HD/v_herbe_haute_{n}.png")
        ims.append(out); print(n, boite, sprite.size)
    c = Image.new("RGBA", (16 * 4 * 8, 16 * 8), (96, 168, 60, 255))
    for i, im in enumerate(ims):
        j = im.resize((128, 128), Image.NEAREST); c.paste(j, (i * 128, 0), j)
    c.save("Outils/apercus/herbe_grass_plus.png")
