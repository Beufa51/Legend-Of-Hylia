"""Fabrique le COFFRE du village (Assets/HD/v_coffre_1..5.png, 60x66 = image de jeu 20x22 x3) en VRAI PIXEL ART : dessiné sur une grille de 30x33
puis agrandi x2 sans lissage (même rendu net que le héros et les habitants). Coffre royal : bois brun-rouge à planches, bandes dorées,
couvercle bombé, serrure dorée à gemme. 5 images : fermé, fermé qui brille (fente de lumière), couvercle qui se lève, ouvert avec des pièces, ouvert qui brille.
Dessin ORIGINAL. À lancer APRÈS traiter_hd.py (qui écrit les anciens coffres)."""
from PIL import Image

W, H = 30, 33
C = (38, 20, 18)                                  # contour
BOIS = [(150, 78, 48), (128, 62, 38), (104, 48, 30)]   # clair, moyen, sombre
OR = [(255, 226, 120), (240, 180, 50), (170, 108, 28)]  # clair, moyen, sombre
INT = (58, 24, 24)                                # intérieur rouge sombre
INT2 = (96, 40, 36)


def rect(px, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if 0 <= x < W and 0 <= y < H:
                px[x, y] = c + (255,)


def corps(px):
    rect(px, 4, 18, 25, 28, C)                    # contour
    rect(px, 5, 19, 24, 27, BOIS[1])
    rect(px, 5, 19, 24, 20, BOIS[0])              # haut éclairé
    rect(px, 5, 26, 24, 27, BOIS[2])              # bas dans l'ombre
    for y in (22, 24):                            # joints de planches
        rect(px, 5, y, 24, y, BOIS[2])
    for x0 in (7, 20):                            # bandes dorées
        rect(px, x0, 18, x0 + 2, 28, C)
        rect(px, x0 + 1, 19, x0 + 1, 27, OR[1])
        rect(px, x0, 19, x0, 27, OR[0])
        rect(px, x0 + 2, 19, x0 + 2, 27, OR[2])
    rect(px, 6, 29, 24, 30, (0, 0, 0))            # ombre au sol
    for x in range(6, 25):
        px[x, 29] = (30, 40, 24, 110)
        px[x, 30] = (30, 40, 24, 70)


def serrure(px, y):
    rect(px, 12, y, 17, y + 6, C)
    rect(px, 13, y + 1, 16, y + 5, OR[1])
    rect(px, 13, y + 1, 16, y + 1, OR[0])
    rect(px, 13, y + 5, 16, y + 5, OR[2])
    rect(px, 14, y + 2, 15, y + 3, C)             # trou de serrure
    px[14, y + 4] = C + (255,)


def couvercle(px, dy=0, ferme=True):
    rect(px, 4, 9 + dy, 25, 18 + dy, C)
    rect(px, 5, 10 + dy, 24, 17 + dy, BOIS[1])
    rect(px, 5, 9 + dy, 24, 9 + dy, C)
    for (x0, x1, y) in ((4, 5, 9), (24, 25, 9), (4, 4, 10), (25, 25, 10)):      # coins arrondis
        rect(px, x0, y + dy, x1, y + dy, (0, 0, 0, 0)[:3]) if False else None
    for x in (4, 25):
        px[x, 9 + dy] = (0, 0, 0, 0)
    rect(px, 7, 10 + dy, 22, 11 + dy, BOIS[0])    # dessus éclairé
    rect(px, 5, 16 + dy, 24, 17 + dy, BOIS[2])
    for x0 in (7, 20):
        rect(px, x0, 9 + dy, x0 + 2, 18 + dy, C)
        rect(px, x0 + 1, 10 + dy, x0 + 1, 17 + dy, OR[1])
        rect(px, x0, 10 + dy, x0, 17 + dy, OR[0])
        rect(px, x0 + 2, 10 + dy, x0 + 2, 17 + dy, OR[2])


def interieur(px):
    rect(px, 5, 15, 24, 19, C)
    rect(px, 6, 16, 23, 19, INT)
    rect(px, 6, 16, 23, 16, INT2)


def pieces(px, eclat=False):
    for (x, y, n) in ((9, 15, 0), (13, 14, 1), (17, 15, 0), (21, 14, 1), (11, 17, 1), (15, 17, 0), (19, 17, 1)):
        rect(px, x, y, x + 2, y + 1, C)
        rect(px, x, y, x + 1, y + 1, OR[n])
        px[x, y] = OR[0] + (255,)
    if eclat:
        for (x, y) in ((6, 12), (24, 11), (15, 10), (10, 9), (21, 8)):
            rect(px, x - 1, y, x + 1, y, (255, 250, 200))
            rect(px, x, y - 1, x, y + 1, (255, 250, 200))


def dessiner(i):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    if i in (1, 2):
        corps(px)
        couvercle(px, 0)
        serrure(px, 14)
        if i == 2:                                 # fente de lumière entre couvercle et corps
            rect(px, 5, 18, 24, 18, (255, 244, 170))
            rect(px, 4, 17, 25, 17, (255, 226, 120))
    elif i == 3:
        corps(px)
        interieur(px)
        couvercle(px, -6)
        rect(px, 6, 17, 23, 18, INT)
    else:
        corps(px)
        interieur(px)
        pieces(px, eclat=(i == 5))
        rect(px, 5, 8, 24, 13, C)                  # couvercle rabattu vers l'arrière
        rect(px, 6, 9, 23, 12, INT2)
        rect(px, 6, 9, 23, 9, (130, 60, 52))
        pieces(px, eclat=(i == 5))
        for x0 in (7, 20):
            rect(px, x0, 8, x0 + 2, 13, C)
            rect(px, x0 + 1, 9, x0 + 1, 12, OR[1])
    return im.resize((W * 2, H * 2), Image.NEAREST)


for i in range(1, 6):
    dessiner(i).save(f"Assets/HD/v_coffre_{i}.png")
print("coffres écrits")
