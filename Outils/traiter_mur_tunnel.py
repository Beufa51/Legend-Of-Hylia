"""Porte de gauche de Sagesse 3 : le tunnel peint est MURÉ par un morceau du mur de gauche (briques copiées de la même image).
La porte (2 colonnes x 3 rangées : cases (1..2, 6..8)) se relève comme une herse et laisse voir le tunnel.
-> Assets/HD/herse_peinte_32x48.png (+ tuile 16 px). À LANCER APRÈS traiter_forteresse.py."""
import os
from PIL import Image, ImageFilter

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = 3
fond = Image.open(os.path.join(R, "Assets", "HD", "fond_sagesse_3.png")).convert("RGBA")
# briques unies du mur de gauche (bande x 0-60), mises bout à bout en miroir pour couvrir l'arche
src = fond.crop((0, 300, 60, 388))
bande = Image.new("RGBA", (120, 88))
bande.paste(src, (0, 0))
bande.paste(src.transpose(Image.FLIP_LEFT_RIGHT), (60, 0))
# zone de l'arche (HD) : x 60-140, y 280-400 ; la porte commence en (48, 288)
X0, Y0, X1, Y1 = 60, 280, 140, 400
toile = Image.new("RGBA", (32 * K, 48 * K), (0, 0, 0, 0))
patch = Image.new("RGBA", (X1 - X0, Y1 - Y0))
for dy in range(0, Y1 - Y0, 88):
    patch.paste(bande.crop((0, 0, X1 - X0, min(88, Y1 - Y0 - dy))), (0, dy))
masque = Image.new("L", patch.size, 0)
masque.paste(255, (3, 3, patch.width - 3, patch.height - 3))
patch.putalpha(masque.filter(ImageFilter.GaussianBlur(2)))
toile.alpha_composite(patch, (X0 - 48, max(0, Y0 - 288)), source=(0, max(0, 288 - Y0)) if Y0 < 288 else (0, 0))
toile.save(os.path.join(R, "Assets", "HD", "herse_peinte_32x48.png"))
toile.resize((32, 48), Image.BOX).save(os.path.join(R, "Assets", "Gemini", "tuiles", "herse_peinte_32x48.png"))
print("mur du tunnel écrit")
