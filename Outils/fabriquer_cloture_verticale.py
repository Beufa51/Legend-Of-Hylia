"""Clôture VERTICALE (barricade pivotée, lettre `!`) -> Assets/HD/v_cloture_v.png (48x96 = 1x2 cases en HD x3).
Deux poteaux (un par case) reliés par deux traverses vues du dessus ; poteau et couleurs repris de v_poteau.png / v_cloture.png.
À lancer APRÈS traiter_hd.py / traiter_lot3.py."""
from PIL import Image, ImageDraw
import os
HD = os.path.join(os.path.dirname(__file__), "..", "Assets", "HD")
poteau = Image.open(os.path.join(HD, "v_poteau.png")).convert("RGBA")
clot = Image.open(os.path.join(HD, "v_cloture.png")).convert("RGBA")
# couleurs de la traverse : on lit la clôture horizontale au milieu de la première traverse
cx = clot.width // 2
clair = clot.getpixel((cx, int(clot.height * 0.34)))
sombre = clot.getpixel((cx, int(clot.height * 0.43)))
contour = (60, 36, 24, 255)
W, H = 48, 96
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
px = (W - poteau.width) // 2
haut_bas = H - poteau.height - 3          # poteau de la case du bas : pieds à 3 px du bas
haut_haut = haut_bas - 48                  # poteau de la case du haut : une case (48 px HD) plus haut
# traverses : deux planches verticales entre les poteaux, de part et d'autre du milieu
y0 = haut_haut + poteau.height // 2
y1 = haut_bas + poteau.height // 2
for x in (px - 5, px + poteau.width - 1):
    d.rectangle((x - 1, y0, x + 6, y1), fill=contour)
    d.rectangle((x, y0 + 1, x + 5, y1 - 1), fill=sombre[:3] + (255,))
    d.rectangle((x, y0 + 1, x + 2, y1 - 1), fill=clair[:3] + (255,))
img.alpha_composite(poteau, (px, haut_haut))
img.alpha_composite(poteau, (px, haut_bas))
img.save(os.path.join(HD, "v_cloture_v.png"))
print("écrit v_cloture_v.png", img.size)
