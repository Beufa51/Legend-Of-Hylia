"""Images HD du village (« belle 2D », moins pixelisée) -> Assets/HD/<nom>.png, 3 fois plus grandes que leur version jeu.
Le jeu (Scripts/ecran.gd::charger_hd) les affiche à leur taille « jeu » mais la fenêtre (1200x672 = 3 x 400x224) en montre tous les détails, lissés.
Une image sans version HD garde sa version pixel (Assets/Gemini/tuiles/). Pour revenir en arrière : supprimer le fichier HD.

Sources (originaux Gemini, grands) :
- village_objets.jpg : tonneau, caisse, étal, panneau, clôture, poteau, banc, puits, bannière, tonneau2, caisse2, seau, foin, pot de fleurs
- facade_aile_ouverte.jpg / facade_queue.jpg : les 3 façades de la Forteresse (1200x576)
- pierres_steles.jpg : les 2 pierres-stèles du Parvis (via Outils/traiter_pierres.py)
- village_sol_hd.jpg : herbe unie / fleurie / à touffes, terre, terre tassée -> sol du village (herbe + 31 tuiles de chemin, fabriquées ici, raccords sans couture)
- village_nature_hd.jpg : arbres, buissons, fleurs, touffes d'herbe, rochers, souche
- village_riviere_hd.jpg / village_eau_hd.jpg : pont de bois ; eau scintillante -> 32 tuiles de rivière (2 images chacune) à rive de terre mouillée
- village_relief_hd.jpg : collines (falaise de terre et de roches) et escalier de pierre -> 12 morceaux de terrasse + escalier
- village_maisons_hd.jpg : maisons orange / bleue / verte / chaume, caserne, grange (porte recalée sur la case de porte du jeu)
À lancer APRÈS les autres outils du village (il lit les tailles des images jeu dans Assets/Gemini/tuiles/).
Usage : python3 Outils/traiter_hd.py
"""
import os
import shutil
import subprocess
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

F = 3
O = "Assets/Gemini/originaux/"
T = "Assets/Gemini/tuiles/"
HD = "Assets/HD/"
os.makedirs(HD, exist_ok=True)


def detourer(a, boite):
    """Découpe une pièce sur fond magenta : alpha DOUX (bords lissés, pas d'escalier)."""
    x0, y0, x1, y1 = boite
    c = a[y0:y1, x0:x1].astype(float)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    fond = (r > 150) & (b > 150) & (g < 120)
    lab, n = ndimage.label(~fond)
    tailles = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    m = np.isin(lab, [i + 1 for i, t in enumerate(tailles) if t > tailles.max() * 0.02])
    m &= ~ndimage.binary_dilation(fond, iterations=2) | ndimage.binary_erosion(m, iterations=3)
    al = ndimage.gaussian_filter(m.astype(float), 0.8)
    # le magenta qui bave sur les bords est remplacé par la couleur voisine de l'objet (pas de liseré rose)
    rose = (r > g + 40) & (b > g + 40)
    if rose.any():
        _, (iy, ix) = ndimage.distance_transform_edt(rose | ~m, return_indices=True)
        c[rose] = c[iy[rose], ix[rose]]
    # OMBRES PORTÉES : Gemini peint l'ombre sur le fond magenta -> une tache bordeaux opaque.
    # On la remplace par une vraie ombre : noir verdâtre TRANSLUCIDE (l'herbe du jeu se voit à travers).
    ombre = m & (r > g + 30) & (b > g + 8) & (b > r * 0.5) & (r < 150) & ~rose
    if ombre.any():
        c[ombre] = (18, 32, 22)
        al = np.where(ombre, al * 0.42, al)
    rgba = np.dstack([c, al * 255]).clip(0, 255).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA")
    return im.crop(im.getbbox())


def taille_jeu(nom):
    return Image.open(T + nom + ".png").size


def reduire_hd(im, w, h):
    rgb = Image.merge("RGB", im.split()[:3]).resize((w, h), Image.LANCZOS).filter(ImageFilter.UnsharpMask(radius=1.0, percent=60, threshold=2))
    al = im.split()[3].resize((w, h), Image.LANCZOS).point(lambda v: 0 if v < 24 else min(255, int(v * 1.15)))
    return Image.merge("RGBA", (*rgb.split(), al))


def objets_village():
    a = np.array(Image.open(O + "village_objets.jpg").convert("RGB")).astype(int)
    objets = {   # mêmes découpes que Outils/traiter_lot3.py
        "v_tonneau": (30, 28, 192, 258), "v_caisse": (228, 28, 395, 258), "v_etal": (428, 28, 758, 382),
        "v_panneau": (786, 28, 968, 252), "v_cloture": (1003, 50, 1292, 222), "v_poteau": (1333, 52, 1382, 222),
        "v_banc": (62, 342, 332, 532), "v_puits": (428, 412, 698, 742), "v_banniere": (715, 420, 893, 695),
        "v_tonneau2": (32, 560, 172, 742), "v_caisse2": (204, 562, 362, 738),
        "v_seau": (902, 572, 1022, 738), "v_foin": (1048, 558, 1222, 738), "v_pot_fleurs": (1252, 552, 1378, 738),
    }
    for nom, boite in objets.items():
        w, h = taille_jeu(nom)
        reduire_hd(detourer(a, boite), w * F, h * F).save(HD + nom + ".png")
        print(nom, (w * F, h * F))


def facades():
    """Les 3 façades à 1200x576 (même mise en page que Outils/traiter_facades.py, sans réduction de palette)."""
    sys.path.insert(0, "Outils")
    import traiter_facades as tf
    tf.HAUTEUR, tf.LARGEUR, tf.BANDE, tf.SORTIE = 192 * F, 400 * F, 26 * F, HD
    quantize = Image.Image.quantize
    Image.Image.quantize = lambda self, *a, **k: self.convert("RGB")   # pas de réduction de palette en HD
    try:
        mur = np.array(Image.open(O + "facade_aile_ouverte.jpg").convert("RGB"))[612:690, 175:290]
        tf.construire("facade_queue.jpg", "v_facade_queue.png", False, None, mur)
        tf.construire("facade_aile_ouverte.jpg", "v_facade_aile_g.png", False, None, mur)
        tf.construire("facade_aile_ouverte.jpg", "v_facade_aile_d.png", True, None, mur)
        tf.construire("facade_aile_ouverte.jpg", "v_facade_aile_d_fermee.png", True, tf.herse, mur)
    finally:
        Image.Image.quantize = quantize


