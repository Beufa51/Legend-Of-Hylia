"""Outil de développement : fonds PEINTS des salles du donjon final (la Forteresse), d'après les images Gemini.
Usage : python3 Outils/traiter_forteresse.py [--apercu]
Entrées : Assets/Gemini/originaux/forteresse_*.jpg (choix, force, force_planche, sagesse_1..3, carrefour).
Sorties : Assets/HD/fond_<salle>.png (1200x672 = 3 fois l'écran, affichée lissée par le jeu),
          Assets/Gemini/tuiles/fond_<salle>.png (400x224, repli),
          Outils/forteresse_plans.json (plan de collisions 25x14 et feux peints de chaque salle, lu par generer_corps.py),
          Outils/apercus/forteresse_<salle>.png (avec --apercu : grille + cases bloquées en rouge).

Règles de raccord (les salles voisines glissent l'une vers l'autre, les ouvertures doivent tomber au même endroit) :
  - passage du haut / du bas : colonnes 11 à 13 ; passage de côté : rangées 6 et 7 (y 96 à 128, centre 112).
  Chaque image est donc légèrement décalée (dy) ou agrandie (zoom), les ouvertures en trop sont murées (pièce copiée
  ailleurs dans l'image), et un couloir sombre prolonge chaque ouverture jusqu'au bord de l'écran.
"""
import json
import os
import sys
from PIL import Image, ImageDraw, ImageFilter

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(R, "Assets", "Gemini", "originaux")
K = 3                      # 1 pixel du jeu = 3 pixels HD
W, H = 400 * K, 224 * K
COLS, ROWS = 25, 14
T = 16 * K                 # une case en pixels HD


def charger(nom, zoom=1.0, dy=0, fond=None):
    """Image source mise à l'échelle de l'écran (largeur = écran x zoom, centrée), décalée de dy pixels DU JEU vers le bas."""
    src = Image.open(os.path.join(SRC, nom)).convert("RGB")
    f = W / src.width * zoom
    im = src.resize((round(src.width * f), round(src.height * f)), Image.LANCZOS)
    x0 = (W - im.width) // 2
    y0 = (H - im.height) // 2 + dy * K
    toile = Image.new("RGB", (W, H), fond or im.getpixel((2, 2)))
    toile.paste(im, (x0, y0))
    if fond is None:   # bords découverts : miroir de l'image (briques qui continuent)
        if y0 > 0:
            bande = toile.crop((0, y0, W, y0 + y0)).transpose(Image.FLIP_TOP_BOTTOM)
            toile.paste(bande, (0, 0))
        bas = y0 + im.height
        if bas < H:
            n = H - bas
            bande = toile.crop((0, bas - n, W, bas)).transpose(Image.FLIP_TOP_BOTTOM)
            toile.paste(bande, (0, bas))
    return toile


def px(c):   # cases (fractions acceptées) -> pixels HD
    return round(c * T)


def copier(im, src_box, dst_xy, flip=None):
    """Copie une pièce de l'image (en cases) ailleurs : sert à murer une ouverture avec un morceau de mur voisin."""
    b = tuple(px(v) for v in src_box)
    p = im.crop(b)
    if flip == "h": p = p.transpose(Image.FLIP_LEFT_RIGHT)
    if flip == "v": p = p.transpose(Image.FLIP_TOP_BOTTOM)
    masque = Image.new("L", p.size, 0)
    ImageDraw.Draw(masque).rectangle((3, 3, p.width - 4, p.height - 4), fill=255)
    masque = masque.filter(ImageFilter.GaussianBlur(3))   # bords fondus : pas de couture visible
    im.paste(p, (px(dst_xy[0]), px(dst_xy[1])), masque)


TUNNELS = []   # passages de la salle en cours ("x0 y0 x1 y1 o|e|n", en cases) : le héros s y efface dans le jeu


