"""HABITANTS à partir de la planche de COIFFURES (Assets/PNG/fa6bbf0d25e90e568867fda010e402ad.jpg : 16 coiffures x 4 vues sur le même petit personnage chibi).
Chaque habitant = une coiffure (couleur / forme) + des vêtements repeints (rotation de teinte) + une taille.
Les 4 vues de la planche : dos, face, regard à GAUCHE, regard à DROITE. La planche ne contient pas de marche : le pas est SIMULÉ (rebond, balancement, un pied qui se lève).
Sortie (format de Scripts/pnj.gd, cases de 96 px) : Assets/HD/pnj_<Nom>.png (4 poses), _repos.png (4 images), _marche.png (6 images), 3 rangées bas / haut / côté droit.
À lancer APRÈS traiter_hd.py et preparer_pnj_rogue.py. Les GARDES (Villager3, KnightGold) restent faits sur le corps du héros (preparer_pnj_rogue.py) ; l'Ermite garde son dessin Gemini (traiter_hd.py).
Aperçu : python3 Outils/preparer_pnj_cheveux.py --apercu sortie.png"""
import colorsys, math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

RACINE = os.path.join(os.path.dirname(__file__), "..")
SOURCE = os.path.join(RACINE, "Assets", "PNG", "fa6bbf0d25e90e568867fda010e402ad.jpg")
SORTIE = os.path.join(RACINE, "Assets", "HD")
CASE = 96
PIEDS = 87                      # ligne des bottes dans la case (= bas de la collision de l'habitant)
BAS_LIGNES = [81, 161, 239, 319, 397, 475, 555, 633]    # bas (ombre comprise) de chaque rangée de la planche
GAUCHE_X = [10, 70, 135, 190]   # colonnes des 4 vues, groupe de gauche
DROITE_X = [311, 370, 437, 495]
LARGE, HAUT = 58, 80            # taille d'une case découpée (px source)
OMBRE = 4                       # hauteur de l'ombre sous les bottes (px source)

# nom -> (groupe 'G' ou 'D', rangée 0-7, décalage de teinte des vêtements en degrés, saturation des vêtements, échelle)
HABITANTS = {
    "OldMan":    ("G", 0, 20,  0.8, 0.97),   # vieil homme : cheveux blancs, vêtements sable
    "Woman":     ("G", 4, 300, 1.5, 1.0),    # femme : cheveux noirs en deux chignons, vêtements prune
    "Boy":       ("D", 1, 110, 1.5, 0.8),    # garçon : cheveux bruns, vert, plus petit
    "Villager":  ("D", 2, 340, 1.4, 1.02),   # villageois : cheveux auburn, vêtements brique
    "Villager2": ("D", 5, 40,  1.6, 1.03),   # paysan : cheveux blonds, vêtements paille
    "Villager4": ("D", 6, 150, 1.6, 1.0),    # pêcheur : blond clair, bleu canard
    "Villager5": ("G", 5, 330, 1.5, 0.98),   # fermière : couettes noires, vêtements rose
    "SoeurA":    ("G", 6, 300, 1.5, 1.0),    # base de Romane (longs cheveux rouges) : voir preparer_soeurs.py, pas utilisée seule
    "SoeurB":    ("G", 7, 330, 1.5, 0.98),   # base de Valentine (queue de cheval orange)
    "Vendeur":   ("D", 4, 355, 1.8, 0.92),   # marchand : cheveux dorés en pointes, vêtements rouges
    "Maman":     ("G", 3, 350, 1.3, 1.0),    # Maman : coupe courte brune-grise (rangée libre G3), robe rouge brique
}


