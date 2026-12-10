"""Interrupteur de puits (plume 3c) : planche Gemini `originaux/interrupteur_puits.jpg` (2 puits vus de dessus : bouton éteint / voyant vert allumé)
-> Assets/HD/interrupteur_off.png et interrupteur_on.png (48x48 = 3x la case de 16 px ; le jeu les affiche à la taille d'une case, pixelisés)."""
import os
from PIL import Image
RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
im = Image.open(os.path.join(RACINE, "Assets/Gemini/originaux/interrupteur_puits.jpg")).convert("RGB")
BOITES = {"off": (200, 250, 784, 843), "on": (1200, 250, 1801, 843)}
for nom, b in BOITES.items():
    p = im.crop(b).resize((48, 48), Image.LANCZOS)
    p.save(os.path.join(RACINE, "Assets/HD/interrupteur_%s.png" % nom))
    print("ok", nom)