def pierres():
    """Les pierres-stèles : traiter_pierres.py en grand, puis on remet la version jeu."""
    noms = ["v_pierre_g_vide", "v_pierre_g_pleine", "v_pierre_d_vide", "v_pierre_d_pleine"]
    largeur = taille_jeu(noms[0])[0]
    sauve = {n: Image.open(T + n + ".png").copy() for n in noms}
    subprocess.run([sys.executable, "Outils/traiter_pierres.py", str(largeur * F)], check=True, stdout=subprocess.DEVNULL)
    for n in noms:
        shutil.move(T + n + ".png", HD + n + ".png")
        sauve[n].save(T + n + ".png")
        print(n, Image.open(HD + n + ".png").size)


def composants(nom):
    """Les gros morceaux (hors magenta) d'une planche : liste de boîtes (x0, y0, x1, y1), dans l'ordre de lecture."""
    a = np.array(Image.open(O + nom).convert("RGB")).astype(int)
    fond = (a[..., 0] > 140) & (a[..., 2] > 140) & (a[..., 1] < 130)
    m = ndimage.binary_opening(~fond, iterations=3)   # (les traits fins de la grille disparaissent)
    lab, n = ndimage.label(m)
    return a, lab


def piece(a, boite, marge=14):
    x0, y0, x1, y1 = boite
    return detourer(a, (max(0, x0 - marge), max(0, y0 - marge), min(a.shape[1], x1 + marge), min(a.shape[0], y1 + marge)))


def ajuster(im, w=None, h=None):
    """Réduit en gardant les proportions : largeur w, ou hauteur h, ou tient dans w x h."""
    if w and h:
        e = min(w / im.width, h / im.height)
    elif w:
        e = w / im.width
    else:
        e = h / im.height
    return reduire_hd(im, max(1, round(im.width * e)), max(1, round(im.height * e)))


