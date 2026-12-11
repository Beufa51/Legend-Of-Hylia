"""COFFRES DU DONJON (Assets/Gemini/tuiles/coffre_1..5.png, 20x22 px de jeu) = coffre d'ACIER de la planche `Assets/RPG Chests.png`
(Craftpix « RPG Chests », comme les coffres du village mais en pierre/acier pour aller avec le donjon), à taille d'origine (pas d'agrandissement), posé en bas au centre.
Choix du coffre par la variable COFFRE (1 acier [défaut], 8 crâne, 4 bleu...). Images : 1 fermé, 2 fermé, 3 entrouvert, 4 ouvert, 5 grand ouvert.
À lancer APRÈS traiter_lot_donjon.py (qui écrit les anciens coffres)."""
import os
from PIL import Image

col = int(os.environ.get("COFFRE", "1"))
planche = Image.open("Assets/RPG Chests.png").convert("RGBA")
images = [planche.crop((col * 32, r * 32, col * 32 + 32, r * 32 + 32)) for r in range(4)]
x0 = min(i.getbbox()[0] for i in images); x1 = max(i.getbbox()[2] for i in images)
bas = max(i.getbbox()[3] for i in images)
for n, k in enumerate([0, 0, 1, 2, 3], 1):
    c = images[k].crop((x0, 0, x1, bas))
    out = Image.new("RGBA", (20, 22), (0, 0, 0, 0))
    out.alpha_composite(c, ((20 - c.width) // 2, 22 - c.height))
    out.save("Assets/Gemini/tuiles/coffre_%d.png" % n)
print("coffres du donjon écrits", (x1 - x0, bas))
