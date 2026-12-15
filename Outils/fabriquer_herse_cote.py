"""Herse de la porte de GAUCHE de Sagesse 3 (le tunnel est dans le mur de gauche : la grille se voit PAR LA TRANCHE).
Vue de dessus oblique : une rangée de piques verticales alignées le long de l'ouverture (palissade de fer), même acier
bleu-gris et mêmes contours que la herse de la planche Gemini. -> Assets/HD/herse_peinte_32x32.png (+ tuile 16 px).
À LANCER APRÈS traiter_herse_gemini.py. La porte occupe les cases (1..2, 6..7) = x 16-48, y 96-128 (px de jeu)."""
import os
from PIL import Image

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = 3
CONTOUR, OMBRE, MILIEU, CLAIR = (22, 30, 50, 255), (46, 58, 86, 255), (92, 110, 140, 255), (160, 182, 208, 255)
im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
X = 17          # colonne de la palissade (le plan de l'ouverture est vers x = 44 en px de jeu, soit 28 dans la porte)
H = 7           # hauteur d'une pique
for pied in (7, 14, 21, 28):
    for y in range(pied - H, pied + 1):
        if y < 0 or y > 31:
            continue
        if y == pied - H:                       # pointe
            im.putpixel((X + 1, y), CONTOUR)
            continue
        if y == pied - H + 1:
            for dx, c in ((0, CONTOUR), (1, CLAIR), (2, CONTOUR)):
                im.putpixel((X + dx, y), c)
            continue
        for dx, c in ((0, CONTOUR), (1, CLAIR), (2, MILIEU), (3, CONTOUR)):
            im.putpixel((X + dx, y), c)
    pass
    if False:                              # ombre au pied (ancrage dans le sol)
        for dx in range(0, 5):
            if 0 <= pied + 1 <= 31:
                im.putpixel((X + dx, pied + 1), (10, 14, 24, 150))
for y in range(2, 32):                          # longeron de fer continu au pied des piques
    im.putpixel((X + 4, y), OMBRE if y % 2 else CONTOUR)
im.resize((32 * K, 32 * K), Image.NEAREST).save(os.path.join(R, "Assets", "HD", "herse_peinte_32x32.png"))
im.save(os.path.join(R, "Assets", "Gemini", "tuiles", "herse_peinte_32x32.png"))
print("herse de côté écrite")