def decouper(source, groupe, rangee):
    """Les 4 vues (dos, face, gauche, droite) d'une coiffure -> images RGBA (fond blanc retiré), bas de l'ombre sur la dernière ligne."""
    bas = BAS_LIGNES[rangee]
    xs = GAUCHE_X if groupe == "G" else DROITE_X
    vues = []
    for x0 in xs:
        box = (x0 - 6, bas - HAUT + 2, x0 - 6 + LARGE, bas + 2)
        c = np.array(source.crop(box)).astype(np.int32)
        pale = c.min(-1) > 228
        fond = ndi.binary_propagation(np.zeros_like(pale) | _bords(pale), mask=pale)    # le blanc relié aux bords (les cheveux blancs sont cernés de noir)
        alpha = np.where(fond, 0, 255).astype(np.uint8)
        alpha = ndi.binary_erosion(alpha > 0, iterations=0) if False else alpha
        rgba = np.dstack([c.astype(np.uint8), alpha])
        im = Image.fromarray(rgba, "RGBA")
        vues.append(im)
    return vues


def _bords(m):
    b = np.zeros_like(m)
    b[0, :], b[-1, :], b[:, 0], b[:, -1] = m[0, :], m[-1, :], m[:, 0], m[:, -1]
    return b


def vetements(im, decalage, saturation):
    """Repeint les vêtements (moitié basse, ni peau ni trait noir ni ombre) : rotation de teinte + saturation."""
    a = np.array(im).astype(np.float32)
    h_img = a.shape[0]
    rgb = a[..., :3] / 255.0
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = np.maximum(mx - mn, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    ys = np.arange(h_img)[:, None]
    basse = ys > h_img * 0.56
    peau = (h >= 5) & (h <= 40) & (s >= 0.12) & (s <= 0.65) & (mx >= 0.72)
    trait = mx < 0.22
    ombre = (s < 0.12) & (ys > h_img - OMBRE - 8) & (mx > 0.3)
    cible = basse & ~peau & ~trait & ~ombre & (a[..., 3] > 0)
    nh = (h + decalage) % 360
    ns = np.clip(np.maximum(s, 0.18) * saturation, 0, 0.95)
    # HSV -> RGB (vectorisé)
    hh = nh / 60.0
    i = np.floor(hh).astype(int) % 6
    f = hh - np.floor(hh)
    p, q, t = mx * (1 - ns), mx * (1 - ns * f), mx * (1 - ns * (1 - f))
    out = np.stack([np.choose(i, [mx, q, p, p, t, mx]), np.choose(i, [t, mx, mx, q, p, p]), np.choose(i, [p, p, t, mx, mx, q])], -1)
    rgb2 = np.where(cible[..., None], out, rgb)
    a[..., :3] = np.clip(rgb2, 0, 1) * 255
    # l'ombre sous les pieds devient translucide
    a[..., 3] = np.where(ombre, np.clip((0.95 - mx) * 3.4, 0, 1) * 150, a[..., 3])   # ombre douce : plus c'est sombre, plus c'est opaque (le liseré clair du JPEG disparaît)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def poser(im, echelle, dx=0.0, dy=0.0, angle=0.0, etire=1.0):
    """Place une image source dans une case de 96 px : bottes (4 px au-dessus du bas de l'ombre) sur la ligne PIEDS, centrée ; rebond / balancement autour des bottes."""
    k = 1.06 * echelle
    if etire != 1.0:
        im = im.resize((im.width, round(im.height * etire)), Image.NEAREST) if abs(etire - 1) > 0.05 else im
    pivot = (im.width / 2, im.height - OMBRE)
    if angle:
        im = im.rotate(angle, resample=Image.BICUBIC, center=pivot)
    p = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    c = Image.new("RGBA", (CASE, CASE))
    x = round(CASE / 2 - pivot[0] * k + dx)
    y = round(PIEDS - pivot[1] * k + dy)
    c.paste(p, (x, y), p)
    return c


def _deplacer(a, y0, y1, x0, x1, dy, dx):
    """Déplace le bloc a[y0:y1, x0:x1] de (dy, dx) pixels (le reste de l'image ne bouge pas, les pixels sortis sont perdus)."""
    bloc = a[y0:y1, x0:x1].copy()
    a[y0:y1, x0:x1] = 0
    h, w = bloc.shape[:2]
    for j in range(h):
        for i in range(w):
            if bloc[j, i, 3] == 0:
                continue
            y, x = y0 + j + dy, x0 + i + dx
            if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]:
                a[y, x] = bloc[j, i]


