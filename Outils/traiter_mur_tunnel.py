"""Porte de gauche de Sagesse 3 : le tunnel peint est MURÉ par un morceau du mur de gauche (briques copiées de la même image).
La porte (2 colonnes x 3 rangées : cases (1..2, 6..8)) se relève comme une herse et laisse voir le tunnel.
-> Assets/HD/herse_peinte_32x48.png (+ tuile 16 px). À LANCER APRÈS traiter_forteresse.py."""
import os
from PIL import Image, ImageFilter

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = 3
fond = Image.open(os.path.join(R, "Assets", "HD", "fond_sagesse_3.png")).convert("RGBA")
# zone de l'arche (HD) : x 60-132 (s'arrête avant le sol clair), y 280-400 ; la porte commence en (48, 288)
X0, Y0, X1, Y1 = 60, 288, 132, 400
# briques du mur de gauche (bande x 0-58) prises A LA MÊME HAUTEUR : les rangées de briques restent alignées avec le mur autour
src = fond.crop((0, Y0, 58, Y1))
patch = Image.new("RGBA", (X1 - X0, Y1 - Y0))
x = 0
miroir = False
while x < patch.width:
    morceau = src.transpose(Image.FLIP_LEFT_RIGHT) if miroir else src
    patch.paste(morceau, (x, 0))
    x += src.width
    miroir = not miroir
masque = Image.new("L", patch.size, 255)
patch.putalpha(masque)
toile = Image.new("RGBA", (32 * K, 48 * K), (0, 0, 0, 0))
toile.alpha_composite(patch, (X0 - 48, Y0 - 288))
toile.save(os.path.join(R, "Assets", "HD", "herse_peinte_32x48.png"))
toile.resize((32, 48), Image.BOX).save(os.path.join(R, "Assets", "Gemini", "tuiles", "herse_peinte_32x48.png"))
print("mur du tunnel écrit")
