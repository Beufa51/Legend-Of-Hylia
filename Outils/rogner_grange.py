"""Rogne la marge transparente à droite de la grange (v_maison_bois.png) : elle faisait bloquer ~2,5 cases de pelouse invisibles.
Image finale 336x366 (112 px de jeu), contenu collé à gauche ; emprise de la grange = 6x3 (exterieur.gd, generer_village.py).
À lancer APRÈS traiter_hd.py (qui régénère l'image large) et AVANT generer_village.py."""
from PIL import Image
p = "Assets/HD/v_maison_bois.png"
im = Image.open(p).convert("RGBA")
if im.width > 336:
    im.crop((0, 0, 336, im.height)).save(p)
print("grange :", Image.open(p).size)
