"""Découpe la planche Gemini `sols_donjon_varies.jpg` en tuiles de sol 16x16.
Écrit dans Assets/Gemini/tuiles/ : sol_<nom>, sol_<nom>_b (retournée), _c, _d (variantes rares).
À lancer APRÈS traiter_sols_droite.py. Styles : moussues, bois_sombre, or_terni, humide, marbre_clair, fissuree.
"""
from PIL import Image, ImageOps
import os
RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(RACINE, 'Assets/Gemini/originaux/sols_donjon_varies.jpg')
SORTIE = os.path.join(RACINE, 'Assets/Gemini/tuiles')
# boîte de chaque échantillon (x0, y0, x1, y1) en pixels de l'original 2048
BOITES = {
    'moussues': (410, 50, 1006, 680), 'bois_sombre': (1040, 50, 1640, 680),
    'fissuree': (410, 710, 1006, 1336), 'or_terni': (1040, 710, 1640, 1336),
    'humide': (410, 1366, 1006, 1996), 'marbre_clair': (1040, 1366, 1640, 1996),
}
# crops (fractions de la boîte) : base, c, d
# une PÉRIODE exacte (1 dalle + 1 joint) : la tuile se raccorde sans couture
P = 1 / 3
CROPS = [(0.5 * P, 0.5 * P, 1.5 * P, 1.5 * P), (0.5 * P + P, 0.5 * P, 1.5 * P + P, 1.5 * P), (0.5 * P, 0.5 * P + P, 1.5 * P, 1.5 * P + P)]
im = Image.open(SRC).convert('RGB')
for nom, (x0, y0, x1, y1) in BOITES.items():
    w, h = x1 - x0, y1 - y0
    tuiles = []
    for fx0, fy0, fx1, fy1 in CROPS:
        c = im.crop((int(x0 + fx0 * w), int(y0 + fy0 * h), int(x0 + fx1 * w), int(y0 + fy1 * h)))
        tuiles.append(c.resize((16, 16), Image.LANCZOS))
    base, c, d = tuiles
    if nom == 'fissuree':  # évite la flaque (centre) : base = coin
        base = tuiles[0]
    base.save(f'{SORTIE}/sol_{nom}.png')
    ImageOps.mirror(base).save(f'{SORTIE}/sol_{nom}_b.png')
    c.save(f'{SORTIE}/sol_{nom}_c.png')
    d.save(f'{SORTIE}/sol_{nom}_d.png')
print('ok')