def couloir(im, x0, y0, x1, y1, vertical):
    """Passage creusé dans le mur (de l'ouverture peinte jusqu'au bord de l'écran) : on voit le passage CONTINUER
    dans l'ombre (sol de dalles + paroi de briques), de plus en plus sombre vers le bord. Bords fondus dans l'image."""
    # Rien de peint (une bande sombre « flottait » sur le mur peint) : le jeu fait s'effacer le héros dans l'arche.
    TUNNELS.append("%g %g %g %g %s" % (x0, y0, x1, y1, "n" if vertical else ("o" if x0 <= 0 else "e")))
    return
    b = (px(x0), px(y0), px(x1), px(y1))
    w, h = b[2] - b[0], b[3] - b[1]
    t = Image.new("RGB", (w, h), (30, 31, 42))
    g = ImageDraw.Draw(t)
    if vertical:   # couloir vers le nord : l'ombre de l'arche qui s'enfonce, sans bords francs (le héros s'y efface dans le jeu)
        for y in range(h):
            k = y / max(1, h - 1)
            g.line((0, y, w, y), fill=(int(6 + 18 * k), int(6 + 18 * k), int(10 + 24 * k)))
    # ombre : le passage s'enfonce dans le noir vers le bord de l'écran
    noir = Image.new("RGB", (w, h), (6, 6, 10))
    f = Image.new("L", (w, h), 0)
    fd = ImageDraw.Draw(f)
    if vertical:
        for y in range(h):
            fd.line((0, y, w, y), fill=int(255 * (0.85 - 0.55 * y / max(1, h - 1))))
    else:
        vers_gauche = x0 <= 0
        for x in range(w):
            k = x / max(1, w - 1)
            if not vers_gauche: k = 1 - k
            fd.line((x, 0, x, h), fill=int(255 * (0.88 - 0.6 * k)))
    t = Image.composite(noir, t, f)
    masque = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(masque)
    if vertical:
        md.rectangle((10, 0, w - 11, h - 8), fill=255)
        masque = masque.filter(ImageFilter.GaussianBlur(6))
    else:
        md.rectangle((0, 3, w, h - 4), fill=255)
    im.paste(t, b[:2], masque.filter(ImageFilter.GaussianBlur(2)))


# ---------------------------------------------------------------------------------------------
# Les salles : (nom du fond, image source, zoom, dy, retouches, couleurs de sol, cases forcées)
#   retouches : fonction(im) qui mure / creuse ;
#   sol : cases (x, y) sûres où l'on prend les couleurs du sol (le plan = les cases qui leur ressemblent) ;
#   passages : cases toujours libres (ouvertures) ; murs : cases toujours bloquées (objets peints).

def retouche_choix(im):
    couloir(im, 0, 6, 3.6, 8, False)          # l'arche de la FORCE (à gauche) continue jusqu'au bord
    couloir(im, 21.4, 6, 25, 8, False)        # l'arche de la SAGESSE (à droite)


def retouche_force(sorties):
    def f(im):
        arche = im.crop((px(10.6), px(10.7), px(14.4), px(13.8))).transpose(Image.FLIP_TOP_BOTTOM)   # (prise avant de murer le bas)
        if "ouest" not in sorties:   # murer l'arche de gauche avec le mur du dessus (même colonne)
            copier(im, (0, 2.6, 3, 5.6), (0, 5.4))
            copier(im, (0, 2.6, 3, 5.2), (0, 7.2))
        if "est" not in sorties:
            copier(im, (22, 2.6, 25, 5.6), (22, 5.4))
            copier(im, (22, 2.6, 25, 5.2), (22, 7.2))
        else:
            couloir(im, 23.2, 6, 25, 8, False)
        if "ouest" in sorties:
            couloir(im, 0, 6, 1.8, 8, False)
        if "bas" not in sorties:     # murer l'entrée du bas avec le mur voisin (entre deux piliers)
            copier(im, (6.6, 10.6, 9.8, 14), (10.9, 10.6))
            copier(im, (15.4, 10.6, 17.6, 14), (13.3, 10.6), flip="h")
        if "trophees" in sorties:    # 3e salle, la plus menaçante : crânes et os en trophées au mur (planche Gemini, salle 3)
            coller_source(im, "forteresse_force_planche.jpg", (968, 60, 1292, 178), (9.3, 1.3), 6.4)
        if "haut" in sorties:        # creuser une arche dans le mur du fond : l'entrée du bas, retournée
            copier(im, (6.0, 0.4, 9.6, 3.9), (10.7, 0.4))   # d'abord effacer les bannières du centre (mur nu)
            m = Image.new("L", arche.size, 0)
            ImageDraw.Draw(m).rectangle((4, 0, arche.width - 5, arche.height - 4), fill=255)
            im.paste(arche, (px(10.6), px(1.0)), m.filter(ImageFilter.GaussianBlur(2)))
            couloir(im, 11.2, 0, 13.8, 1.6, True)
    return f


