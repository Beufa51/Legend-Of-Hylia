"""Petits décors d'herbe de la planche `Assets/Gemini/originaux/GRASS+.png` (400x224, fond transparent) -> Assets/HD/v_gp_*.png (x3, pixels nets) :
4 fleurs (turquoise, grise, rose, orange), 3 clochettes blanches, 1 buisson fleuri, 3 brindilles, 3 pierres plates (+ 3 gros rochers).
Semés dans les prés par `exterieur.gd::_deco_ici` (pas bloquants, jamais sur un chemin / un objet / un champ d'herbe). À lancer APRÈS traiter_herbe_grass_plus.py."""
from PIL import Image

SRC = "Assets/Gemini/originaux/GRASS+.png"
PIECES = {   # nom : (x, y, largeur, hauteur) dans la planche
    "v_gp_fleur_1": (1, 196, 12, 10), "v_gp_fleur_2": (17, 196, 12, 10), "v_gp_fleur_3": (33, 196, 12, 10), "v_gp_fleur_4": (49, 196, 12, 10),
    "v_gp_cloche_1": (81, 193, 6, 7), "v_gp_cloche_2": (85, 200, 6, 7), "v_gp_cloche_3": (89, 194, 6, 7),
    "v_gp_buisson_fleuri": (96, 192, 16, 16),
    "v_gp_brindille_1": (115, 192, 12, 16), "v_gp_brindille_2": (129, 192, 14, 16), "v_gp_brindille_3": (145, 194, 15, 13),
    "v_gp_pierre_1": (0, 216, 15, 8), "v_gp_pierre_2": (16, 214, 16, 10),
    "v_gp_roche_1": (32, 209, 15, 15), "v_gp_roche_2": (66, 209, 12, 15), "v_gp_roche_3": (80, 210, 16, 14),
}

if __name__ == "__main__":
    pl = Image.open(SRC).convert("RGBA")
    for nom, (x, y, w, h) in PIECES.items():
        sp = pl.crop((x, y, x + w, y + h))
        sp.resize((w * 3, h * 3), Image.NEAREST).save(f"Assets/HD/{nom}.png")
    print(len(PIECES), "décors écrits")
