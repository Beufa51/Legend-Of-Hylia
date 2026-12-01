"""HABITANTS « RACCORD AVEC LE HÉROS » : tous les villageois sont faits du MÊME corps que le héros (Tiny Questers « Rogue », Bobddadoo : usage commercial autorisé, crédit apprécié),
mêmes animations (repos 8 images, marche 8), repeints dans d'autres couleurs (manteau, armure, liserés) et à d'autres tailles.
Source : Assets/Heros/animations/<idle|walk>/<south|north|east>/frame_NNN.png (256 px).
Sortie (format de Scripts/pnj.gd, cases de 96 px, 3 rangées bas / haut / côté droit) : Assets/HD/pnj_<Nom>.png (4 poses), pnj_<Nom>_repos.png (8 images), pnj_<Nom>_marche.png (8 images).
À lancer APRÈS traiter_hd.py (qu'il remplace pour les habitants). Aperçu : python3 Outils/preparer_pnj_rogue.py --apercu sortie.png
"""
import colorsys, os, sys
import numpy as np
from PIL import Image

RACINE = os.path.join(os.path.dirname(__file__), "..")
ANIM = os.path.join(RACINE, "Assets", "Heros", "animations")
SORTIE = os.path.join(RACINE, "Assets", "HD")
CASE = 96
K = 0.42                 # 256 px source -> 107 px : le personnage fait ~72 px HD = 24 px de jeu, comme le héros
PIEDS = 87               # ligne (dans la case de 96) où tombe le bas des bottes : = bas de la boîte de collision de l'habitant (Pnj : +3 px sous l'origine, sprite à -10)
BOTTES_SOURCE = 212      # ligne des bottes dans l'image source (256)

# nom -> (couleur du manteau / de l'armure, couleur des liserés, échelle)
VARIANTES = {
    "Villager":  ((124, 86, 54),  (222, 198, 150), 1.0),    # villageois : manteau brun
    "Woman":     ((156, 56, 80),  (238, 204, 128), 0.97),   # femme : manteau bordeaux
    "OldMan":    ((136, 142, 156), (232, 232, 240), 0.95),  # vieil homme : manteau gris clair
    "Boy":       ((62, 124, 84),  (236, 206, 104), 0.78),   # garçon : vert, plus petit
    "Villager2": ((150, 126, 60), (96, 72, 40),   1.02),    # paysan Léon : paille et olive
    "Villager3": ((84, 106, 148), (206, 210, 222), 1.05),   # soldat : acier bleuté, liserés argentés
    "KnightGold": ((204, 160, 52), (156, 40, 40),  1.08),   # capitaine : armure dorée, liserés rouges
    "Villager4": ((58, 112, 124), (234, 222, 172), 1.0),    # pêcheur : bleu canard
    "Villager5": ((196, 112, 62), (252, 232, 204), 0.98),   # fermière / Rosine : orange chaud
    "Vendeur":   ((176, 84, 44),  (246, 206, 96),  0.9),    # petit marchand : rouille et or
    "Ermite":    ((72, 94, 64),   (160, 140, 96),  0.96),   # ermite : vert mousse
}
DIRECTIONS = ["south", "north", "east"]


def charger(anim, d, n):
    return Image.open(os.path.join(ANIM, anim, d, "frame_%03d.png" % n)).convert("RGBA")