def multiple(im):
    """Agrandit le cadre (transparent) jusqu'à un multiple de F, image centrée en largeur et posée en bas : la taille jeu reste entière."""
    w = (im.width + F - 1) // F * F
    h = (im.height + F - 1) // F * F
    cadre = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cadre.paste(im, ((w - im.width) // 2, h - im.height))
    return cadre


def nature():
    a = np.array(Image.open(O + "village_nature_hd.jpg").convert("RGB")).astype(int)
    # nom -> (boîte dans la planche, largeur jeu, hauteur jeu) ; une seule dimension = proportions gardées
    table = {
        "v_arbre_a": ((35, 18, 480, 587), 50, None),            # feuillu vert
        "v_arbre_b": ((546, 13, 964, 587), 50, None),           # feuillu roux
        "v_sapin": ((1470, 14, 1874, 587), 50, None),           # cerisier en fleurs (lettre P : « l'arbre fleuri »)
        "v_buisson": ((98, 709, 399, 987), 22, None),
        "v_buisson_baies": ((600, 713, 906, 987), 22, None),
        "v_tournesol": ((1567, 659, 1756, 1025), None, 16),
        "v_fleur_rouge": ((2036, 749, 2185, 946), None, 12),
        "v_marguerite": ((2449, 668, 2627, 976), None, 15),
        "v_herbe_haute_1": ((108, 1192, 308, 1397), 16, 16),
        "v_herbe_haute_2": ((367, 1188, 644, 1402), 16, 16),
        "v_herbe_haute_3": ((691, 1236, 932, 1403), 16, 16),
        "v_herbe_1": ((108, 1192, 308, 1397), 11, 11),
        "v_herbe_2": ((367, 1188, 644, 1402), 13, 12),
        "v_roche": ((1500, 1158, 1806, 1441), 16, 14),
        "v_roche_fissuree": ((1953, 1175, 2258, 1413), 22, 20),
        "v_souche": ((2410, 1176, 2696, 1441), 15, 14),
    }
    for nom, (boite, w, h) in table.items():
        im = ajuster(piece(a, boite), w and w * F, h and h * F)
        im = multiple(im)
        im.save(HD + nom + ".png")
        print(nom, im.size)


# Maisons : (boîte, position de la PORTE dans la largeur du dessin (0..1), lettre -> emprise en cases, largeur jeu du dessin)
MAISONS = {
    "v_maison_orange": ((154, 79, 772, 657), 0.337, 8, 124),
    "v_maison_bleue": ((1090, 79, 1706, 657), 0.32, 5, 86),
    "v_maison_rouge": ((2033, 79, 2634, 657), 0.33, 5, 86),     # (lettre R : la maison au toit VERT)
    "v_maison_chaume": ((153, 876, 746, 1435), 0.33, 5, 86),
    # caserne : planche à part (village_caserne_hd.jpg), vue STRICTEMENT de face comme les autres maisons
    "v_maison_caserne": ((418, 72, 2404, 1458), 0.359, 8, 132, "village_caserne_hd.jpg"),
    "v_maison_pierre": ((418, 72, 2404, 1458), 0.359, 8, 132, "village_caserne_hd.jpg"),
    "v_maison_bois": ((1968, 732, 2696, 1437), 0.5, 8, 100),   # grange : vue de FACE (moitié gauche de l'image, symétrisée), voir grange_de_face()
}
COLONNE_PORTE = 2   # Scripts/exterieur.gd::PORTES_MAISONS


GRANGE_AXE = 262   # colonne (dans la boîte de la grange) du milieu de la façade : l'image est en 3/4, on ne garde que la moitié gauche


def grange_de_face(a, boite):
    """La grange de la planche est en 3/4 (mur de côté visible) et son bois brun ressemblait à une ombre : l'ancien détourage la
    rendait à moitié transparente. Ici : fond = magenta relié aux bords seulement (l'intérieur reste opaque), puis la moitié gauche
    de la façade est copiée en miroir -> grange symétrique, vue de face comme les autres maisons."""
    x0, y0, x1, y1 = boite
    c = a[y0:y1, x0:x1].astype(float)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    magenta = (r > 150) & (b > 150) & (g < 130)
    lab, n = ndimage.label(magenta)
    bord = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    fond = np.isin(lab, list(bord))
    m = ~ndimage.binary_dilation(fond, iterations=1)
    m = ndimage.binary_fill_holes(m)
    al = ndimage.gaussian_filter(m.astype(float), 0.8)
    rose = (r > g + 40) & (b > g + 40) & ndimage.binary_dilation(fond, iterations=4)   # liseré rose du bord seulement
    if rose.any():
        _, (iy, ix) = ndimage.distance_transform_edt(rose | ~m, return_indices=True)
        c[rose] = c[iy[rose], ix[rose]]
    rgba = np.dstack([c, al * 255]).clip(0, 255).astype(np.uint8)
    moitie = Image.fromarray(rgba, "RGBA").crop((0, 0, GRANGE_AXE, rgba.shape[0]))
    im = Image.new("RGBA", (GRANGE_AXE * 2, moitie.height), (0, 0, 0, 0))
    im.paste(moitie, (0, 0))
    im.paste(moitie.transpose(Image.FLIP_LEFT_RIGHT), (GRANGE_AXE, 0))
    return im.crop(im.getbbox())


def maisons():
    """Le dessin est centré sur l'emprise par le jeu : on ajoute une marge transparente d'un côté pour que la PORTE
    tombe pile sur la case de porte (colonne 2 de l'emprise)."""
    planches = {}
    for nom, def_maison in MAISONS.items():
        boite, rel, emprise, largeur = def_maison[:4]
        source = def_maison[4] if len(def_maison) > 4 else "village_maisons_hd.jpg"
        if source not in planches:
            planches[source] = np.array(Image.open(O + source).convert("RGB")).astype(int)
        if nom == "v_maison_bois":
            im = ajuster(grange_de_face(planches[source], boite), largeur * F)
        else:
            im = ajuster(piece(planches[source], boite, 6), largeur * F)
        porte_voulue = (COLONNE_PORTE + 0.5) * 16
        d = porte_voulue - ((emprise * 16 - largeur) / 2 + rel * largeur)   # décalage à rattraper (px jeu)
        p = round(abs(2 * d) * F)
        fond = Image.new("RGBA", (im.width + p, im.height), (0, 0, 0, 0))
        fond.paste(im, (p if d > 0 else 0, 0))
        # largeur finale multiple de F (la taille jeu reste entière)
        w = (fond.width + F - 1) // F * F
        h = (fond.height + F - 1) // F * F
        cadre = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        cadre.paste(fond, (0 if d > 0 else w - fond.width, h - fond.height))
        cadre.save(HD + nom + ".png")
        print(nom, cadre.size, "décalage porte %.1f px" % d)


# --- SOL : herbe et chemin de terre, en tuiles de 48 px HD (16 px jeu) qui se raccordent sans couture ---------------
T3 = 16 * F
CARRES = [(56, 44, 573, 561), (604, 44, 1120, 561), (1150, 44, 1667, 560), (1697, 44, 2213, 560), (2244, 44, 2728, 560)]


def sans_couture(t):
    """Rend une tuile raccordable avec elle-même : mélange avec sa copie décalée d'une demi-tuile, pondéré par la distance au bord."""
    t = t.astype(float)
    n = t.shape[0]
    r = np.roll(np.roll(t, n // 2, 0), n // 2, 1)
    c = np.abs(np.arange(n) - (n - 1) / 2) / ((n - 1) / 2)   # 0 au centre, 1 au bord
    w = np.clip(np.maximum.outer(c, c) * 1.6 - 0.6, 0, 1)[..., None]
    return (t * (1 - w) + r * w)


def texture(a, k, zoom=3):
    """Le carré k de la planche ramené à `zoom` tuiles de côté (le centre seulement, sans les bords du carré)."""
    x0, y0, x1, y1 = CARRES[k]
    c = Image.fromarray(a[y0 + 20:y1 - 20, x0 + 20:x1 - 20].astype(np.uint8))
    return np.array(c.resize((T3 * zoom, T3 * zoom), Image.LANCZOS)).astype(float)


def sol():
    a = np.array(Image.open(O + "village_sol_hd.jpg").convert("RGB")).astype(int)
    herbe = sans_couture(texture(a, 0)[T3:2 * T3, T3:2 * T3])
    terre_t = texture(a, 3)
    terre = sans_couture(terre_t[T3:2 * T3, T3:2 * T3])
    base = np.median(herbe.reshape(-1, 3), axis=0)
    def sauver(arr, nom, alpha=None):
        arr = np.clip(arr, 0, 255).astype(np.uint8)
        im = Image.fromarray(arr, "RGB").convert("RGBA")
        im.save(HD + nom + ".png")
    sauver(herbe, "v_herbe_sol")
    # 6 variantes : l'herbe unie + les DÉTAILS (fleurs, cailloux, touffes) pris sur les carrés 2 et 3
    k = 1
    for carre, cases in ((1, [(0, 0), (2, 1), (1, 2)]), (2, [(0, 0), (2, 0), (1, 2)])):
        t = texture(a, carre)
        for (cx, cy) in cases:
            morceau = t[cy * T3:(cy + 1) * T3, cx * T3:(cx + 1) * T3]
            ecart = np.abs(morceau - base).sum(axis=2)
            m = ndimage.gaussian_filter((ecart > 55).astype(float), 0.7)
            bord = np.ones((T3, T3)); bord[:3] = bord[-3:] = 0; bord[:, :3] = bord[:, -3:] = 0   # rien sur les bords (pas de coupure)
            m = (m * bord)[..., None]
            sauver(herbe * (1 - m) + morceau * m, "v_herbe_sol_%d" % k)
            k += 1
    # CHEMIN : masque doux, bord ondulé (même ondulation sur chaque bord : les tuiles voisines se raccordent)
    n = T3
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    M = 10.0                                         # largeur de la bande d'herbe (px HD) le long d'un bord sans chemin
    def onde(t):
        return M + 2.2 * np.sin(2 * np.pi * 2 * t / n) + 1.2 * np.sin(2 * np.pi * 3 * t / n + 1.3)
    def masque(bits, coins=0):
        m = np.ones((n, n))
        if not bits & 1: m = np.minimum(m, np.clip((yy - onde(xx)) / 2.0 + 0.5, 0, 1))
        if not bits & 2: m = np.minimum(m, np.clip(((n - 1 - yy) - onde(xx)) / 2.0 + 0.5, 0, 1))
        if not bits & 4: m = np.minimum(m, np.clip((xx - onde(yy)) / 2.0 + 0.5, 0, 1))
        if not bits & 8: m = np.minimum(m, np.clip(((n - 1 - xx) - onde(yy)) / 2.0 + 0.5, 0, 1))
        # coins d'herbe : là où les deux voisins sont des chemins mais pas la diagonale
        for bit, (cx, cy) in ((1, (n, 0)), (2, (0, 0)), (4, (n, n)), (8, (0, n))):
            if coins & bit:
                d = np.hypot(xx - cx, yy - cy)
                m = np.minimum(m, np.clip((d - M - 1) / 2.0 + 0.5, 0, 1))
        return m
    for bits in range(16):
        if bits == 15:
            continue
        m = masque(bits)[..., None]
        sauver(herbe * (1 - m) + terre * m * (0.86 + 0.14 * m), "v_chemin_%d" % bits)
    for coins in range(16):
        m = masque(15, coins)[..., None]
        sauver(herbe * (1 - m) + terre * m * (0.86 + 0.14 * m), "v_chemin_f%d" % coins)
    print("sol : herbe + 6 variantes + 31 tuiles de chemin")


# --- HABITANTS (pnj_hd.jpg) : 3 poses par personnage (face, dos, profil vers la droite) -> planches au format de Scripts/pnj.gd,
# en HD : cases de 96 px (32 px jeu), 3 rangées (bas, haut, côté) ; repos = 4 images (il respire), marche = 6 images (petits rebonds).
# Gemini ne sait pas dessiner de vrais pas : le mouvement est un rebond + un léger balancement, fait ici.
PNJ_LIGNES = [(17, 230), (257, 467), (491, 699), (729, 934), (968, 1172), (1200, 1410), (1430, 1650), (1662, 1888)]
PNJ = {   # nom du perso dans le jeu -> (rangée de la planche, [x face, x dos, x profil])
    "Woman": (0, [(22, 156), (406, 532), (593, 711)]),
    "OldMan": (1, [(15, 165), (393, 545), (584, 728)]),
    "Villager": (2, [(26, 165), (1158, 1299), (587, 712)]),
    "Villager5": (2, [(26, 165), (1158, 1299), (587, 712)]),
    "Villager4": (3, [(20, 166), (406, 534), (594, 724)]),
    "Boy": (4, [(26, 149), (407, 530), (600, 717)]),
    "Villager2": (5, [(26, 152), (407, 532), (600, 711)]),
}
# Soldat et capitaine : planche à part (gardes_hd.jpg), boîtes (x0, y0, x1, y1) face / dos / profil.
GARDES = {
    "Villager3": [(102, 38, 532, 908), (954, 31, 1372, 908), (1556, 82, 2244, 908)],
    "KnightGold": [(44, 981, 662, 1888), (831, 981, 1482, 1888), (1703, 981, 2192, 1888)],
}
# Petites figurines parasites que Gemini a glissées sur la planche : effacées (passées en magenta) avant la découpe.
PARASITES_GARDES = [(1541, 256, 1684, 465), (603, 969, 716, 1173), (602, 1202, 713, 1412), (1363, 1202, 1486, 1412)]
HAUTEUR_PNJ = 26     # px jeu (le héros en fait ~25)
CASE = 32 * F        # case de la planche (HD)
PIEDS = 28 * F       # ligne des pieds dans la case


def effacer(a, boites):
    a = a.copy()
    for (x0, y0, x1, y1) in boites:
        a[y0 - 4:y1 + 4, x0 - 4:x1 + 4] = (255, 0, 255)
    return a


def corpulent(im, facteur=1.45):
    """Élargit un garde (armure, épaules) : les gardes de la planche étaient bien plus fins que le héros. Jamais plus large que la case."""
    largeur = min(round(im.width * facteur), CASE - 12)
    return im.resize((largeur, im.height), Image.LANCZOS)


def harmoniser(im, nom):
    """Rapproche un habitant du héros (pixel art à contour sombre épais) : couleurs un peu plus riches et FIN CONTOUR sombre
    (3 px HD = 1 px jeu). Le vendeur, peint très pâle, est repris plus fort."""
    from PIL import ImageEnhance
    sat, con, lum = (1.5, 1.18, 0.9) if nom == "Vendeur" else (1.18, 1.1, 1.0)
    alpha = im.getchannel("A")
    rgb = im.convert("RGB")
    rgb = ImageEnhance.Color(rgb).enhance(sat)
    rgb = ImageEnhance.Contrast(rgb).enhance(con)
    rgb = ImageEnhance.Brightness(rgb).enhance(lum)
    corps = rgb.convert("RGBA")
    corps.putalpha(alpha)
    masque = np.array(alpha) > 40
    r = 3
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    ligne = np.zeros((im.height + 2 * r, im.width + 2 * r, 4), np.uint8)
    nette = np.zeros(ligne.shape[:2], bool)
    nette[r:-r, r:-r] = ndimage.binary_dilation(masque, structure=(xx * xx + yy * yy <= r * r + 1))
    ligne[nette] = (36, 24, 30, 255)
    sortie = Image.fromarray(ligne, "RGBA")
    sortie.alpha_composite(corps, (r, r))
    return sortie


def pnj():
    a = np.array(Image.open(O + "pnj_hd.jpg").convert("RGB")).astype(int)
    g = effacer(np.array(Image.open(O + "gardes_hd.jpg").convert("RGB")).astype(int), PARASITES_GARDES)
    persos = {nom: [ajuster(piece(a, (x0, PNJ_LIGNES[r][0], x1, PNJ_LIGNES[r][1]), 6), None, HAUTEUR_PNJ * F) for (x0, x1) in cols]
              for nom, (r, cols) in PNJ.items()}
    for nom, boites in GARDES.items():   # les gardes : un peu plus grands (casque, lance), jamais plus larges que la case
        persos[nom] = [corpulent(ajuster(piece(g, b, 4), CASE - 6, (HAUTEUR_PNJ + 1) * F)) for b in boites]
    # Le vendeur de la propriété (vendeur_hd.jpg : petit marchand jovial, 3 poses) : un peu plus haut que les autres (chapeau)
    v = np.array(Image.open(O + "vendeur_hd.jpg").convert("RGB")).astype(int)
    persos["Vendeur"] = [ajuster(piece(v, b, 6), None, (HAUTEUR_PNJ + 1) * F) for b in ((212, 306, 892, 1230), (1080, 306, 1760, 1230), (1959, 317, 2581, 1230))]
    # L'ermite (ermite_hd.jpg : 3 poses) : on efface d'abord les 2 petites plantes parasites posées entre les poses
    er = np.array(Image.open(O + "ermite_hd.jpg").convert("RGB")).astype(int)
    for (x0, y0, x1, y1) in ((850, 540, 1085, 740), (1690, 1010, 1975, 1225)):
        er[y0:y1, x0:x1] = (255, 0, 255)
    fond = (er[..., 0] > 190) & (er[..., 2] > 190) & (er[..., 1] < 90)
    lab, n = ndimage.label(ndimage.binary_dilation(~fond, iterations=3))
    boites = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        if (lab[sl] == i + 1).sum() > 20000:
            boites.append((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop))
    boites.sort()
    persos["Ermite"] = [ajuster(piece(er, b, 6), None, (HAUTEUR_PNJ + 1) * F) for b in boites[:3]]
    for nom, poses in persos.items():
        poses = [harmoniser(p, nom) for p in poses]   # même esprit que le héros : couleurs riches + fin contour sombre
        def case(im, dy=0, angle=0.0, ecrase=1.0):
            if ecrase != 1.0:
                im = im.resize((im.width, max(1, round(im.height * ecrase))), Image.LANCZOS)
            if angle:
                im = im.rotate(angle, resample=Image.BICUBIC, expand=True, center=(im.width / 2, im.height))
            c = Image.new("RGBA", (CASE, CASE), (0, 0, 0, 0))
            c.alpha_composite(im, ((CASE - im.width) // 2, PIEDS - im.height + dy))
            return c
        def planche(images):   # images : liste (par rangée) de listes d'images
            out = Image.new("RGBA", (CASE * len(images[0]), CASE * len(images)), (0, 0, 0, 0))
            for r, ligne in enumerate(images):
                for c, im in enumerate(ligne):
                    out.alpha_composite(im, (c * CASE, r * CASE))
            return out
        repos = [[case(p, 0, 0, e) for e in (1.0, 0.99, 0.98, 0.99)] for p in poses]   # il respire
        marche = [[case(p, dy, ang) for (dy, ang) in ((0, 0), (-2, 2.5), (-4, 0), (0, 0), (-2, -2.5), (-4, 0))] for p in poses]
        planche([[case(poses[0]), case(poses[1]), case(poses[2]).transpose(Image.FLIP_LEFT_RIGHT), case(poses[2])]]).save(HD + "pnj_%s.png" % nom)
        planche(repos).save(HD + "pnj_%s_repos.png" % nom)
        planche(marche).save(HD + "pnj_%s_marche.png" % nom)
        print("pnj", nom)


# --- BORDS DOUX (chemin, rivière) : masque 0..1 d'une tuile selon ses voisins (bits 1 N, 2 S, 4 O, 8 E ; coins 1 NE, 2 NO, 4 SE, 8 SO).
# Le bord ondule avec une fonction périodique de la position dans la tuile : deux tuiles voisines se raccordent toujours.
def masque_bord(bits, coins=0, M=10.0):
    n = T3
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    def onde(t):
        return M + 2.2 * np.sin(2 * np.pi * 2 * t / n) + 1.2 * np.sin(2 * np.pi * 3 * t / n + 1.3)
    m = np.ones((n, n))
    if not bits & 1: m = np.minimum(m, np.clip((yy - onde(xx)) / 2.0 + 0.5, 0, 1))
    if not bits & 2: m = np.minimum(m, np.clip(((n - 1 - yy) - onde(xx)) / 2.0 + 0.5, 0, 1))
    if not bits & 4: m = np.minimum(m, np.clip((xx - onde(yy)) / 2.0 + 0.5, 0, 1))
    if not bits & 8: m = np.minimum(m, np.clip(((n - 1 - xx) - onde(yy)) / 2.0 + 0.5, 0, 1))
    for bit, (cx, cy) in ((1, (n, 0)), (2, (0, 0)), (4, (n, n)), (8, (0, n))):
        if coins & bit:
            d = np.hypot(xx - cx, yy - cy)
            m = np.minimum(m, np.clip((d - M - 1) / 2.0 + 0.5, 0, 1))
    return m


def herbe_hd():
    return np.array(Image.open(HD + "v_herbe_sol.png").convert("RGB")).astype(float)


def sauver_rgb(arr, nom):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA").save(HD + nom + ".png")


def riviere():
    """Eau de la planche village_eau_hd (2 morceaux différents = 2 images qui alternent : l'eau scintille), rive de terre mouillée,
    herbe du village autour. Noms attendus par Scripts/exterieur.gd::_nom_eau : v_eau_<bits>_<1|2>, v_eau_f<coins>_<1|2>."""
    herbe = herbe_hd()
    e = np.array(Image.open(O + "village_eau_hd.jpg").convert("RGB"))
    eaux = []
    for (x, y) in ((700, 700), (1060, 820)):
        c = Image.fromarray(e[y:y + 300, x:x + 300]).resize((T3, T3), Image.LANCZOS)
        eaux.append(sans_couture(np.array(c).astype(float)))
    terre = np.array([92, 64, 44], float)
    trait = np.array([42, 32, 40], float)
    clair = np.array([120, 205, 215], float)
    def tuile(m_rive, m_eau, m_clair, eau):
        out = herbe.copy()
        r = m_rive[..., None]
        out = out * (1 - r) + terre * r
        w = m_eau[..., None]
        out = out * (1 - w) + trait * w                            # liseré sombre au bord de l'eau
        w2 = m_clair[..., None]
        eau_bord = eau * 0.65 + clair * 0.35                       # eau plus claire près de la rive
        out = out * (1 - w2) + eau_bord * w2
        w3 = masque_coeur[..., None]
        return out * (1 - w3) + eau * w3
    global masque_coeur
    for bits in list(range(15)) + [("f", c) for c in range(16)]:
        if isinstance(bits, tuple):
            b, coins, nom = 15, bits[1], "v_eau_f%d" % bits[1]
        else:
            b, coins, nom = bits, 0, "v_eau_%d" % bits
        m_rive = masque_bord(b, coins, 7.0)
        m_eau = masque_bord(b, coins, 10.0)
        m_clair = masque_bord(b, coins, 11.5)
        masque_coeur = masque_bord(b, coins, 15.0)
        for k, eau in enumerate(eaux):
            sauver_rgb(tuile(m_rive, m_eau, m_clair, eau), "%s_%d" % (nom, k + 1))
    # PONT : les 3 colonnes (gauche, milieu, droite) d'une tranche du pont de bois, raccordable de haut en bas
    a = np.array(Image.open(O + "village_riviere_hd.jpg").convert("RGB")).astype(int)
    pont = piece(a, (1229, 1088, 1612, 1489), 2)
    pont = reduire_hd(pont, 3 * T3, max(1, round(pont.height * 3 * T3 / pont.width)))
    y0 = pont.height // 2 - T3 // 2
    tranche = np.array(pont.crop((0, y0, 3 * T3, y0 + T3))).astype(float)
    # raccord vertical : mélange avec la tranche voisine décalée d'une demi-tuile
    r = np.roll(tranche, T3 // 2, 0)
    c = np.abs(np.arange(T3) - (T3 - 1) / 2) / ((T3 - 1) / 2)
    w = np.clip(c * 1.6 - 0.6, 0, 1)[:, None, None]
    tranche = tranche * (1 - w) + r * w
    for k, cote in enumerate("gmd"):
        Image.fromarray(np.clip(tranche[:, k * T3:(k + 1) * T3], 0, 255).astype(np.uint8), "RGBA").save(HD + "v_pont_%s.png" % cote)
    print("rivière : 62 tuiles d'eau + pont")


def relief():
    """Terrasses : 12 morceaux v_ter_<rangée><colonne> (rangées : 0 bord du haut, 1 milieu, 2-3 la falaise ; colonnes : 0 gauche, 1 milieu, 2 droite),
    tirés des collines de village_relief_hd ; l'herbe (vert foncé de la planche) est remplacée par l'herbe HD du village."""
    a = np.array(Image.open(O + "village_relief_hd.jpg").convert("RGB")).astype(int)
    herbe = herbe_hd()
    falaise = 198                      # px de planche : du haut de la falaise (frange d'herbe comprise) au bas
    e = 2 * T3 / falaise               # la falaise fait 2 cases
    def colline(boite):
        im = piece(a, boite, 0)
        return reduire_hd(im, max(1, round(im.width * e)), max(1, round(im.height * e)))
    c1 = colline((40, 28, 2760, 498))       # colline sans escalier (bout gauche + milieu)
    c2 = colline((40, 562, 2741, 1018))     # colline avec escalier (bout droit complet)
    def morceau(img, x0, y0):
        m = np.array(img.crop((x0, y0, x0 + T3, y0 + T3))).astype(float)
        rgb, al = m[..., :3], m[..., 3:4]
        vert = (rgb[..., 1] > rgb[..., 0] + 28) & (rgb[..., 1] > rgb[..., 2] + 28)   # l'herbe de la planche
        vert = ndimage.gaussian_filter(vert.astype(float), 0.6)[..., None]
        rgb = rgb * (1 - vert) + herbe * vert
        # hors de la colline : transparent (l'herbe du village est déjà posée dessous)
        return np.concatenate([rgb, al], axis=2)
    def sauver(arr, nom):
        Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(HD + nom + ".png")
    def rangees(img):   # y de chaque rangée de morceaux
        bas = img.height
        return {0: 0, 1: T3, 2: bas - 2 * T3, 3: bas - T3}
    ra, rb = rangees(c1), rangees(c2)
    milieu = c1.width // 2
    for r in range(4):
        sauver(morceau(c1, 0, ra[r]), "v_ter_%d0" % r)
        m = morceau(c1, milieu, ra[r])
        c = np.abs(np.arange(T3) - (T3 - 1) / 2) / ((T3 - 1) / 2)   # raccord horizontal du morceau du milieu (répété)
        w = np.clip(c * 1.6 - 0.6, 0, 1)[None, :, None]
        sauver(m * (1 - w) + np.roll(m, T3 // 2, 1) * w, "v_ter_%d1" % r)
        for k, dx in ((2, -5 * T3), (3, 7 * T3)):   # 2 VARIANTES du milieu (prises ailleurs sur la falaise) : le motif ne se répète pas
            mv = morceau(c1, milieu + dx, ra[r])
            sauver(mv * (1 - w) + np.roll(mv, T3 // 2, 1) * w, "v_ter_%d1_%d" % (r, k))
        sauver(morceau(c2, c2.width - T3, rb[r]), "v_ter_%d2" % r)
    # ESCALIER : 2 cases de large, 4 de haut ; les marches du milieu sont répétées
    esc = piece(a, (1218, 1171, 1595, 1467), 2)
    esc = reduire_hd(esc, 2 * T3, max(1, round(esc.height * 2 * T3 / esc.width)))
    haut_, bas_ = round(esc.height * 0.22), round(esc.height * 0.25)
    milieu_ = esc.crop((0, haut_, esc.width, esc.height - bas_))
    out = Image.new("RGBA", (2 * T3, 4 * T3), (0, 0, 0, 0))
    out.alpha_composite(esc.crop((0, 0, esc.width, haut_)), (0, 0))
    y = haut_
    while y < 4 * T3 - bas_:
        out.alpha_composite(milieu_, (0, y))
        y += milieu_.height
    out.alpha_composite(esc.crop((0, esc.height - bas_, esc.width, esc.height)), (0, 4 * T3 - bas_))
    out.save(HD + "v_escalier.png")
    print("relief : 12 morceaux de terrasse + escalier")


# --- HÉROS (heros_hd.jpg) -> Assets/HD/heros_hd.png : cases de 144 px HD (48 px jeu), pieds à la ligne 120 (40 jeu).
# Rangées : 0 bas (face), 1 haut (dos), 2 droite (profil), 3 gauche (miroir). Colonnes : 0 repos, 1-4 marche, 5-7 coup de lance, 8 touché.
# Les poses de profil de la planche avaient parfois DEUX lances : on ne garde que les poses à une seule lance.
HEROS_POSES = {
    "face": [(22, 111, 200, 577), (272, 113, 446, 577), (511, 115, 685, 577)],
    "dos": [(274, 1093, 451, 1563), (521, 1094, 699, 1564)],
    "profil": [(259, 2154, 415, 2618), (295, 3492, 434, 3955)],
    "coup": (492, 3604, 944, 3922),
}
CASE_H = 48 * F
PIEDS_H = 40 * F
ECHELLE_HEROS = 25 / 332 * F      # le corps (casque -> pieds) mesure 332 px sur la planche : 25 px dans le jeu


def heros():
    a = np.array(Image.open(O + "heros_hd.jpg").convert("RGB")).astype(int)
    def pose(boite):
        im = piece(a, boite, 4)
        return reduire_hd(im, max(1, round(im.width * ECHELLE_HEROS)), max(1, round(im.height * ECHELLE_HEROS)))
    def centre_corps(im):
        """Centre horizontal du CORPS (bas de l'image : jambes et tunique, la lance fine compte peu)."""
        al = np.array(im.split()[3]).astype(float)
        bas = al[int(al.shape[0] * 0.55):]
        x = np.arange(al.shape[1])
        return float((bas.sum(0) * x).sum() / max(bas.sum(), 1))
    def case(im, dx=0, dy=0):
        c = Image.new("RGBA", (CASE_H, CASE_H), (0, 0, 0, 0))
        c.alpha_composite(im, (round(CASE_H / 2 - centre_corps(im)) + dx, PIEDS_H - im.height + dy))
        return c
    face = [pose(b) for b in HEROS_POSES["face"]]
    dos = [pose(b) for b in HEROS_POSES["dos"]]
    profil = [pose(b) for b in HEROS_POSES["profil"]]
    coup = pose(HEROS_POSES["coup"])
    B = F   # 1 px jeu
    rangees = [
        [case(face[0])] + [case(face[1], 0, -B), case(face[0]), case(face[2], 0, -B), case(face[0])]
        + [case(face[0], 0, 2 * B), case(face[0], 0, 4 * B), case(face[0], 0, 2 * B)] + [case(face[0])],
        [case(dos[0])] + [case(dos[0], 0, -B), case(dos[1]), case(dos[0], 0, -B), case(dos[1])]
        + [case(dos[0], 0, -2 * B), case(dos[0], 0, -4 * B), case(dos[0], 0, -2 * B)] + [case(dos[0])],
        [case(profil[0])] + [case(profil[0], 0, -B), case(profil[1]), case(profil[0], 0, -B), case(profil[1])]
        + [case(profil[1], -2 * B), case(coup, 2 * B), case(coup, 4 * B)] + [case(profil[0])],
    ]
    rangees.append([c.transpose(Image.FLIP_LEFT_RIGHT) for c in rangees[2]])
    out = Image.new("RGBA", (CASE_H * 9, CASE_H * 4), (0, 0, 0, 0))
    for r, ligne in enumerate(rangees):
        for c, im in enumerate(ligne):
            out.alpha_composite(im, (c * CASE_H, r * CASE_H))
    out.save(HD + "heros_hd.png")
    print("heros_hd", out.size)


# --- ANIMAUX (animaux_hd.jpg) : la pose de PROFIL (tournée vers la droite, comme les planches Ninja Adventure)
# -> Assets/HD/animal_<nom>.png : 2 images côte à côte (Scripts/animal.gd : hframes = 2) ; image 2 = il picore / respire.
ANIMAUX = {   # nom -> (boîte du profil, hauteur jeu, image 2 : "picore" ou "respire")
    "poule_blanche": ((1530, 30, 1877, 446), 13, "picore"),
    "poule_rousse": ((1726, 510, 2078, 934), 13, "picore"),
    "chat": ((1727, 1034, 2149, 1350), 10, "respire"),
    "chien": ((1678, 1437, 2092, 1879), 17, "respire"),
}


def animaux():
    a = np.array(Image.open(O + "animaux_hd.jpg").convert("RGB")).astype(int)
    for nom, (boite, h, geste) in ANIMAUX.items():
        im = ajuster(piece(a, boite, 4), None, h * F)
        W = (im.width + 6 + F - 1) // F * F
        H = (im.height + 6 + F - 1) // F * F
        def cadre(x):
            c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            c.alpha_composite(x, ((W - x.width) // 2, H - x.height))
            return c
        if geste == "picore":   # penchée en avant (pivot aux pattes)
            im2 = im.rotate(-18, resample=Image.BICUBIC, expand=True, center=(im.width * 0.4, im.height))
        else:                   # respire : un peu écrasé
            im2 = im.resize((im.width, max(1, round(im.height * 0.96))), Image.LANCZOS)
        out = Image.new("RGBA", (2 * W, H), (0, 0, 0, 0))
        out.alpha_composite(cadre(im), (0, 0))
        out.alpha_composite(cadre(im2), (W, 0))
        out.save(HD + "animal_%s.png" % nom)
        print("animal", nom, out.size)


# --- OBJETS DU VILLAGE (objets_hd.jpg) : coffre (5 images d'ouverture), 2 pots, girouette (mât + coq séparés : le coq tourne).
def objets_hd():
    a = np.array(Image.open(O + "objets_hd.jpg").convert("RGB")).astype(int)
    # COFFRE : même cadre que coffre_1..5 (20x22 jeu), posé en bas ; ferme, ferme, entrouvert (ouvert écrasé), ouvert, ouvert
    ferme = piece(a, (68, 133, 465, 489), 4)
    ouvert = piece(a, (741, 59, 1188, 512), 4)
    e = 16 * F / ferme.width
    ferme = reduire_hd(ferme, round(ferme.width * e), round(ferme.height * e))
    ouvert = reduire_hd(ouvert, round(ouvert.width * e), round(ouvert.height * e))
    mi = ouvert.resize((ouvert.width, round(ouvert.height * 0.85)), Image.LANCZOS)
    for k, im in enumerate([ferme, ferme, mi, ouvert, ouvert]):
        c = Image.new("RGBA", (20 * F, 22 * F), (0, 0, 0, 0))
        c.alpha_composite(im, ((c.width - im.width) // 2, c.height - im.height))
        c.save(HD + "v_coffre_%d.png" % (k + 1))
    # POTS : 14 px jeu, dans une case de 16x16 (posés au fond)
    for nom, boite in (("v_pot_bleu", (1552, 133, 1851, 481)), ("v_pot_ocre", (120, 689, 399, 1013))):
        im = ajuster(piece(a, boite, 4), 14 * F, 14 * F)
        c = Image.new("RGBA", (16 * F, 16 * F), (0, 0, 0, 0))
        c.alpha_composite(im, ((c.width - im.width) // 2, c.height - im.height))
        c.save(HD + nom + ".png")
    # GIROUETTE : on coupe aux pattes du coq = la ligne la plus étroite entre le coq et les flèches (vers 28-37 % de la hauteur)
    g = piece(a, (2356, 75, 2704, 969), 2)
    larg = (np.array(g)[..., 3] > 128).sum(1)
    y0, y1 = int(g.height * 0.28), int(g.height * 0.37)
    coupe = y0 + int(np.argmin(larg[y0:y1]))
    e = (48 - 13) * F / (g.height - coupe)        # le mât (perchoir -> socle) remplit le bas du cadre 48x48 sous les pattes du coq (y = 13)
    mat = g.crop((0, coupe, g.width, g.height))
    coq = g.crop((0, 0, g.width, coupe))
    mat = reduire_hd(mat, round(mat.width * e), round(mat.height * e))
    coq = reduire_hd(coq.crop(coq.getbbox()), max(1, round(coq.crop(coq.getbbox()).width * e)), max(1, round(coq.crop(coq.getbbox()).height * e)))
    c = Image.new("RGBA", (48 * F, 48 * F), (0, 0, 0, 0))
    c.alpha_composite(mat, ((c.width - mat.width) // 2, c.height - mat.height))
    c.save(HD + "girouette_mat.png")
    multiple(coq).save(HD + "girouette_coq.png")
    print("objets : coffre, pots, girouette", mat.size, coq.size)


# --- RUBIS (dessinés ici, pas de planche) : gemme taillée vue de face, 8x12 px jeu -> Assets/HD/rubis_<couleur>.png.
# Dessin à 8x la taille HD puis réduit (bords lisses) : facettes claires à gauche, sombres à droite, éclat blanc.
RUBIS = {"vert": (60, 200, 90), "jaune": (240, 200, 50), "rouge": (220, 50, 60), "violet": (160, 80, 220)}


def rubis():
    from PIL import ImageDraw
    W, H, S = 8 * F, 12 * F, 8
    w, h = W * S, H * S
    cx = w / 2
    # contour : hexagone allongé (pointe en haut et en bas)
    m = 0.06 * w
    ext = [(cx, m), (w - m, h * 0.24), (w - m, h * 0.76), (cx, h - m), (m, h * 0.76), (m, h * 0.24)]
    tab = [(cx, h * 0.2), (w * 0.72, h * 0.33), (w * 0.72, h * 0.67), (cx, h * 0.8), (w * 0.28, h * 0.67), (w * 0.28, h * 0.33)]   # table centrale
    for nom, (r, g, b) in RUBIS.items():
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        def teinte(k):
            return (int(min(255, r * k)), int(min(255, g * k)), int(min(255, b * k)), 255)
        d.polygon(ext, fill=teinte(0.35))            # contour sombre
        ins = [(x + (cx - x) * 0.12, y + (h / 2 - y) * 0.08) for (x, y) in ext]
        # facettes (entre le bord intérieur et la table) : lumière en haut à gauche
        for i, k in enumerate([1.25, 0.8, 0.6, 0.75, 1.05, 1.4]):
            a, b2 = ins[i], ins[(i + 1) % 6]
            d.polygon([a, b2, tab[(i + 1) % 6], tab[i]], fill=teinte(k))
        d.polygon(tab, fill=teinte(1.0))
        d.polygon([tab[5], tab[0], (cx, h * 0.45), (w * 0.28, h * 0.5)], fill=teinte(1.25))   # reflet sur la table
        d.ellipse((w * 0.32, h * 0.26, w * 0.44, h * 0.36), fill=(255, 255, 255, 230))     # éclat
        im = im.resize((W, H), Image.LANCZOS)
        im.save(HD + "rubis_%s.png" % nom)
    print("rubis", list(RUBIS))


if __name__ == "__main__":
    sol()   # (d'abord : la rivière et les collines reprennent l'herbe HD)
    riviere()
    relief()
    heros()
    pnj()
    animaux()
    objets_hd()
    rubis()
    nature()
    maisons()
    objets_village()
    facades()
    pierres()
