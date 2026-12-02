"""Herbe À COUPER = vraies TOUFFES d'herbe (quelques brins pointus en éventail, contour sombre), pas des buissons ronds :
on comprend tout de suite que c'est de l'herbe qu'on peut faucher. Dessinées en code à 16 px, 4 variantes
-> Assets/HD/v_herbe_haute_1..4.png (x3, pixels nets) + Assets/Gemini/tuiles/. REMPLACE traiter_herbe_grass_plus.py pour ces 4 images."""
from PIL import Image, ImageDraw

CLAIR, MOYEN, FONCE, CONTOUR = (168, 224, 76, 255), (104, 184, 56, 255), (62, 134, 48, 255), (28, 70, 40, 255)

# chaque brin : (x du pied, x de la pointe, y de la pointe, épaisseur du pied) ; le pied est sur la ligne 14
VARIANTES = [
    [(4, 2, 6, 3), (8, 8, 2, 3), (12, 14, 6, 3), (6, 5, 4, 2), (10, 11, 4, 2)],
    [(3, 1, 7, 3), (6, 5, 3, 3), (9, 10, 1, 3), (12, 14, 5, 3)],
    [(4, 3, 5, 3), (7, 8, 1, 3), (10, 12, 4, 3), (13, 15, 8, 2), (2, 0, 9, 2)],
    [(5, 3, 4, 3), (8, 8, 2, 3), (11, 13, 4, 3), (3, 1, 8, 2), (13, 15, 8, 2)],
]

def brin(forme, pied, pointe, haut, large, couleur):
    """Un brin = triangle étroit du pied (largeur `large`) vers la pointe."""
    forme.polygon([(pied - large // 2, 14), (pied + large // 2 + (large % 2), 14), (pointe, haut)], fill=couleur)

def touffe(brins):
    corps = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(corps)
    for i, (pied, pointe, haut, large) in enumerate(brins):          # le fond d'abord (plus foncé), le devant plus clair
        brin(d, pied, pointe, haut, large, FONCE if i % 3 == 0 else MOYEN)
    for pied, pointe, haut, large in brins[:3]:                      # nervure claire au milieu des brins du devant
        d.line([(pied, 13), (pointe, haut + 2)], fill=CLAIR)
    px = corps.load()
    # contour sombre = pixels vides voisins d'un pixel plein (4 voisins), sans manger la touffe
    out = corps.copy(); po = out.load()
    for y in range(16):
        for x in range(16):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < 16 and 0 <= ny < 16 and px[nx, ny][3] > 0:
                        po[x, y] = CONTOUR; break
    for x in range(2, 14):                                           # petite ombre de terre au pied
        if po[x, 15][3] == 0 and po[x, 14][3] > 0:
            po[x, 15] = (40, 90, 40, 140)
    return out

if __name__ == "__main__":
    ims = []
    for n, brins in enumerate(VARIANTES, 1):
        im = touffe(brins)
        im.save(f"Assets/Gemini/tuiles/v_herbe_haute_{n}.png")
        im.resize((48, 48), Image.NEAREST).save(f"Assets/HD/v_herbe_haute_{n}.png")
        ims.append(im)
    c = Image.new("RGBA", (16 * 4 * 6, 16 * 6), (96, 168, 60, 255))
    for i, im in enumerate(ims):
        j = im.resize((96, 96), Image.NEAREST); c.paste(j, (i * 96, 0), j)
    c.save("Outils/apercus/touffes.png")
