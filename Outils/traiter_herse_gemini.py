"""Herse de face peinte par Gemini (originaux/forteresse herse.jpeg) -> Assets/HD/herse_peinte_48x32.png (+ tuile 16 px)
et herse_peinte_16x32 (bande étroite tirée des mêmes barreaux). À LANCER APRÈS traiter_forteresse.py et fabriquer_herse_acier.py.
On ne garde que la GRILLE (barreaux, traverses, pointes) dans l'ouverture de l'arche : l'arche et le mur sont déjà peints dans les salles.
Les vides entre barreaux deviennent bleu nuit (le couloir derrière)."""
import os
import numpy as np
from scipy import ndimage
from PIL import Image

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(R, "Assets", "Gemini", "originaux", "forteresse herse.jpeg")
FOND = (14, 18, 32)
K = 3

im = Image.open(SRC).convert("RGB")
a = np.array(im).astype(int)
H, W = a.shape[:2]
mag = (a[:, :, 0] > 190) & (a[:, :, 2] > 190) & (a[:, :, 1] < 110)
# ne garder que la moitié gauche (herse de face)
mag[:, int(W * 0.62):] = False
lab, n = ndimage.label(mag)
fond = lab == lab[0, 0]
trous = mag & ~fond & (lab != 0)
ys, xs = np.nonzero(trous)
xl, xr = xs.min(), xs.max()
# haut de l'ouverture par colonne (interpolé sous les barreaux), bas = pointes
haut = np.full(W, np.nan)
for x in range(xl, xr + 1):
    col = np.nonzero(trous[:, x])[0]
    if len(col):
        haut[x] = col.min()
ok = ~np.isnan(haut)
idx = np.arange(W)
sommet = np.nanmin(haut[ok])
cx, rr = (xl + xr) / 2.0, (xr - xl) / 2.0
haut = np.array([sommet + rr - np.sqrt(max(rr * rr - (x - cx) ** 2, 0.0)) for x in idx])   # voûte en demi-cercle
bas = ys.max() + int(0.02 * H)   # pointes qui dépassent un peu des vides
# mur de pierre = pixels non bleu-sombre sous la voûte : on garde seulement le fer (bleu) et les vides
out = np.zeros((bas - int(haut[xl:xr + 1].min()), xr - xl + 1, 4), dtype=np.uint8)
y0 = int(haut[xl:xr + 1].min())
for x in range(xl, xr + 1):
    for y in range(int(haut[x]) - 2, bas):
        if y < y0:
            continue
        px = a[y, x]
        if trous[y, x] or mag[y, x]:
            out[y - y0, x - xl] = (*FOND, 255)
        else:
            # fer des barreaux : bleu plus sombre/saturé que la pierre grise
            r, g, b = px
            fer = b - r > 18 and r < 150
            sous_haut = y >= haut[x]
            if fer and sous_haut:
                out[y - y0, x - xl] = (r, g, b, 255)
            elif sous_haut and y < bas - 1 and not (b - r <= 18 and r > 100 and y > ys.max()):
                out[y - y0, x - xl] = (*FOND, 255)
# masque en arche : hors de la voûte = transparent
for x in range(xl, xr + 1):
    for y in range(0, max(0, int(haut[x]) - y0)):
        out[y, x - xl, 3] = 0
grille = Image.fromarray(out)

def poser(taille_jeu, ouv, contenu, nom, en_haut=False):
    w, h = taille_jeu
    toile = Image.new("RGBA", (w * K, h * K), (0, 0, 0, 0))
    ow, oh = ouv
    g = contenu.resize((ow * K, oh * K), Image.LANCZOS)
    toile.alpha_composite(g, ((w - ow) * K // 2, 0 if en_haut else (h - oh) * K))
    toile.save(os.path.join(R, "Assets", "HD", "herse_peinte_%dx%d.png" % (w, h)))
    toile.resize((w, h), Image.BOX).save(os.path.join(R, "Assets", "Gemini", "tuiles", "herse_peinte_%dx%d.png" % (w, h)))

# 48x32 : ouverture de l'arche peinte ~30 px de large, toute la hauteur
poser((48, 32), (30, 32), grille, "48x32")
# 48x48 : arche haute (Sagesse 1, porte de 3 rangées) ; la voûte de l'image est calée sur le haut de la porte
poser((48, 48), (30, 42), grille, "48x48", en_haut=True)
# 32x32 : bouche du tunnel peint de Sagesse 3 (mur de GAUCHE : la grille se voit DE CÔTÉ) = la herse en perspective de la planche
def grille_de_cote():
    from PIL import ImageDraw
    lab2, _ = ndimage.label(mag0)
    fond2 = lab2 == lab2[0, W - 1]
    tr2 = mag0 & ~fond2 & (lab2 != 0)
    ys2, xs2 = np.nonzero(tr2)
    x0, x1, y0, y1 = xs2.min() - 70, xs2.max() + 90, ys2.min() - 40, ys2.max() + 110
    sub = a[y0:y1, x0:x1]
    r, g, b = sub[..., 0], sub[..., 1], sub[..., 2]
    fer = (b - r > 22) & (r < 140)
    pol = Image.new("L", (sub.shape[1], sub.shape[0]), 0)
    ImageDraw.Draw(pol).polygon([(66, 235), (75, 190), (110, 115), (150, 60), (200, 28), (245, 20), (272, 25), (272, 630), (215, 690), (150, 715), (100, 735), (68, 680)], fill=255)
    m = np.array(pol) > 0
    frange = (r > g + 40) & (b > g + 40)              # liseré rose du fond magenta
    o = np.zeros(sub.shape[:2] + (4,), np.uint8)
    o[m] = (*FOND, 255)
    k = m & fer & ~frange
    o[k, :3] = sub[k]
    return Image.fromarray(o).crop((66, 20, 273, 740))

mag0 = (a[:, :, 0] > 190) & (a[:, :, 2] > 190) & (a[:, :, 1] < 110)
mag0[:, :int(W * 0.62)] = False
poser((32, 32), (16, 32), grille_de_cote(), "32x32")
# 16x32 : bande étroite (3 barreaux centraux) pour les arches de côté
c = grille.width // 2
bande = grille.crop((c - grille.width // 5, 0, c + grille.width // 5, grille.height))
poser((16, 32), (13, 32), bande, "16x32")
print("herses Gemini écrites", grille.size)
