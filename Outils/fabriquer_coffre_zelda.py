"""COFFRE du village (Assets/HD/v_coffre_1..5.png, 60x66 = image de jeu 20x22 x3) fabriqué avec la planche `Assets/RPG Chests.png`
(Craftpix « RPG Chests » : 9 coffres x 4 images de 32x32, de fermé à grand ouvert), agrandie x3 sans lissage, posée en bas au centre.
Coffre choisi par la variable d'environnement COFFRE (0 = bois à gemme rouge [défaut], 1 acier, 2 or et rubis, 3 vert, 4 bleu, 5 rouge, 6 cuivre, 7 or, 8 crâne).
Images : 1 fermé, 2 fermé, 3 s'entrouvre, 4 ouvert, 5 grand ouvert. À lancer APRÈS traiter_hd.py (qui écrit les anciens coffres)."""
import os
from PIL import Image

col = int(os.environ.get("COFFRE", "0"))
planche = Image.open("Assets/RPG Chests.png").convert("RGBA")
images = [planche.crop((col * 32, r * 32, col * 32 + 32, r * 32 + 32)) for r in range(4)]
# boîte commune aux 4 images (le coffre ne bouge pas dans la case)
x0 = min(i.getbbox()[0] for i in images); y0 = min(i.getbbox()[1] for i in images)
x1 = max(i.getbbox()[2] for i in images); y1 = max(i.getbbox()[3] for i in images)
ordre = [0, 0, 1, 2, 3]
for n, k in enumerate(ordre, 1):
    c = images[k].crop((x0, y0, x1, y1)).resize(((x1 - x0) * 3, (y1 - y0) * 3), Image.NEAREST)
    out = Image.new("RGBA", (60, 66), (0, 0, 0, 0))
    out.alpha_composite(c, ((60 - c.width) // 2, 64 - c.height))
    out.save("Assets/HD/v_coffre_%d.png" % n)
print("coffres écrits", (x1 - x0, y1 - y0))