def pas(im, vue, phase):
    """Un pied qui se lève : (dos / face) la moitié gauche ou droite des bottes remonte de 2 px ; (profil) l'avant et l'arrière des bottes glissent en sens contraire."""
    a = np.array(im).copy()
    h, w = a.shape[:2]
    y0, y1 = h - OMBRE - 7, h - OMBRE            # les bottes
    v = round(2 * math.sin(phase))
    if vue == "cote":
        m = w // 2
        _deplacer(a, y0, y1, m, w, 0, v)         # l'avant glisse vers l'avant, l'arrière vers l'arrière
        _deplacer(a, y0, y1, 0, m, 0, -v)
    elif v > 0:
        _deplacer(a, y0, y1, 0, w // 2, -v, 0)
    elif v < 0:
        _deplacer(a, y0, y1, w // 2, w, v, 0)
    return Image.fromarray(a, "RGBA")


def fabriquer(nom, source):
    groupe, rangee, decalage, sat, echelle = HABITANTS[nom]
    dos, face, gauche, droite = [vetements(v, decalage, sat) for v in decouper(source, groupe, rangee)]
    vues = {"bas": face, "haut": dos, "cote": droite}      # la case « côté » regarde à DROITE (le code la retourne pour la gauche)
    base = Image.new("RGBA", (4 * CASE, CASE))
    for i, v in enumerate([face, dos, gauche, droite]):
        base.paste(poser(v, echelle), (i * CASE, 0))
    base.save(os.path.join(SORTIE, "pnj_%s.png" % nom))
    repos = Image.new("RGBA", (4 * CASE, 3 * CASE))
    marche = Image.new("RGBA", (6 * CASE, 3 * CASE))
    for r, v in enumerate(["bas", "haut", "cote"]):
        for n in range(4):   # il respire : le corps s'étire d'un demi-pixel
            repos.paste(poser(vues[v], echelle, etire=1.0 + 0.012 * [0, 1, 2, 1][n]), (n * CASE, r * CASE))
        for n in range(6):
            ph = n / 6.0 * 2 * math.pi
            im = pas(vues[v], v, ph)
            marche.paste(poser(im, echelle, dx=(1.2 * math.sin(ph) if v != "cote" else 0), dy=-2.4 * abs(math.sin(ph)), angle=(2.0 * math.sin(ph) if v != "cote" else 1.5)), (n * CASE, r * CASE))
    repos.save(os.path.join(SORTIE, "pnj_%s_repos.png" % nom))
    marche.save(os.path.join(SORTIE, "pnj_%s_marche.png" % nom))
    return repos, marche


if __name__ == "__main__":
    src0 = Image.open(SOURCE).convert("RGB")
    src = Image.new("RGB", (src0.width + 80, src0.height + 40), (255, 255, 255))   # marge blanche : les découpes qui dépassent du bord ne deviennent pas noires
    src.paste(src0, (0, 0))
    res = {}
    for nom in HABITANTS:
        res[nom] = fabriquer(nom, src)
        print("écrit : pnj_%s" % nom)
    if "--apercu" in sys.argv:
        out = sys.argv[sys.argv.index("--apercu") + 1]
        ap = Image.new("RGBA", (len(HABITANTS) * 110 + 10, 4 * 100 + 10), (96, 150, 80, 255))
        for i, (nom, (rep, mar)) in enumerate(res.items()):
            ap.alpha_composite(rep.crop((0, 0, CASE, CASE)), (i * 110 + 6, 4))
            ap.alpha_composite(rep.crop((0, 2 * CASE, CASE, 3 * CASE)), (i * 110 + 6, 104))
            ap.alpha_composite(mar.crop((CASE, 0, 2 * CASE, CASE)), (i * 110 + 6, 204))
            ap.alpha_composite(mar.crop((4 * CASE, 2 * CASE, 5 * CASE, 3 * CASE)), (i * 110 + 6, 304))
        ap.resize((ap.width * 2, ap.height * 2), Image.LANCZOS).save(out)
