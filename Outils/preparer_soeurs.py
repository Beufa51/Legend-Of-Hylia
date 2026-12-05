"""Romane et Valentine, les deux soeurs de la boutique de décoration.
Deux des plus jolis habitants (cheveux roux longs / blonds), avec une robe rose pour l'une et violette pour l'autre,
pour qu'on ne les confonde ni avec Colette (Woman) ni avec le pêcheur.
Écrit Assets/HD/pnj_Romane*.png et pnj_Valentine*.png (même format que les autres habitants).
À lancer APRÈS preparer_pnj_cheveux.py :  python3 Outils/preparer_soeurs.py"""
import colorsys
from PIL import Image

HD = "Assets/HD/"
# nom : (habitant de départ, teinte visée de la robe en degrés, saturation x, luminosité x)
SOEURS = {
    "Romane": ("Woman", 335, 1.05, 1.15),        # cheveux rouges, robe rose
    "Valentine": ("Villager5", 285, 0.95, 1.10), # cheveux blonds, robe violette
}
SUFFIXES = ["", "_repos", "_marche"]


def recolorer(img, teinte, sat, lum):
    img = img.convert("RGBA")
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            deg = h * 360
            # les vêtements sont bleu-vert / vert / violet ; la peau, les cheveux et les bottes (jaune-orange-brun) ne bougent pas
            if 100 <= deg <= 290 and s > 0.18:
                h = teinte / 360
                s = min(1.0, s * sat)
                v = min(1.0, v * lum)
                r, g, b = (round(c * 255) for c in colorsys.hsv_to_rgb(h, s, v))
                px[x, y] = (r, g, b, a)
    return img


for nom, (source, teinte, sat, lum) in SOEURS.items():
    for suf in SUFFIXES:
        try:
            im = Image.open(f"{HD}pnj_{source}{suf}.png")
        except FileNotFoundError:
            continue
        recolorer(im, teinte, sat, lum).save(f"{HD}pnj_{nom}{suf}.png")
        print("écrit", f"pnj_{nom}{suf}.png")
