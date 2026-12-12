"""Planche Gemini `decor_mural.jpg` (8 décors collés au mur, fond magenta, chacun sur un morceau de mur de briques grises)
-> Assets/Gemini/tuiles/dm_*.png. Les objets de couleur sont détourés du mur par masque (couleur / sombre / clair) ;
grille, plaque runique, écusson, torche : recadrés tels quels (leur cadre est net). À lancer APRÈS traiter_donjon_isole.py."""
import os
import numpy as np
from PIL import Image, ImageFilter
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
im = Image.open(os.path.join(R, 'Assets/Gemini/originaux/decor_mural.jpg')).convert('RGB')
S = im.width / 2000.0
# nom : (boîte sur 2000 px, mode, largeur jeu)
OBJ = {'dm_chaines': ((105, 285, 395, 615), 'brun', 14), 'dm_fissure': ((615, 195, 875, 655), 'sombre', 14),
       'dm_banniere': ((1085, 275, 1415, 635), 'sature', 18), 'dm_ecusson': ((1625, 300, 1865, 595), 'cadre', 16),
       'dm_torche': ((185, 915, 285, 1255), 'brun', 7), 'dm_toile': ((565, 870, 935, 1310), 'clair', 22),
       'dm_grille': ((1125, 980, 1380, 1240), 'cadre', 14), 'dm_plaque': ((1605, 1020, 1895, 1195), 'cadre', 18)}
for nom, (b, mode, w) in OBJ.items():
    x0, y0, x1, y1 = [int(v * S) for v in b]
    c = im.crop((x0, y0, x1, y1)); a = np.array(c).astype(float)
    r, g, bl = a[..., 0], a[..., 1], a[..., 2]
    mx, mn = a.max(2), a.min(2); sat = (mx - mn) / (mx + 1)
    lum = a.mean(2)
    if mode == 'sature': m = sat > 0.38
    elif mode == 'sombre': m = lum < 55
    elif mode == 'clair': m = (lum > 185) & (sat < 0.2)
    elif mode == 'brun': m = ((sat > 0.28) & (r > bl + 25)) | (lum < 60)
    else: m = np.ones(lum.shape, bool)
    al = Image.fromarray((m * 255).astype('uint8'))
    if mode in ('sature', 'brun'):
        al = al.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(3))   # referme les trous, garde le contour
    c.putalpha(al)
    bb = c.getbbox()
    if bb: c = c.crop(bb)
    hj = max(1, round(c.height * w / c.width))
    c.resize((w, hj), Image.LANCZOS).save(os.path.join(R, 'Assets/Gemini/tuiles', nom + '.png'))
    print(nom, w, hj)
