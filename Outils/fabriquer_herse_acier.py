"""Herses des salles peintes de la Forteresse, redessinées dans le style du décor (acier bleu-gris nuancé, barreaux ronds
ombrés, fond d'arche sombre) au lieu de barreaux noirs plats. A lancer APRÈS traiter_forteresse.py (qui écrit l'ancienne version).
Écrit Assets/HD/herse_peinte_48x32.png / _16x32.png (x3) et Assets/Gemini/tuiles/ (taille jeu)."""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, os
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K, S = 3, 4          # x3 = taille HD du jeu ; x4 = sur-échantillonnage pour des bords doux

CONTOUR = np.array((18, 24, 38)); OMBRE = np.array((48, 60, 84)); MILIEU = np.array((96, 114, 142)); CLAIR = np.array((164, 186, 212))
FOND_HAUT = np.array((12, 16, 28)); FOND_BAS = np.array((30, 40, 62))


def barreau(arr, x0, x1, y0, y1, masque):
    """Un barreau vertical rond : dégradé de gauche (reflet) à droite (ombre), contour sombre."""
    for x in range(x0, x1):
        t = (x - x0) / max(1, x1 - x0 - 1)                       # 0 gauche -> 1 droite
        if t < 0.18 or t > 0.9: c = CONTOUR
        elif t < 0.38: c = CLAIR
        elif t < 0.62: c = MILIEU
        else: c = OMBRE
        for y in range(y0, y1):
            if masque[y, x]:
                arr[y, x, :3] = c
                arr[y, x, 3] = 255


def herse_fond(w, h):
    """Herse verticale d'une arche de fond (haut arrondi) : w x h en pixels HD."""
    W, H = w * K * S, h * K * S
    arr = np.zeros((H, W, 4), dtype=np.uint8)
    x0, x1 = 9 * K * S, 39 * K * S
    cx, r = 24 * K * S, 16 * K * S
    yy, xx = np.mgrid[0:H, 0:W]
    dedans = (xx >= x0) & (xx <= x1) & ((yy >= r) | ((xx - cx) ** 2 + (yy - r) ** 2 <= r * r))
    # fond de l'arche : bleu nuit qui s'éclaircit vers le bas (la herse ne laisse plus voir « à travers »)
    t = (yy / H)[..., None]
    fond = FOND_HAUT * (1 - t) + FOND_BAS * t
    arr[..., :3] = np.where(dedans[..., None], fond, 0).astype(np.uint8)
    arr[..., 3] = np.where(dedans, 255, 0)
    lg = 4 * K * S                                                # barreau : 4 px jeu de large
    pas = 6 * K * S
    xs = list(range(x0 + 2 * K * S, x1 - 3 * K * S, pas))
    for x in xs:
        barreau(arr, x, x + lg, 0, H - 3 * K * S, dedans)
        # pointe en bas
        pointe = (xx >= x) & (xx < x + lg) & (yy >= H - 3 * K * S) & (yy < H - K * S) & \
                 (np.abs(xx - (x + lg / 2)) <= (H - K * S - yy) * lg / (4.0 * K * S) * 0.9)
        arr[pointe] = np.append(OMBRE, 255)
    for yc in (9 * K * S, 21 * K * S):                            # traverses d'acier avec rivets
        ep = 3 * K * S
        for y in range(yc, yc + ep):
            u = (y - yc) / (ep - 1)
            c = CONTOUR if (u < 0.12 or u > 0.88) else (CLAIR if u < 0.4 else (MILIEU if u < 0.7 else OMBRE))
            band = dedans[y, :]
            arr[y, band, :3] = c
            arr[y, band, 3] = 255
        for x in xs:
            cx_, cy_ = x + lg // 2, yc + ep // 2
            arr[cy_ - 3 * S // 2: cy_ + 3 * S // 2, cx_ - 3 * S // 2: cx_ + 3 * S // 2, :3] = CLAIR
    # liseré d'ombre en haut de l'arche (profondeur)
    ombre = dedans & (yy < 3 * K * S)
    arr[ombre, :3] = (arr[ombre, :3] * 0.6).astype(np.uint8)
    return Image.fromarray(arr, "RGBA").resize((w * K, h * K), Image.LANCZOS)


def herse_cote(w, h):
    """Herse horizontale d'une arche de côté (barreaux horizontaux + 2 montants)."""
    W, H = w * K * S, h * K * S
    arr = np.zeros((H, W, 4), dtype=np.uint8)
    yy = np.arange(H)[:, None]
    t = yy / H
    arr[..., :3] = (FOND_HAUT * (1 - t) + FOND_BAS * t).astype(np.uint8)[:, None, :].repeat(W, 1) if False else \
        (FOND_HAUT[None, None, :] * (1 - t[..., None]) + FOND_BAS[None, None, :] * t[..., None]).repeat(W, 1).astype(np.uint8)
    arr[..., 3] = 255
    ep = 4 * K * S
    for y in range(K * S, H - ep, 5 * K * S):
        for j in range(ep):
            u = j / (ep - 1)
            c = CONTOUR if (u < 0.15 or u > 0.88) else (CLAIR if u < 0.4 else (MILIEU if u < 0.65 else OMBRE))
            arr[y + j, 2 * K * S: W - 2 * K * S, :3] = c
    for x in (4 * K * S, 10 * K * S):                              # montants verticaux
        barreau(arr, x, x + 2 * K * S, 0, H, np.ones((H, W), bool))
    return Image.fromarray(arr, "RGBA").resize((w * K, h * K), Image.LANCZOS)


for (w, h, f) in ((48, 32, herse_fond), (16, 32, herse_cote)):
    hd = f(w, h)
    hd.save(os.path.join(R, "Assets", "HD", "herse_peinte_%dx%d.png" % (w, h)))
    hd.resize((w, h), Image.LANCZOS).save(os.path.join(R, "Assets", "Gemini", "tuiles", "herse_peinte_%dx%d.png" % (w, h)))
print("ok")
