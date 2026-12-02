#!/usr/bin/env python3
"""VUES DE CÔTÉ ET DE DOS des meubles (planche Gemini Gemini_Generated_Image_whdvbowhdvbowhdv.jpg : 10 rangées x 3 colonnes = face, dos, côté).
À lancer APRÈS traiter_salon_cosy.py. Écrit dans Assets/HD/ pour les meubles dont la face existe déjà :
  v_<id>_r2.png (de dos), v_<id>_r1.png (de côté : le meuble regarde vers la gauche), v_<id>_r3.png (le même, retourné : il regarde vers la droite).
L'échelle de chaque vue = celle de la face existante (même hauteur que la face de la planche). Les trous de magenta à l'intérieur d'un meuble
(dessus de table, coussin) sont rebouchés avec la couleur qui les entoure. Aperçu : Outils/apercus/vues_meubles.png"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(RACINE, "Assets/Gemini/originaux/Gemini_Generated_Image_whdvbowhdvbowhdv.jpg")
HD = os.path.join(RACINE, "Assets/HD")
# rangée de la planche (de haut en bas) -> id du décor. Les autres rangées (lit, armoire, table, banc) n'ont pas le même dessin que nos meubles : non utilisées.
SANS_DOS = ["fauteuil_osier"]   # le dos dessiné par Gemini n'a pas les proportions du fauteuil : on ne l'utilise pas
RANGEES = ["canape", "fauteuil_osier", "table_basse", "bibliotheque", "poele", "commode_telephone"]


def fond(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    return (r > 150) & (b > 150) & (g < 130)


def boucher_trous(rgb, al):
    """Les pixels de magenta ENTOURÉS par le meuble prennent la couleur du bois (médiane des pixels clairs et non roses du meuble)."""
    mag = fond(rgb)
    ext = ndi.label(mag)[0]
    bord = set(ext[0, :]) | set(ext[-1, :]) | set(ext[:, 0]) | set(ext[:, -1])
    bord.discard(0)
    trous = mag & ~np.isin(ext, list(bord))
    if trous.any():
        lum = rgb @ np.array([0.299, 0.587, 0.114])
        rose = (rgb[..., 0] > rgb[..., 1] + 30) & (rgb[..., 2] > rgb[..., 1] + 10)
        bois = ~mag & ~rose & (lum > 80) & ~trous
        couleur = np.median(rgb[bois], axis=0) if bois.any() else np.array([150.0, 100.0, 60.0])
        large = ndi.binary_dilation(trous, iterations=3) & ~(lum < 70)   # (le liseré rose autour du trou aussi, sans toucher aux contours sombres)
        rgb[large] = couleur
        al = al | large
    return rgb, al


def decouper(src, boite):
    x0, y0, x1, y1 = boite
    rgb = src[y0:y1, x0:x1].astype(float).copy()
    exterieur = fond(rgb)
    ext, _ = ndi.label(exterieur)
    bord = set(ext[0, :]) | set(ext[-1, :]) | set(ext[:, 0]) | set(ext[:, -1])
    bord.discard(0)
    al = ~np.isin(ext, list(bord))          # tout ce qui n'est pas le fond relié aux bords
    rgb, al = boucher_trous(rgb, al)
    # le magenta qui bave sur les contours : remplacé par la couleur voisine
    rose = (rgb[..., 0] > rgb[..., 1] + 45) & (rgb[..., 2] > rgb[..., 1] + 45) & ~ndi.binary_erosion(al, iterations=3)
    if rose.any():
        _, (iy, ix) = ndi.distance_transform_edt(rose | ~al, return_indices=True)
        rgb[rose] = rgb[iy[rose], ix[rose]]
    a = ndi.gaussian_filter(al.astype(float), 0.7)
    im = Image.fromarray(np.dstack([rgb, a * 255]).clip(0, 255).astype(np.uint8), "RGBA")
    return im.crop(im.getbbox())


# NOUVEAUX MEUBLES (lit, armoire, table, banc) : la face ET les vues viennent de la planche (autre dessin que les anciens meubles, qui restent
# dans les pièces à meubles fixes). Rangée de la planche -> (image du catalogue, largeur de la face en px du jeu, vues à écrire).
NOUVEAUX = {6: ("v_lit_cosy", 32, ("r1", "r2", "r3")), 7: ("v_armoire_cosy", 32, ("r1", "r2", "r3")), 8: ("v_table_cosy", 48, ()), 9: ("v_banc_cosy", 32, ())}


def nouveaux(src, rangees, apercu):
    x_ap, y_ap = 10, 440
    for r, (image, largeur, vues) in NOUVEAUX.items():
        ligne = rangees[r]
        face = decouper(src, ligne[0])
        k = largeur * 3 / face.size[0]
        sortie = {"": face}
        if vues:
            sortie["_r2"] = decouper(src, ligne[1])
            sortie["_r1"] = decouper(src, ligne[2])
            sortie["_r3"] = sortie["_r1"].transpose(Image.FLIP_LEFT_RIGHT)
        for suffixe, im in sortie.items():
            if suffixe.lstrip("_") not in vues and suffixe != "":
                continue
            im = im.resize((max(1, round(im.size[0] * k)), max(1, round(im.size[1] * k))), Image.LANCZOS)
            im.save(os.path.join(HD, image + suffixe + ".png"))
            print(image + suffixe, "jeu", round(im.size[0] / 3, 1), "x", round(im.size[1] / 3, 1))
            if x_ap + im.size[0] < 1490:
                apercu.paste(im, (x_ap, y_ap), im)
                x_ap += im.size[0] + 14


def main():
    src = np.array(Image.open(SOURCE).convert("RGB"))
    h, w, _ = src.shape
    masque = ndi.binary_dilation(ndi.binary_opening(~fond(src), iterations=2), iterations=10)
    lab, n = ndi.label(masque)
    boites = []
    for s in ndi.find_objects(lab):
        y, x = s
        if (y.stop - y.start) * (x.stop - x.start) > 6000:
            boites.append((x.start, y.start, x.stop, y.stop))
    # regrouper en rangées (même hauteur de centre) puis trier par x
    boites.sort(key=lambda b: (b[1] + b[3]) / 2)
    rangees, courante = [], []
    for b in boites:
        if courante and abs((b[1] + b[3]) / 2 - (courante[0][1] + courante[0][3]) / 2) > 120:
            rangees.append(sorted(courante)); courante = []
        courante.append(b)
    if courante:
        rangees.append(sorted(courante))
    print(len(rangees), "rangées détectées :", [len(r) for r in rangees])
    apercu = Image.new("RGB", (1500, 760), (60, 50, 70))   # (les 6 premières rangées en haut, les nouveaux meubles en bas)
    y_ap = 10
    for ident, ligne in zip(RANGEES, rangees):
        if len(ligne) != 3:
            print("rangée inattendue pour", ident, len(ligne)); continue
        face_sheet = decouper(src, ligne[0])
        existante = Image.open(os.path.join(HD, f"v_{ident}.png"))
        k = existante.size[1] / face_sheet.size[1]    # côtés : même échelle que la face (même hauteur)
        vues = {"r2": decouper(src, ligne[1]), "r1": decouper(src, ligne[2])}
        k_dos = existante.size[0] / vues["r2"].size[0]   # dos : même largeur que la face existante (Gemini ne garde pas les proportions)
        k_dos = min(k_dos, existante.size[1] * 1.1 / vues["r2"].size[1])
        vues["r3"] = vues["r1"].transpose(Image.FLIP_LEFT_RIGHT)
        x_ap = 10
        for nom in ("r1", "r2", "r3"):
            if nom == "r2" and ident in SANS_DOS:
                continue
            im = vues[nom]
            kk = k_dos if nom == "r2" else k
            im = im.resize((max(1, round(im.size[0] * kk)), max(1, round(im.size[1] * kk))), Image.LANCZOS)
            im.save(os.path.join(HD, f"v_{ident}_{nom}.png"))
            print(ident, nom, "jeu", round(im.size[0] / 3, 1), "x", round(im.size[1] / 3, 1))
            if x_ap + im.size[0] < 1490 and y_ap + im.size[1] < 750:
                apercu.paste(im, (x_ap, y_ap), im)
                x_ap += im.size[0] + 14
        y_ap += max(existante.size[1], 40) + 10
    nouveaux(src, rangees, apercu)
    apercu.save(os.path.join(RACINE, "Outils/apercus/vues_meubles.png"))


if __name__ == "__main__":
    main()