def retouche_carrefour(im):
    couloir(im, 11.25, 0, 13.75, 1.0, True)
    # l'arche du BAS ne mène nulle part (la salle du choix n'est pas juste en dessous) : murée avec le mur voisin
    for x in (10.9, 11.6, 12.3, 13.0):
        copier(im, (9.2, 11.9, 10.45, 14), (x, 11.9))


def coller_source(im, fichier, boite_src, dst, largeur):
    """Colle un morceau d'une AUTRE image Gemini (boîte en pixels source), à la largeur voulue (en cases), bords fondus."""
    src = Image.open(os.path.join(SRC, fichier)).convert("RGB").crop(boite_src)
    l = px(largeur)
    p = src.resize((l, round(src.height * l / src.width)), Image.LANCZOS)
    m = Image.new("L", p.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((6, 6, p.width - 7, p.height - 7), 10, fill=255)
    im.paste(p, (px(dst[0]), px(dst[1])), m.filter(ImageFilter.GaussianBlur(5)))


def retouche_sagesse(cote_ouest, haut, reparer=False):
    def f(im):
        if reparer:   # l'arche de gauche de cette image était mal dessinée : on reprend celle de la salle 3 (même mur)
            autre = charger("forteresse_sagesse_3.jpg", 1.0, -3)
            m = Image.new("L", (px(3.2), px(5.2)), 0)
            ImageDraw.Draw(m).rectangle((0, 6, px(3.2) - 8, px(5.2) - 7), fill=255)
            im.paste(autre.crop((0, px(4.3), px(3.2), px(9.5))), (0, px(4.3)), m.filter(ImageFilter.GaussianBlur(4)))
        if haut:
            couloir(im, 11.4, 0, 13.6, 1.9, True)
        if cote_ouest:
            couloir(im, 0, 6, 1.6, 8, False)
    return f


def grille(sol, murs=(), passages=()):
    """Plan 25x14 : `sol` = rectangles de cases libres (x0, y0, x1, y1 inclus) ; `murs` = cases bloquées (objets peints) ;
    `passages` = rectangles libres posés en dernier (ouvertures). Chaque mesure a été prise sur l'image, grille par-dessus."""
    g = [["#"] * COLS for _ in range(ROWS)]
    for (x0, y0, x1, y1) in sol:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                g[y][x] = "."
    for (x, y) in murs:
        g[y][x] = "#"
    for (x0, y0, x1, y1) in passages:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                g[y][x] = "."
    return ["".join(r) for r in g]


# --- Plans de collisions (mesurés sur les images, voir --apercu) ---
def plan_choix():
    return grille(sol=[(5, 5, 19, 11), (3, 6, 21, 10), (4, 11, 20, 11)],
                  murs=[(5, 5), (5, 6), (6, 5), (6, 6), (3, 8), (3, 9), (4, 9), (3, 10),        # chevaliers et brasero rouge
                        (18, 5), (18, 6), (19, 5), (19, 6), (21, 8), (21, 9), (20, 9), (21, 10)],  # coqs de pierre et brasero bleu
                  passages=[(0, 6, 4, 7), (20, 6, 24, 7), (11, 11, 13, 13)])


def plan_force(sorties):
    murs = [(3, 4), (4, 4), (5, 4), (3, 5), (4, 5), (21, 4), (20, 4), (19, 4), (21, 5), (20, 5),   # braseros, mannequins
            (7, 4), (8, 4), (9, 4), (15, 4), (16, 4), (17, 4),                                    # râteliers du fond
            (3, 9), (3, 10), (4, 10), (21, 9), (21, 10), (20, 10),
            (7, 10), (8, 10), (9, 10), (15, 10), (16, 10), (17, 10),                               # râteliers du bas
            (6, 4), (10, 4), (14, 4), (18, 4)]                                                     # pieds des piliers
    if "bas" not in sorties:
        murs += [(10, 10), (11, 10), (12, 10), (13, 10), (14, 10)]   # râtelier posé devant l'entrée murée
    passages = []
    if "est" in sorties: passages.append((21, 6, 24, 7))
    if "haut" in sorties: passages.append((11, 0, 13, 3))
    if "bas" in sorties: passages.append((11, 11, 13, 13))
    return grille(sol=[(3, 4, 21, 10)], murs=murs, passages=passages)


def plan_sagesse(ouest, haut, bas, steles, meubles_bas=False):
    murs = [(3, y) for y in range(4, 11)] + [(21, y) for y in range(4, 11)]   # pupitres de parchemins le long des murs
    murs += [(4, 4), (20, 4), (6, 4), (18, 4), (6, 11), (18, 11)]              # bibliothèques, piliers
    murs += [(8, 6), (9, 6), (15, 6), (16, 6), (8, 9), (9, 9), (15, 9), (16, 9)]   # braseros bleus
    if meubles_bas:
        murs += [(x, 10) for x in list(range(3, 10)) + list(range(15, 22))]
    sol = [(3, 5, 21, 10), (4, 11, 20, 11)]    # (rangée 4 = le pied des stèles-réponses : on les frappe depuis la rangée 5)
    if meubles_bas:
        sol = [(3, 5, 21, 10)]
    passages = []
    if ouest: passages.append((0, 6, 3, 7))
    if haut: passages.append((11, 0, 13, 4))
    if bas: passages.append((11, 11, 13, 13))
    return grille(sol=sol, murs=murs, passages=passages)


def plan_arene():
    """Cour du Gardien (image 16:9 sans retouche) : herbe octogonale ; la tour du fond (herse fermée) et les remparts bloquent ;
    6 braseros, 4 statues de chevaliers / coqs et 2 piliers = obstacles ; entrée voûtée du bas = colonnes 11-13."""
    murs = [(4, 5), (20, 5), (3, 7), (22, 7), (4, 11), (20, 11),          # braseros
            (7, 7), (7, 8), (17, 7), (17, 8),                              # chevaliers de pierre
            (9, 4), (9, 5), (15, 4), (15, 5),                              # coqs de pierre devant la tour
            (6, 4), (18, 4)]                                               # piliers du rempart
    return grille(sol=[(3, 5, 22, 10), (4, 11, 21, 11), (5, 4, 9, 4), (15, 4, 19, 4)],
                  murs=murs, passages=[(11, 5, 13, 5), (11, 11, 13, 13)])


def plan_carrefour():
    return grille(sol=[(0, 5, 24, 8), (7, 9, 17, 10), (9, 11, 15, 11), (10, 2, 15, 4)],
                  murs=[(1, 5), (2, 5), (1, 8), (2, 8), (22, 5), (23, 5), (22, 8), (23, 8), (0, 5), (0, 8), (24, 5), (24, 8),   # braseros des deux bras, bords des arches
                        (9, 2), (10, 2), (14, 2), (15, 2),                                    # braseros du haut
                        (7, 9), (7, 10), (17, 9), (17, 10), (8, 10), (9, 10), (15, 10), (16, 10)],   # gardes de pierre, braseros du bas
                  passages=[(11, 0, 13, 1), (0, 6, 1, 7), (23, 6, 24, 7)])


def retouche_vestibule(im):
    couloir(im, 11.2, 0, 13.8, 2.6, True)      # la grande arche du haut (vers la salle du Choix) : le héros s'y efface


def plan_vestibule():
    """Queue du coq : cinq allées séparées par des murs ; seule celle du milieu (tapis rouge) se marche, de l'arche du haut à la porte du bas.
    Les 4 allées extérieures sont fermées par des tours à flamme (décor). Statues de coq contre les murs intérieurs."""
    return grille(sol=[(11, 4, 13, 13), (10, 9, 14, 9), (10, 8, 14, 8)],
                  murs=[(10, 8), (14, 8)],                          # socles des coqs de pierre
                  passages=[(11, 0, 13, 4), (11, 11, 13, 13)])


# (fichier, zoom, dy [ou (dy, "noir")], retouches, plan)
SALLES = {
    "fond_choix": ("forteresse_choix.jpg", 1.0, (16, "noir"), retouche_choix, plan_choix()),
    "fond_force_1": ("forteresse_force.jpg", 1.0, 0, retouche_force({"est", "haut"}), plan_force({"est", "haut"})),
    "fond_force_2": ("forteresse_force.jpg", 1.0, 0, retouche_force({"bas", "haut"}), plan_force({"bas", "haut"})),
    "fond_force_3": ("forteresse_force.jpg", 1.0, 0, retouche_force({"bas", "est", "trophees"}), plan_force({"bas", "est"})),
    "fond_sagesse_1": ("forteresse_sagesse_1.jpg", 1.0, -4, retouche_sagesse(True, True, True), plan_sagesse(True, True, False, (8, 10, 14, 16), True)),
    "fond_sagesse_2": ("forteresse_sagesse_2.jpg", 1.0, 0, retouche_sagesse(False, True), plan_sagesse(False, True, True, (8, 10, 14, 16))),
    "fond_sagesse_3": ("forteresse_sagesse_3.jpg", 1.0, -3, retouche_sagesse(True, False), plan_sagesse(True, False, True, (9, 11, 13, 14))),
    "fond_vestibule": ("forteresse_vestibule.jpg", 1.0, 0, retouche_vestibule, plan_vestibule()),
    "fond_arene": ("forteresse_arene.jpg", 1.0, 0, lambda im: None, plan_arene()),
    "fond_carrefour": ("forteresse_carrefour.jpg", 1.23, -5, retouche_carrefour, plan_carrefour()),
}


def herses():
    """Herses de fer pour les arches PEINTES, dessinées en PIXEL ART (pixels du jeu agrandis x3 sans lissage, comme les images) :
    gros barreaux ombrés à contour sombre, traverses rivetées, pointes en bas, haut arrondi comme l'arche.
    La herse se relève (Scripts/porte.gd) ; 48x32 = arche du fond, 16x32 = arche de côté."""
    contour, fer, clair, ombre, rivet = (14, 14, 22, 255), (44, 46, 60, 255), (104, 110, 132, 255), (28, 29, 40, 255), (150, 156, 176, 255)
    for (w, h) in ((48, 32), (16, 32)):
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        if w == 48:
            x0, x1 = 9, 39                      # l'ouverture de l'arche peinte (~30 px)
            cx, r = 24, 16                      # haut arrondi
            def dedans(x, y):
                return x0 <= x <= x1 and (y >= r or (x - cx) ** 2 + (y - r) ** 2 <= r * r)
            barreaux = list(range(x0 + 2, x1 - 2, 6))
            for x in barreaux:
                for y in range(h - 2):
                    for dx, c in ((0, contour), (1, clair), (2, ombre), (3, contour)):
                        if dedans(x + dx, y):
                            im.putpixel((x + dx, y), c)
                for dx in (1, 2):   # pointe en bas
                    im.putpixel((x + dx, h - 2), contour)
            for y in (9, 21):                    # traverses rivetées
                for x in range(barreaux[0], barreaux[-1] + 4):
                    if dedans(x, y):
                        d.point((x, y - 1), fill=contour)
                        d.point((x, y), fill=clair)
                        d.point((x, y + 1), fill=fer)
                        d.point((x, y + 2), fill=contour)
                for x in barreaux:
                    if dedans(x + 1, y):
                        d.point((x + 1, y), fill=rivet)
        else:
            for y in range(1, h - 2, 5):         # barreaux horizontaux (arche de côté)
                for dy, c in ((0, contour), (1, clair), (2, fer), (3, ombre), (4, contour)):
                    d.line((2, y + dy, w - 3, y + dy), fill=c)
            for x in (4, 10):
                d.line((x, 0, x, h - 1), fill=contour)
                d.line((x + 1, 0, x + 1, h - 1), fill=fer)
                for y in range(3, h - 2, 5):
                    d.point((x + 1, y), fill=rivet)
        im.resize((w * K, h * K), Image.NEAREST).save(os.path.join(R, "Assets", "HD", "herse_peinte_%dx%d.png" % (w, h)))
        im.save(os.path.join(R, "Assets", "Gemini", "tuiles", "herse_peinte_%dx%d.png" % (w, h)))


def feux(im):
    """Flammes peintes (orange ou bleues) : centre de chaque tache très lumineuse -> lueur + braises dans le jeu."""
    petit = im.resize((400, 224), Image.BOX)
    vus = set()
    res = []
    for y in range(224):
        for x in range(400):
            r, g, b = petit.getpixel((x, y))
            orange = r > 235 and g > 150 and b < 120
            bleu = b > 235 and g > 200 and r < 170
            if not (orange or bleu) or (x, y) in vus:
                continue
            pile, tache = [(x, y)], []
            while pile:
                p = pile.pop()
                if p in vus or not (0 <= p[0] < 400 and 0 <= p[1] < 224):
                    continue
                r2, g2, b2 = petit.getpixel(p)
                if not ((r2 > 220 and g2 > 120 and b2 < 140) or (b2 > 220 and g2 > 180 and r2 < 190)):
                    continue
                vus.add(p)
                tache.append(p)
                pile += [(p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)]
            if len(tache) >= 4:
                cx = sum(p[0] for p in tache) / len(tache)
                cy = sum(p[1] for p in tache) / len(tache)
                genre = ("v" if cy < 70 else "b") if bleu else "o"   # v = vitrail (bleu, en haut du mur : lueur sans braises)
                if all((cx - a) ** 2 + (cy - b) ** 2 > 12 ** 2 for (a, b, _) in res):
                    res.append((cx, cy, genre))
    return ["%d %d %s" % (round(a), round(b), g) for (a, b, g) in res]


def main():
    apercu = "--apercu" in sys.argv
    sortie = {}
    os.makedirs(os.path.join(R, "Outils", "apercus"), exist_ok=True)
    herses()
    for nom, (fichier, zoom, dy, retouche, g) in SALLES.items():
        fond = None
        if isinstance(dy, tuple):
            dy, fond = dy[0], (22, 24, 36)
        im = charger(fichier, zoom, dy, fond)
        TUNNELS.clear()
        retouche(im)
        im.save(os.path.join(R, "Assets", "HD", nom + ".png"), optimize=True)
        im.resize((400, 224), Image.LANCZOS).save(os.path.join(R, "Assets", "Gemini", "tuiles", nom + ".png"))
        sortie[nom] = {"plan": g, "feux": feux(im), "tunnels": list(TUNNELS)}
        if apercu:
            a = im.copy().convert("RGBA")
            voile = Image.new("RGBA", a.size, (0, 0, 0, 0))
            d = ImageDraw.Draw(voile)
            for y, ligne in enumerate(g):
                for x, c in enumerate(ligne):
                    if c == "#":
                        d.rectangle((x * T, y * T, x * T + T - 1, y * T + T - 1), fill=(255, 0, 0, 70))
                    d.rectangle((x * T, y * T, x * T + T - 1, y * T + T - 1), outline=(255, 255, 0, 60))
            for f in sortie[nom]["feux"]:
                fx, fy, _ = f.split()
                d.ellipse((int(fx) * K - 6, int(fy) * K - 6, int(fx) * K + 6, int(fy) * K + 6), outline=(0, 255, 0, 255), width=2)
            Image.alpha_composite(a, voile).convert("RGB").save(os.path.join(R, "Outils", "apercus", "forteresse_%s.png" % nom[5:]))
        print(nom, ":", len(sortie[nom]["feux"]), "feux")
    json.dump(sortie, open(os.path.join(R, "Outils", "forteresse_plans.json"), "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
