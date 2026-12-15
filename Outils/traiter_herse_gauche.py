"""Herse de la porte de GAUCHE de Sagesse 3, peinte par Gemini DANS l'arche (originaux/forteresse sagess 3 herse.jpeg,
retouche de forteresse_sagesse_3.jpg). L'image de la porte = ce qui a changé entre les deux images (la herse seule).
-> Assets/HD/herse_peinte_32x48.png (+ tuile 16 px) ; porte = cases (1..2, 6..8) (generer_corps.py::d3).
À LANCER APRÈS traiter_forteresse.py et fabriquer_herse_cote.py."""
import os, sys
import numpy as np
from scipy import ndimage
from PIL import Image, ImageFilter

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import traiter_forteresse as tf

K = 3
SRC_NEUF = "forteresse sagess 3 herse.jpeg"
ancien = tf.charger("forteresse_sagesse_3.jpg", 1.0, -3)
neuf = tf.charger(SRC_NEUF, 1.0, -3)
a = np.array(ancien).astype(int)
b = np.array(neuf).astype(int)
diff = np.abs(a - b).sum(axis=2)
X0, Y0, X1, Y1 = 48, 280, 148, 410          # boîte autour de l'arche (HD)
m = np.zeros(diff.shape, bool)
m[Y0:Y1, X0:X1] = diff[Y0:Y1, X0:X1] > 36
m = ndimage.binary_closing(m, iterations=3)
m = ndimage.binary_fill_holes(m)
m = ndimage.binary_opening(m, iterations=1)
lab, n = ndimage.label(m)
if n:
    taille = ndimage.sum(m, lab, range(1, n + 1))
    m = lab == (1 + int(np.argmax(taille)))
masque = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
rgba = neuf.convert("RGBA")
rgba.putalpha(masque)
# porte = cases (1..2, 6..8) : x 48-144, y 288-432 (HD)
porte = rgba.crop((48, 288, 144, 432))
porte.save(os.path.join(R, "Assets", "HD", "herse_peinte_32x48.png"))
porte.resize((32, 48), Image.BOX).save(os.path.join(R, "Assets", "Gemini", "tuiles", "herse_peinte_32x48.png"))
fond = ancien.convert("RGBA")
fond.alpha_composite(rgba)
fond.crop((0, 200, 330, 460)).resize((660, 520), Image.NEAREST).save(os.path.join("/tmp/claude-0/s/908379960706/scratchpad", "g.png"))
Image.fromarray((m * 255).astype(np.uint8)).crop((0, 200, 330, 460)).save("/tmp/claude-0/s/908379960706/scratchpad/gm.png")
print("herse gauche écrite, pixels :", int(m.sum()))