def repeindre(im, tissu, lisere):
    """Repeint le manteau et l'armure (sombres) et les liserés (cuivre) ; la peau, les cheveux et le trait noir ne changent pas."""
    a = np.array(im).astype(np.float32)
    rgb = a[..., :3] / 255.0
    mx, mn = rgb.max(-1), rgb.min(-1)
    v = mx
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    # teinte approchée (en degrés)
    d = np.maximum(mx - mn, 1e-6)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    # la TÊTE (moitié haute du personnage) garde ses couleurs chaudes : visage et cheveux ne changent jamais ; les liserés cuivrés sont sur le corps
    ys = np.where((a[..., 3] > 30).any(axis=1))[0]
    limite = ys.min() + 0.50 * (ys.max() - ys.min())
    tete = (np.arange(a.shape[0]) < limite)[:, None]
    chaud = (h >= 12) & (h <= 40) & (s >= 0.3) & (v >= 0.26)
    peau = (chaud & tete) | ((h <= 34) & (v >= 0.88) & (s > 0.15))
    lis = (~peau) & chaud & (s >= 0.38)
    trait = v < 0.075
    tissu_m = ~(peau | lis | trait)
    out = rgb.copy()
    t = np.clip(v / 0.42, 0, 1.2)[..., None]       # clair/sombre du tissu d'origine
    base = np.array(tissu, dtype=np.float32) / 255.0
    sombre, clair = base * 0.30, np.minimum(base * 1.45 + 0.04, 1.0)
    rampe = np.where(t < 0.55, sombre + (base - sombre) * (t / 0.55), base + (clair - base) * np.clip((t - 0.55) / 0.65, 0, 1))
    out = np.where(tissu_m[..., None], rampe, out)
    tl = np.clip((v - 0.26) / 0.52, 0, 1)[..., None]   # liseré : de l'ombre à la lumière
    lb = np.array(lisere, dtype=np.float32) / 255.0
    out = np.where(lis[..., None], lb * (0.55 + 0.6 * tl), out)
    a[..., :3] = np.clip(out, 0, 1) * 255
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def case(im, echelle):
    """Une image source (256 px) -> une case de 96 px, les bottes sur la ligne PIEDS."""
    k = K * echelle
    p = im.resize((max(1, round(256 * k)), max(1, round(256 * k))), Image.LANCZOS)
    c = Image.new("RGBA", (CASE, CASE))
    c.alpha_composite(p, (round(CASE / 2 - 128 * k), round(PIEDS - BOTTES_SOURCE * k))) if False else c.paste(p, (round(CASE / 2 - 128 * k), round(PIEDS - BOTTES_SOURCE * k)), p)
    return c


def planche(nom, anim, tissu, lisere, echelle):
    cols = 8
    pl = Image.new("RGBA", (cols * CASE, 3 * CASE))
    for r, d in enumerate(DIRECTIONS):
        for n in range(cols):
            pl.paste(case(repeindre(charger(anim, d, n), tissu, lisere), echelle), (n * CASE, r * CASE))
    return pl


def fabriquer(nom):
    tissu, lisere, echelle = VARIANTES[nom]
    repos = planche(nom, "idle", tissu, lisere, echelle)
    marche = planche(nom, "walk", tissu, lisere, echelle)
    repos.save(os.path.join(SORTIE, "pnj_%s_repos.png" % nom))
    marche.save(os.path.join(SORTIE, "pnj_%s_marche.png" % nom))
    # planche fixe : bas, haut, gauche (profil retourné), droite
    poses = [case(repeindre(charger("idle", d, 0), tissu, lisere), echelle) for d in DIRECTIONS]
    base = Image.new("RGBA", (4 * CASE, CASE))
    for i, c in enumerate([poses[0], poses[1], poses[2].transpose(Image.FLIP_LEFT_RIGHT), poses[2]]):
        base.paste(c, (i * CASE, 0))
    base.save(os.path.join(SORTIE, "pnj_%s.png" % nom))
    return repos


if __name__ == "__main__":
    reperes = {}
    for nom in VARIANTES:
        reperes[nom] = fabriquer(nom)
        print("écrit : pnj_%s (+ _repos, _marche)" % nom)
    if "--apercu" in sys.argv:
        sortie = sys.argv[sys.argv.index("--apercu") + 1]
        ap = Image.new("RGBA", (len(VARIANTES) * 110, 220), (96, 150, 80, 255))
        h = Image.open(os.path.join(RACINE, "Assets", "HD", "heros_rogue_hd.png")).convert("RGBA").crop((0, 0, 128, 128))
        ap.paste(h.resize((round(128 * 0.28 * 3 / 0.28 * 0.42 / 0.42), round(128 * 0.28 * 3 / 0.28 * 0.42 / 0.42)), Image.LANCZOS), (0, 0)) if False else None
        for i, (nom, rep) in enumerate(reperes.items()):
            ap.alpha_composite(rep.crop((0, 0, CASE, CASE)), (i * 110 + 6, 4))
            ap.alpha_composite(rep.crop((0, 2 * CASE, CASE, 3 * CASE)), (i * 110 + 6, 108))
        ap.resize((ap.width * 2, ap.height * 2), Image.LANCZOS).save(sortie)
