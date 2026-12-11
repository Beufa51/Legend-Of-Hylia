"""Planche Gemini `donjon_isole.jpg` (8 objets de donjon isolés sur magenta) -> Assets/Gemini/tuiles/dj_*.png (pixels, 16 px par case).
Lettres de room.gd : `%` tas d'os, `&` gravats, `$` tonneau brisé, `@` colonne cassée, `*` étagère de grimoires, `=` bougies sur socle, `}` sac éventré.
À lancer APRÈS traiter_lot_donjon.py. Les chaînes pendues sont découpées aussi (`dj_chaines`), non posées pour l'instant."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import traiter_hd as h
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
im = Image.open(os.path.join(R, 'Assets/Gemini/originaux/donjon_isole.jpg')).convert('RGB')
S = im.width / 2000.0
# nom : (boîte sur 2000 px de large, largeur en pixels jeu)
OBJ = {'dj_os': ((60, 240, 450, 540), 22), 'dj_chaines': ((570, 110, 930, 540), 20), 'dj_tonneau': ((1090, 130, 1410, 550), 16),
       'dj_colonne': ((1590, 110, 1920, 550), 16), 'dj_gravats': ((40, 930, 460, 1260), 22), 'dj_etagere': ((570, 820, 930, 1290), 18),
       'dj_bougies': ((1130, 810, 1370, 1270), 14), 'dj_sac': ((1560, 900, 1950, 1260), 20)}
a = np.array(im)
for nom, (b, w) in OBJ.items():
    o = h.detourer(a, tuple(int(v * S) for v in b))
    hj = max(1, round(o.height * w / o.width))
    o.resize((w, hj), Image.LANCZOS).save(os.path.join(R, 'Assets/Gemini/tuiles', nom + '.png'))
    print(nom, w, hj)
