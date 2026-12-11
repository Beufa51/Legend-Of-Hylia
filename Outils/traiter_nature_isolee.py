"""Planche Gemini `nature_isolee.jpg` (8 objets de nature isolés sur magenta) -> Assets/HD/v_nat_*.png (3x la taille jeu).
Objets utilisés (lettres d'exterieur.gd::OBJETS_G) : `<` tas de rochers, `>` souche à racines, `[` tronc couché, `^` fougères, `]` champignons.
À lancer APRÈS traiter_hd.py. Tailles en pixels « jeu » (hauteur approximative)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import traiter_hd as h
RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
im = Image.open(os.path.join(RACINE, 'Assets/Gemini/originaux/nature_isolee.jpg')).convert('RGB')
S = im.width / 2000.0   # les coordonnées ci-dessous sont celles d'une image de 2000 px de large
# nom : (boîte en px d'une image de 2000 de large, largeur jeu)
OBJETS = {
    'v_nat_rochers': ((520, 80, 980, 430), 24), 'v_nat_souche': ((1020, 100, 1480, 430), 20),
    'v_nat_fougeres': ((1520, 80, 1980, 430), 20), 'v_nat_tronc': ((1020, 640, 1480, 950), 34),
    'v_nat_champignons': ((1540, 660, 1960, 950), 16), 'v_nat_buisson_rond': ((60, 80, 440, 430), 22),
}
a = np.array(im)
for nom, (b, w) in OBJETS.items():
    x0, y0, x1, y1 = [int(v * S) for v in b]
    obj = h.detourer(a, (x0, y0, x1, y1))
    hj = max(1, round(obj.height * w / obj.width))
    obj.resize((w * 3, hj * 3), Image.LANCZOS).save(os.path.join(RACINE, 'Assets/HD', nom + '.png'))
    print(nom, w, hj)
