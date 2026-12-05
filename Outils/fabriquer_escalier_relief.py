"""Escalier des collines (v_escalier.png, 96x192 = 32x64 px de jeu x3) : c'est l'ESCALIER DU PACK « TILESET VILLAGE TOP DOWN »
(STAIRS - DAY.png : grosses dalles de pierre moussues, bordées d'herbe et de terre), agrandi x3 sans lissage ; son herbe claire des coins est rendue
transparente (c'est l'herbe de la colline qui se voit). À lancer APRÈS traiter_hd.py (qui écrit l'ancien escalier)."""
import numpy as np
from PIL import Image

a = np.array(Image.open("Assets/TILESET VILLAGE TOP DOWN/STAIRS - DAY.png").convert("RGBA")).astype(float)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
vert = (g > r + 12) & (g > b + 50)
clair = vert & (g > 150)
a[clair, 3] = 0                      # l'herbe claire des coins devient transparente : on voit l'herbe de la colline en dessous
sombre = vert & ~clair               # ombres vertes du bord : on les garde, un peu moins bleutées
a[sombre, 0] *= 0.95
a[sombre, 1] *= 0.92
a[sombre, 2] *= 0.8
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").resize((96, 192), Image.NEAREST).save("Assets/HD/v_escalier.png")
print("escalier écrit")
