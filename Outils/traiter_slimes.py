"""Slimes (pack Craftpix, dossier ennemies/Slime1..3, fichiers .aseprite seulement) -> Assets/Ennemis/slime_1..3.png
au format de Scripts/ennemi.gd : 4 colonnes = directions (bas, haut, gauche, droite), cases de 64 px, 14 lignes :
0-3 marche, 4-7 attaque, 8-9 touché, 10-13 mort. Lit le format .aseprite directement (calques visibles, cels compressés).
Licence Craftpix : pas de redistribution des fichiers seuls (dépôt privé)."""
import os
import struct
import zlib
from PIL import Image

RACINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(RACINE, "ennemies")
SORTIE = os.path.join(RACINE, "Assets", "Ennemis")
CASE = 64
VUES = {"bas": "front", "haut": "back", "gauche": "left", "droite": "right"}


def lire_aseprite(chemin):
    """Liste des images (RGBA) d'un fichier .aseprite en 32 bits."""
    d = open(chemin, "rb").read()
    _, _, n_images, w, h, prof = struct.unpack_from("<IHHHHH", d, 0)
    assert prof == 32, "seul le 32 bits est géré"
    pos = 128
    calques = []          # visibilité de chaque calque
    images = []
    cels_prec = []
    for _ in range(n_images):
        taille, magie, vieux, _duree = struct.unpack_from("<IHHH", d, pos)
        nouveaux = struct.unpack_from("<I", d, pos + 12)[0]
        n = nouveaux or vieux
        p = pos + 16
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        cels = {}
        for _ in range(n):
            t_chunk, genre = struct.unpack_from("<IH", d, p)
            c = p + 6
            if genre == 0x2004:     # calque
                drapeaux = struct.unpack_from("<H", d, c)[0]
                calques.append(bool(drapeaux & 1))
            elif genre == 0x2005:   # cel
                calque, x, y, opac, typ = struct.unpack_from("<HhhBH", d, c)
                q = c + 16
                if typ in (0, 2):
                    cw, ch = struct.unpack_from("<HH", d, q)
                    brut = d[q + 4:p + t_chunk]
                    if typ == 2:
                        brut = zlib.decompress(brut)
                    cels[calque] = (x, y, Image.frombytes("RGBA", (cw, ch), brut[:cw * ch * 4]))
                elif typ == 1:      # cel lié à une image précédente
                    lien = struct.unpack_from("<H", d, q)[0]
                    if lien < len(cels_prec) and calque in cels_prec[lien]:
                        cels[calque] = cels_prec[lien][calque]
            p += t_chunk
        for calque in sorted(cels):
            if calque < len(calques) and not calques[calque]:
                continue
            x, y, im = cels[calque]
            img.alpha_composite(im, (x, y))
        cels_prec.append(cels)
        images.append(img)
        pos += taille
    return images


def anim(n, action, vue):
    return lire_aseprite(os.path.join(SRC, "Slime%d" % n, action, "Slime%d_%s_%s.aseprite" % (n, action, vue)))


def choisir(images, k):
    """k images réparties sur toute l'animation."""
    return [images[round(i * (len(images) - 1) / max(1, k - 1))] for i in range(k)] if len(images) >= k else (images * k)[:k]


def main():
    os.makedirs(SORTIE, exist_ok=True)
    for n in (1, 2, 3):
        sortie = Image.new("RGBA", (4 * CASE, 14 * CASE), (0, 0, 0, 0))
        for col, direction in enumerate(["bas", "haut", "gauche", "droite"]):
            v = VUES[direction]
            touche = anim(n, "Hurt", v)
            mort = anim(n, "Death", v)
            # (les images 1-3 du « touché » et 2-4 de la mort sont un éclat ROUGE : écartées)
            lignes = (choisir(anim(n, "Walk", v), 4) + choisir(anim(n, "Attack", v), 4)
                      + [touche[0], touche[-1]] + [mort[i] for i in (1, 5, 7, 9) if i < len(mort)])
            for r, im in enumerate(lignes):
                sortie.alpha_composite(im.resize((CASE, CASE), Image.NEAREST) if im.size != (CASE, CASE) else im, (col * CASE, r * CASE))
        sortie.save(os.path.join(SORTIE, "slime_%d.png" % n))
        print("slime_%d.png" % n, sortie.size)


if __name__ == "__main__":
    main()
