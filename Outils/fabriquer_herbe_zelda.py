"""Fabrique les touffes d'HERBE À COUPER « façon Zelda » : un buisson d'herbe rond et dense (feuilles larges en éventail,
contour vert sombre, reflet clair en haut à gauche), bien plus satisfaisant à couper que de longs brins.
Écrit Assets/HD/v_herbe_haute_1..3.png (48x48 = image de 16x16 jeu x3, c'est ce que le jeu préfère) et la version 16 px
(Assets/Gemini/tuiles/). À lancer APRÈS traiter_hd.py et fabriquer_herbe_coupable.py (qui écrivent les anciennes touffes).
Dessin ORIGINAL (aucun sprite d'un autre jeu)."""
import math, random
from PIL import Image, ImageDraw, ImageFilter

S = 4                      # sur-échantillonnage
HD = 48
CONTOUR = (28, 84, 36)
FONCES = [(44, 128, 48), (52, 142, 52)]
MOYENS = [(76, 176, 62), (88, 190, 66)]
CLAIRS = [(132, 222, 84), (156, 234, 100)]


def feuille(d, base, angle, long, large, couleur, nervure, contour=True):
    """Une feuille pointue : de `base` vers l'angle donné, bombée au milieu."""
    bx, by = base
    ca, sa = math.cos(angle), math.sin(angle)
    pts_g, pts_d = [], []
    n = 12
    for i in range(n + 1):
        t = i / n
        w = large * math.sin(math.pi * min(1.0, t * 0.95 + 0.05)) ** 0.8 * (1 - 0.15 * t)
        # légère courbure : la pointe retombe vers l'extérieur
        cx = bx + ca * long * t + (-sa) * (long * 0.10 * t * t)
        cy = by + sa * long * t + (ca) * (long * 0.10 * t * t)
        nx, ny = -sa, ca
        pts_g.append((cx + nx * w, cy + ny * w))
        pts_d.append((cx - nx * w, cy - ny * w))
    poly = pts_g + pts_d[::-1]
    d.polygon(poly, fill=couleur, outline=CONTOUR if contour else None)
    if contour:
        d.line(poly + [poly[0]], fill=CONTOUR, width=S * 2 // 2 + 1)
    # nervure claire au milieu
    mid = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(pts_g, pts_d)]
    d.line(mid[1:-2], fill=nervure, width=max(1, S // 2))


def touffe(graine, fleur=False):
    rnd = random.Random(graine)
    N = HD * S
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, pied = N * 0.5, N * 0.90
    # ombre au sol
    d.ellipse((cx - N * 0.36, pied - N * 0.07, cx + N * 0.36, pied + N * 0.08), fill=(0, 0, 0, 70))
    # rangée du fond (sombre), puis milieu, puis devant (clair) : un éventail de feuilles larges
    rangs = [
        (FONCES, 8, 0.50, 0.10, 0.85),
        (MOYENS, 7, 0.42, 0.108, 0.68),
        (CLAIRS, 5, 0.32, 0.10, 0.46),
    ]
    for couleurs, nb, long, large, ouverture in rangs:
        for i in range(nb):
            t = (i + 0.5) / nb
            ang = -math.pi / 2 + (t - 0.5) * ouverture * math.pi * 1.35 + rnd.uniform(-0.09, 0.09)
            base = (cx + rnd.uniform(-N * 0.03, N * 0.03), pied - N * 0.01)
            feuille(d, base, ang, N * long * rnd.uniform(0.9, 1.08), N * large,
                    rnd.choice(couleurs), tuple(min(255, c + 36) for c in couleurs[0]))
    if fleur:
        for k, (dx, dy) in enumerate([(-0.10, -0.30), (0.12, -0.24)]):
            fx, fy = cx + N * dx, pied + N * dy
            for a in range(5):
                an = TAU_ * a / 5
                d.ellipse((fx + math.cos(an) * N * 0.035 - N * 0.028, fy + math.sin(an) * N * 0.035 - N * 0.028,
                           fx + math.cos(an) * N * 0.035 + N * 0.028, fy + math.sin(an) * N * 0.035 + N * 0.028),
                          fill=(255, 250, 235), outline=(150, 110, 90))
            d.ellipse((fx - N * 0.022, fy - N * 0.022, fx + N * 0.022, fy + N * 0.022), fill=(250, 200, 60))
    return im.resize((HD, HD), Image.LANCZOS)


TAU_ = 2 * math.pi
if __name__ == "__main__":
    for n, (graine, fleur) in enumerate([(3, False), (11, False), (23, True)], 1):
        hd = touffe(graine, fleur)
        hd.save(f"Assets/HD/v_herbe_haute_{n}.png")
        hd.resize((16, 16), Image.LANCZOS).save(f"Assets/Gemini/tuiles/v_herbe_haute_{n}.png")
    ims = [Image.open(f"Assets/HD/v_herbe_haute_{n}.png") for n in (1, 2, 3)]
    c = Image.new("RGBA", (48 * 3 * 3, 48 * 3), (96, 168, 60, 255))
    for i, im in enumerate(ims):
        j = im.resize((144, 144), Image.LANCZOS); c.paste(j, (i * 144, 0), j)
    c.save("Outils/apercus/herbe_zelda.png")
    print("3 touffes écrites")
