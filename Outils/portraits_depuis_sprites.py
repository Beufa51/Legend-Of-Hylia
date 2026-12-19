"""Fabrique les portraits de dialogue (Assets/HD/portrait_<id>.png, 52x52) a partir des VRAIS sprites des
habitants (visage de face, 1re image de la planche de repos) : meme dessin que dans le village.
A lancer APRES traiter_hd.py / preparer_pnj_*.py / preparer_soeurs.py (qui ecrivent les planches) ;
remplace traiter_portraits.py (portraits peints par Gemini, style different)."""
from PIL import Image, ImageDraw
import os
RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HD = os.path.join(RACINE, "Assets", "HD")
# id du portrait -> (planche, taille d'une case, couleur du fond)
PORTRAITS = {
    "maman": ("pnj_Woman_repos.png", 96, (214, 160, 120)),
    "colette": ("pnj_Woman_repos.png", 96, (150, 190, 150)),
    "heros": ("heros_rogue_hd.png", 128, (120, 140, 170)),
    "ermite": ("pnj_Ermite_repos.png", 96, (120, 160, 120)),
    "marchande": ("pnj_Romane_repos.png", 96, (200, 140, 150)),
    "valentine": ("pnj_Valentine_repos.png", 96, (170, 140, 190)),
    "leon": ("pnj_Villager2_repos.png", 96, (200, 180, 120)),
    "anselme": ("pnj_OldMan_repos.png", 96, (140, 170, 200)),
    "magicienne": ("pnj_Sage_repos.png", 96, (150, 120, 190)),
}
T = 52


def portrait(nom, planche, case, fond):
    img = Image.open(os.path.join(HD, planche)).convert("RGBA").crop((0, 0, case, case))
    bbox = img.getbbox()
    x0, y0, x1, y1 = bbox
    haut = y1 - y0
    cote = int(max(x1 - x0, haut * 0.6) * 1.0)          # tete + un peu d'epaules
    cx = (x0 + x1) // 2
    zone = (cx - cote // 2, y0 - 2, cx + cote // 2, y0 - 2 + cote)
    tete = img.crop(zone).resize((T, T), Image.NEAREST)
    # fond degrade chaud + liseré sombre, comme un cadre de vignette
    sortie = Image.new("RGBA", (T, T), fond + (255,))
    d = ImageDraw.Draw(sortie)
    for y in range(T):
        k = 1.0 - 0.28 * y / T
        d.line([(0, y), (T, y)], fill=tuple(int(c * k) for c in fond) + (255,))
    sortie.alpha_composite(tete)
    d.rectangle([0, 0, T - 1, T - 1], outline=(40, 28, 24, 255))
    return sortie


for nom, (planche, case, fond) in PORTRAITS.items():
    if not os.path.exists(os.path.join(HD, planche)):
        print("manque", planche)
        continue
    portrait(nom, planche, case, fond).save(os.path.join(HD, "portrait_%s.png" % nom))
    print("portrait_%s.png" % nom)
