"""Planche Gemini `decor_sol.jpg` (8 décors de sol isolés sur magenta) -> Assets/Gemini/tuiles/ds_*.png (posés par vie_salle.gd, sans collision).
Non utilisée : la flaque sombre (`ds_flaque`, découpée) se confondrait avec l'eau des énigmes. À lancer APRÈS traiter_decor_mural.py."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import traiter_hd as h
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
im = Image.open(os.path.join(R, 'Assets/Gemini/originaux/decor_sol.jpg')).convert('RGB')
S = im.width / 2000.0
OBJ = {'ds_mousse': ((60, 380, 450, 640), 22), 'ds_racines': ((520, 330, 980, 670), 26), 'ds_flaque': ((1040, 390, 1460, 640), 24),
       'ds_eclats': ((1550, 360, 1940, 650), 22), 'ds_suie': ((50, 880, 460, 1150), 24), 'ds_fissure': ((530, 840, 950, 1180), 24),
       'ds_feuilles': ((1060, 870, 1450, 1150), 22), 'ds_ossements': ((1570, 860, 1930, 1150), 22)}
a = np.array(im)
for nom, (b, w) in OBJ.items():
    o = h.detourer(a, tuple(int(v * S) for v in b))
    hj = max(1, round(o.height * w / o.width))
    o.resize((w, hj), Image.LANCZOS).save(os.path.join(R, 'Assets/Gemini/tuiles', nom + '.png'))
    print(nom, w, hj)
