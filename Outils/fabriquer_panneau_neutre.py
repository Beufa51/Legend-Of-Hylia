"""Panneau SANS flèche (planche rectangulaire sur un poteau) -> Assets/HD/v_panneau.png (48x60, grille 16x20 agrandie x3).
Les anciens panneaux avaient une flèche vers la droite quel que soit l'endroit. A lancer APRES traiter_lot3 / traiter_hd."""
from PIL import Image, ImageDraw
CONTOUR, CLAIR, MOYEN, SOMBRE, POT, POT2 = (58, 32, 16), (196, 134, 78), (160, 100, 54), (122, 72, 38), (140, 90, 50), (104, 64, 34)
g = Image.new("RGBA", (16, 20), (0, 0, 0, 0)); d = ImageDraw.Draw(g)
d.rectangle([7, 8, 9, 19], fill=POT, outline=CONTOUR); d.line([(8, 9), (8, 18)], fill=POT2)      # poteau
d.rectangle([1, 2, 14, 10], fill=MOYEN, outline=CONTOUR)                                         # planche
d.line([(2, 3), (13, 3)], fill=CLAIR); d.line([(2, 6), (13, 6)], fill=SOMBRE); d.line([(2, 9), (13, 9)], fill=SOMBRE)
for x in (3, 12): d.point((x, 5), fill=CONTOUR)                                                  # clous
g.resize((48, 60), Image.NEAREST).save("Assets/HD/v_panneau.png")
