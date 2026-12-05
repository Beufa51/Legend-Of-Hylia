"""SOL RICHE façon pack « TILESET VILLAGE TOP DOWN » (Assets/TILESET VILLAGE TOP DOWN/, cases 16 px, utilisation dans le jeu autorisée par l'utilisateur) :
- HERBE : 12 variantes `v_herbe_sol_1..12` = l'herbe du village + un détail du pack posé dessus (fleurs orange / bleues, touffes, rochers),
  retournées pour que rien ne se répète ; `exterieur.gd` en pose sur ~1 case sur 2 (avant : 1 sur 4).
- CHEMIN : terre brune du pack (au lieu du sable beige) avec liseré d'herbe sombre au bord (contour net) et petites taches / cailloux du pack
  (variantes `v_chemin_<...>_v1..v4`, choisies par `exterieur.gd` selon la case). Les masques (bords ondulés) sont les mêmes que ceux de traiter_hd.py.
À LANCER APRÈS traiter_hd.py (qui écrit herbe de base et chemin beige) et les autres outils de sol, AVANT generer_village.py. Sortie : Assets/HD/ (x3, sans lissage)."""
import numpy as np
from PIL import Image
from scipy import ndimage

PACK = "Assets/TILESET VILLAGE TOP DOWN/"
HD = "Assets/HD/"
F = 3
N = 16 * F
HERBE_PACK = (169, 204, 82)
TERRE_PACK = (158, 99, 59)


def detail(nom, fond):
    """Image du pack (16x16) -> RGBA où le fond uni devient transparent, agrandie x3 sans lissage."""
    a = np.array(Image.open(PACK + nom + " - DAY.png").convert("RGBA")).astype(int)
    al = (a[..., 3] > 0) & ~((abs(a[..., :3] - np.array(fond)).sum(axis=2)) < 6)
    a[..., 3] = np.where(al, 255, 0)
    im = Image.fromarray(a.astype(np.uint8), "RGBA")
    return im.resize((N, N), Image.NEAREST)


def sur(base, *calques):
    out = base.convert("RGBA")
    for c in calques:
        out.alpha_composite(c)
    return out


# ---------------------------------------------------------------- HERBE
herbe = Image.open(HD + "v_herbe_sol.png").convert("RGBA")
d = {k: detail("GRASS DETAIL %d" % k, HERBE_PACK) for k in range(1, 7)}
flip = lambda im: im.transpose(Image.FLIP_LEFT_RIGHT)
variantes = [d[2], d[3], d[5], d[6], flip(d[2]), flip(d[3]), flip(d[5]), flip(d[6]), d[1], flip(d[4])]
variantes.append(sur(Image.new("RGBA", (N, N)), d[3], flip(d[5]).transform((N, N), Image.AFFINE, (1, 0, -14, 0, 1, 6))))
variantes.append(sur(Image.new("RGBA", (N, N)), d[6], flip(d[2]).transform((N, N), Image.AFFINE, (1, 0, 12, 0, 1, -8))))
for i, v in enumerate(variantes):
    sur(herbe, v).save(HD + "v_herbe_sol_%d.png" % (i + 1))

# ---------------------------------------------------------------- CHEMIN
terre_base = np.array(Image.new("RGB", (N, N), TERRE_PACK)).astype(float)
details_terre = []   # (les taches / trous du pack GROUND DETAIL ne plaisent pas : terre unie avec seulement de fines mouchetures)
rng = np.random.default_rng(5)
mouchetures = rng.random((N // 3, N // 3))
herbe_arr = np.array(herbe.convert("RGB")).astype(float)
yy, xx = np.mgrid[0:N, 0:N].astype(float)
M = 10.0


def onde(t):
    return M + 2.2 * np.sin(2 * np.pi * 2 * t / N) + 1.2 * np.sin(2 * np.pi * 3 * t / N + 1.3)


def masque(bits, coins=0):
    m = np.ones((N, N))
    if not bits & 1: m = np.minimum(m, np.clip((yy - onde(xx)) / 2.0 + 0.5, 0, 1))
    if not bits & 2: m = np.minimum(m, np.clip(((N - 1 - yy) - onde(xx)) / 2.0 + 0.5, 0, 1))
    if not bits & 4: m = np.minimum(m, np.clip((xx - onde(yy)) / 2.0 + 0.5, 0, 1))
    if not bits & 8: m = np.minimum(m, np.clip(((N - 1 - xx) - onde(yy)) / 2.0 + 0.5, 0, 1))
    for bit, (cx, cy) in ((1, (N, 0)), (2, (0, 0)), (4, (N, N)), (8, (0, N))):
        if coins & bit:
            m = np.minimum(m, np.clip((np.hypot(xx - cx, yy - cy) - M - 1) / 2.0 + 0.5, 0, 1))
    return m


def tuile(m, k):
    """Une tuile de chemin : terre du pack (+ détail k), liseré sombre au bord, herbe autour."""
    dedans = m > 0.5
    pixel = herbe_arr.copy()
    terre = terre_base.copy()
    mo = np.kron(np.roll(mouchetures, k * 5, axis=1), np.ones((3, 3)))      # fines mouchetures de 1 px jeu (plus claires / plus sombres)
    terre[mo > 0.965] = (176, 116, 70)
    terre[mo < 0.03] = (142, 88, 52)
    # bandes de 3 px HD (1 px jeu) : contour sombre côté herbe, ombre de terre côté chemin
    ext = ndimage.binary_dilation(dedans, iterations=3) & ~dedans
    int_ = dedans & ~ndimage.binary_erosion(dedans, iterations=3, border_value=1)
    pixel[dedans] = terre[dedans]
    pixel[int_] = np.array((126, 77, 46))
    pixel[ext] = np.array((74, 112, 44))
    return Image.fromarray(np.clip(pixel, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def ecrire(nom, m):
    tuile(m, 0).save(HD + nom + ".png")
    for k in range(1, 3):
        tuile(m, k).save(HD + nom + "_v%d.png" % k)


n_tuiles = 0
for bits in range(15):
    ecrire("v_chemin_%d" % bits, masque(bits))
    n_tuiles += 1
for coins in range(16):
    ecrire("v_chemin_f%d" % coins, masque(15, coins))
    n_tuiles += 1
print("sol pack : 12 variantes d'herbe +", n_tuiles, "tuiles de chemin (x5 variantes)")
