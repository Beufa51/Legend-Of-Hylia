"""Bac à fleurs VIDE (v_bac_vide.png) : le bac du village (v_bac_fleurs.png) sans ses fleurs, pour qu'on y plante les siennes
(Scripts/jardin.gd, export `bacs` d'exterieur.gd). À lancer APRÈS traiter_decor_facade.py (qui écrit v_bac_fleurs.png)."""
import os, random
from PIL import Image

RACINE = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(RACINE, "Assets", "HD", "v_bac_fleurs.png")
a = Image.open(SRC).convert("RGBA")
rnd = random.Random(7)
BORD = (224, 150, 94)
for y in range(0, 27):
    for x in range(a.width):
        if y < 5:
            a.putpixel((x, y), (0, 0, 0, 0))            # têtes de fleurs au-dessus du rebord : effacées
        elif y < 8:
            if 3 <= x < a.width - 3:
                a.putpixel((x, y), BORD + (255,))        # rebord de bois du haut
        elif 4 <= x < a.width - 4:
            t = rnd.randint(-10, 10)                     # terre brune
            a.putpixel((x, y), (86 + t, 46 + t // 2, 70 + t // 2, 255))
a.save(os.path.join(RACINE, "Assets", "HD", "v_bac_vide.png"))
bg = Image.new("RGBA", a.size, (90, 150, 70, 255)); bg.alpha_composite(a)
bg.resize((a.width * 3, a.height * 3), Image.NEAREST).save(os.path.join(os.path.dirname(__file__), "apercus", "bac_vide.png"))
