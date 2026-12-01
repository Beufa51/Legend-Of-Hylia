"""AUDIT DES COLLISIONS (village) : pour chaque objet de exterieur.gd::OBJETS_G, compare la zone BLOQUANTE (emprise) à ce qu'on VOIT (pixels opaques de l'image).
Pour chaque case de l'emprise : part de pixels opaques (0 % = mur invisible ; 100 % = plein) ; et le débord de l'image hors emprise (là où le héros marche « dans » le dessin).
Usage : python3 Outils/audit_collisions.py [--planche sortie.png]   (code de sortie 1 s'il y a des incohérences)"""
import os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image, ImageDraw
import numpy as np
from apercu_village import img

RACINE = os.path.join(os.path.dirname(__file__), "..")
SRC = open(os.path.join(RACINE, "Scripts", "exterieur.gd"), encoding="utf-8").read()
OBJ = {}
for m in re.finditer(r'"(.)": \["(\w+)", Vector2i\((\d+), (\d+)\), (true|false)', SRC):
    OBJ[m.group(1)] = (m.group(2).replace("tuile:", ""), int(m.group(3)), int(m.group(4)), m.group(5) == "true")
OBJ["Q"] = ("girouette_mat", 3, 3, True)
SEUIL = 40   # alpha au-dessus duquel un pixel « se voit »


def cases(nom, ew, eh):
    """Image posée comme le jeu (centrée sur l'emprise, alignée en bas) -> part opaque de chaque case de l'emprise, débord au-dessus et sur les côtés."""
    im = img(nom)
    a = np.array(im)[..., 3] > SEUIL
    px = round(ew * 16 / 2 - im.width / 2)
    py = eh * 16 - im.height
    part = np.zeros((eh, ew))
    for j in range(eh):
        for i in range(ew):
            x0, y0 = i * 16 - px, j * 16 - py
            bloc = a[max(y0, 0):max(y0 + 16, 0), max(x0, 0):max(x0 + 16, 0)]
            part[j, i] = bloc.sum() / 256.0
    haut = max(0, -py)   # hauteur d'image qui dépasse AU-DESSUS de l'emprise
    return part, haut, im.size


def main():
    problemes = 0
    lignes = []
    for c, (nom, ew, eh, bloque) in sorted(OBJ.items(), key=lambda t: t[1][0]):
        if not bloque or ew * eh > 100:    # façades géantes : exclues (bâtiments)
            continue
        try:
            part, haut, taille = cases(nom, ew, eh)
        except FileNotFoundError:
            continue
        vides = [(i, j) for j in range(eh) for i in range(ew) if part[j, i] < 0.08]
        remplis = int((part >= 0.08).sum())
        # image dessinée au-dessus de l'emprise : le héros passe devant / derrière ; ici on signale l'emprise TROP GRANDE
        etiquette = ""
        if vides and len(vides) >= (ew * eh) * 0.34:
            etiquette = "EMPRISE TROP GRANDE : %d case(s) sur %d bloquent sans rien montrer" % (len(vides), ew * eh)
        elif haut >= 24 and eh == 1 and ew == 1 and nom not in ("v_banniere",):
            etiquette = "image haute (%d px) sur 1 case : le haut se traverse" % haut
        lignes.append((c, nom, (ew, eh), taille, remplis, etiquette, part))
    for c, nom, e, taille, remplis, et, part in lignes:
        marque = "!!" if et else "  "
        if et:
            problemes += 1
        print("%s %s %-24s emprise %dx%d image %dx%d  cases visibles %d/%d  %s" % (marque, c, nom, e[0], e[1], taille[0], taille[1], remplis, e[0] * e[1], et))
    if "--planche" in sys.argv:
        sortie = sys.argv[sys.argv.index("--planche") + 1]
        cell = 16
        pl = Image.new("RGBA", (1500, 40 + 90 * ((len(lignes) + 7) // 8)), (40, 60, 40, 255))
        for k, (c, nom, e, taille, remplis, et, part) in enumerate(lignes):
            ox, oy = 20 + (k % 8) * 180, 20 + (k // 8) * 90
            im = img(nom)
            px, py = ox + round(e[0] * 16 / 2 - im.width / 2), oy + e[1] * 16 - im.height + 40
            pl.alpha_composite(im, (px, py))
            d = ImageDraw.Draw(pl)
            for j in range(e[1]):
                for i in range(e[0]):
                    d.rectangle((ox + i * 16, oy + 40 + j * 16, ox + i * 16 + 15, oy + 40 + j * 16 + 15), outline=(255, 0, 0, 255) if part[j, i] < 0.08 else (255, 255, 0, 255))
            d.text((ox, oy + 40 + e[1] * 16 + 2), "%s %s" % (c, nom[2:14]), fill=(255, 255, 255, 255))
        pl.save(sortie)
    print("\n%d objet(s) à revoir" % problemes)
    sys.exit(1 if problemes else 0)


main()
