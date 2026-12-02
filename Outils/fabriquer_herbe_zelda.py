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
    """Un buisson d'herbe BOMBÉ : dôme vert à bord festonné (lobes arrondis), plis sombres, quelques brins qui dépassent."""
    rnd = random.Random(graine)
    N = HD * S
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, pied = N * 0.5, N * 0.88
    d.ellipse((cx - N * 0.40, pied - N * 0.07, cx + N * 0.40, pied + N * 0.08), fill=(0, 0, 0, 70))
    lobes = []
    n = 5
    for i in range(n):
        t = i / (n - 1)
        x = cx + (t - 0.5) * N * 0.62
        haut = N * (0.40 + 0.16 * math.sin(math.pi * t)) + rnd.uniform(-N * 0.02, N * 0.02)
        r = N * (0.15 + 0.03 * math.sin(math.pi * t))
        lobes.append((x, pied - haut + r, r))
    # contour d'abord (lobes + socle un peu plus grands), puis remplissage en deux tons
    socle = (cx - N * 0.36, pied - N * 0.34, cx + N * 0.36, pied + N * 0.02)
    d.ellipse(tuple(c + (-S * 2 if k < 2 else S * 2) for k, c in enumerate(socle)), fill=CONTOUR)
    for x, y, r in lobes:
        d.ellipse((x - r - S * 2, y - r - S * 2, x + r + S * 2, y + r + S * 2), fill=CONTOUR)
    d.ellipse(socle, fill=FONCES[0])
    for x, y, r in lobes:
        d.ellipse((x - r, y - r, x + r, y + r), fill=MOYENS[0])
    # reflet clair en haut à gauche de chaque lobe + pli sombre entre les lobes
    for x, y, r in lobes:
        d.ellipse((x - r * 0.62, y - r * 0.72, x + r * 0.15, y - r * 0.02), fill=CLAIRS[0])
    # quelques brins pointus qui dépassent du dôme
    for k in range(4):
        x = cx + rnd.uniform(-N * 0.22, N * 0.22)
        y0 = pied - N * rnd.uniform(0.48, 0.56)
        h = N * rnd.uniform(0.10, 0.16)
        d.polygon([(x - S * 3, y0 + S * 2), (x + rnd.uniform(-S * 3, S * 3), y0 - h), (x + S * 3, y0 + S * 2)], fill=CLAIRS[1], outline=CONTOUR)
    if fleur:
        for dx, dy in ((-0.10, -0.52), (0.13, -0.46)):
            fx, fy = cx + N * dx, pied + N * dy
            for a in range(5):
                an = TAU_ * a / 5
                d.ellipse((fx + math.cos(an) * N * 0.035 - N * 0.028, fy + math.sin(an) * N * 0.035 - N * 0.028,
                           fx + math.cos(an) * N * 0.035 + N * 0.028, fy + math.sin(an) * N * 0.035 + N * 0.028),
                          fill=(255, 150, 175), outline=(150, 60, 90))
            d.ellipse((fx - N * 0.022, fy - N * 0.022, fx + N * 0.022, fy + N * 0.022), fill=(250, 200, 60))
    # on rétrécit un peu et on recentre : la touffe ne touche plus les bords de l'image (plus de feuille coupée sur le côté)
    petit = im.resize((int(HD * 0.86), int(HD * 0.86)), Image.LANCZOS)
    out = Image.new("RGBA", (HD, HD), (0, 0, 0, 0))
    out.paste(petit, ((HD - petit.width) // 2, HD - petit.height - 1), petit)
    # pixels translucides du bord : couleur du contour (jamais de frange claire)
    px = out.load()
    for y in range(HD):
        for x in range(HD):
            r, g, b, a = px[x, y]
            if 0 < a < 255:
                px[x, y] = (CONTOUR[0], CONTOUR[1], CONTOUR[2], a) if a > 40 else (0, 0, 0, a)
    return out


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
