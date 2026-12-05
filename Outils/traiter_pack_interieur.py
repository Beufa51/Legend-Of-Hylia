#!/usr/bin/env python3
"""MEUBLES COSY du pack « Top Down House » (Craftpix, Assets/TopDownHouse_*.png : planches de meubles en deux variantes, orange = State1 / vert-or = State2).
Découpe chaque meuble (boîtes approximatives en pixels du jeu, puis détourage sur les pièces qui y tombent), l'agrandit x3 sans lissage et l'écrit
dans Assets/HD/v_pk_<nom>.png (image HD : le jeu la prend toute seule, et le shader de pixels nets s'applique). Les planches ont la même disposition
dans les deux variantes : on découpe donc chaque meuble aux deux couleurs (`_v` = version verte). À lancer APRÈS traiter_hd.py."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S1 = Image.open(os.path.join(RACINE, "Assets/TopDownHouse_FurnitureState1.png")).convert("RGBA")
S2 = Image.open(os.path.join(RACINE, "Assets/TopDownHouse_FurnitureState2.png")).convert("RGBA")
SORTIE = os.path.join(RACINE, "Assets/HD")

# nom : ("pt", x, y) = le meuble qui contient ce point (composante opaque de la planche) ; ("box", x0, y0, x1, y1) = tout ce qui est dans cette boîte
# (pour les meubles collés les uns aux autres). Coordonnées en pixels de la planche (relevées sur un agrandissement x4, divisées par 4).
def P(x, y): return ("pt", x // 4, y // 4)
def B(x0, y0, x1, y1): return ("box", x0 // 4, y0 // 4, x1 // 4, y1 // 4)
BOITES = {
    "chevet": P(60, 70), "armoire_etroite": P(150, 50), "buffet": P(250, 60),
    "chaise_blanche": P(350, 60), "chaise_blanche_cote": P(410, 70), "tabouret_blanc": P(480, 90),
    "chaise_bois": B(512, 15, 580, 128), "chaise_bois_cote": B(580, 15, 636, 128), "chaise_bois2": B(640, 40, 704, 126),
    "table_ronde_pied": B(705, 8, 768, 105), "tabouret_bois": B(772, 65, 830, 126),
    "table_longue": P(100, 190), "etagere_basse": P(250, 200), "banc_pouf": P(385, 215),
    "tapis_runner_v": B(452, 130, 512, 256), "tapis_runner_h": B(514, 130, 636, 192), "tapis_ovale": P(575, 225),
    "tapis_grand": B(640, 126, 832, 256), "tapis_losanges": B(672, 260, 802, 446),
    "lit": P(60, 350), "bibliotheque_haute": P(220, 350), "armoire_haute": B(320, 256, 370, 446),
    "bibliotheque_pleine": P(480, 350), "colonne": P(607, 350),
    "commode": P(65, 540), "armoire_brune": P(160, 540), "portemanteau": P(225, 550),
    "horloge": B(280, 452, 368, 634), "lampadaire": P(418, 540), "miroir": P(510, 540),
    "poele": P(640, 560), "fauteuil_cote": P(750, 540),
    "plante": P(32, 720), "canape_petit": B(97, 668, 292, 746), "canape": B(355, 645, 548, 766),
    "fauteuil": B(578, 640, 702, 766), "fauteuil_rond": B(708, 655, 832, 766), "canape_cote": P(45, 900),
    "frigo": P(190, 890), "cuisiniere": B(262, 770, 380, 938), "plan_travail": B(385, 772, 700, 950),
    "plan_angle": B(700, 772, 832, 1026), "ustensiles": P(320, 990), "coussin_chien": P(450, 990), "lampe_table": P(35, 1090),
}


def decouper(feuille, spec):
    a = np.array(feuille)
    lab, n = ndi.label(a[..., 3] > 200, structure=np.ones((3, 3)))
    if spec[0] == "pt":
        k = lab[spec[2], spec[1]]
        if k == 0:
            return None
        masque = ndi.binary_dilation(lab == k, iterations=2) & (a[..., 3] > 0) & ((lab == k) | (lab == 0))   # + l'ombre (alpha faible) autour
    else:
        x0, y0, x1, y1 = spec[1:]
        masque = np.zeros(a.shape[:2], bool)
        masque[y0:y1, x0:x1] = a[y0:y1, x0:x1, 3] > 0
    a[~masque] = 0
    im = Image.fromarray(a, "RGBA")
    b = im.getbbox()
    return im.crop(b) if b else None


def main():
    os.makedirs(SORTIE, exist_ok=True)
    ecrits = 0
    for nom, boite in BOITES.items():
        for feuille, suffixe in ((S1, ""), (S2, "_v")):
            im = decouper(feuille, boite)
            if im is None or im.width < 4:
                print("VIDE :", nom)
                continue
            im.resize((im.width * 3, im.height * 3), Image.NEAREST).save(os.path.join(SORTIE, "v_pk_%s%s.png" % (nom, suffixe)))
            ecrits += 1
            if suffixe == "":
                print(nom, im.size)
    print(ecrits, "images écrites")


if __name__ == "__main__":
    main()
