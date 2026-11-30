"""Fabrique Assets/HD/heros_mystic_hd.png : le héros du pack « Mystic Woods » (Game Endeavor, version gratuite : usage NON COMMERCIAL, pas de
redistribution) agrandi x4 par Scale2x (bords arrondis, sans flou). Pack d'origine : Assets/Heros/sprites/characters/player.png (cases de 48 px,
lignes 0-2 repos bas / droite / haut, 3-5 marche, 6-8 attaque, 9 mort ; 6 colonnes). Les lignes « gauche » sont fabriquées en retournant la droite.
Sortie : 6 colonnes x 13 lignes de cases de 192 px (lignes : voir LIGNES, même ordre dans player.gd::LIGNE_MYSTIC).
Aperçu : python3 Outils/preparer_mystic.py apercu.png"""
import sys
import numpy as np
from PIL import Image, ImageOps

SRC = "Assets/Heros/sprites/characters/player.png"
DST = "Assets/HD/heros_mystic_hd.png"
C, F = 48, 4


def scale2x(a):
    h, w = a.shape[:2]
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode="edge")
    P, A, D, Cc, B = a, p[0:h, 1:w + 1], p[2:h + 2, 1:w + 1], p[1:h + 1, 0:w], p[1:h + 1, 2:w + 2]
    eq = lambda x, y: (x == y).all(-1)
    diff = ~eq(Cc, B) & ~eq(A, D)
    s = np.zeros((h * 2, w * 2, a.shape[2]), a.dtype)
    s[0::2, 0::2] = np.where((eq(Cc, A) & diff)[..., None], A, P)
    s[0::2, 1::2] = np.where((eq(A, B) & diff)[..., None], B, P)
    s[1::2, 0::2] = np.where((eq(Cc, D) & diff)[..., None], Cc, P)
    s[1::2, 1::2] = np.where((eq(B, D) & diff)[..., None], D, P)
    return s


im = Image.open(SRC).convert("RGBA")
# lignes d'origine 0..9 puis gauche : 10 = repos (retourné de 1), 11 = marche (de 4), 12 = attaque (de 7)
sources = list(range(10)) + [(1, True), (4, True), (7, True)]
sortie = Image.new("RGBA", (6 * C * F, 13 * C * F), (0, 0, 0, 0))
for ligne, src in enumerate(sources):
    miroir = isinstance(src, tuple)
    r = src[0] if miroir else src
    for c in range(6):
        case = im.crop((c * C, r * C, (c + 1) * C, (r + 1) * C))
        if case.getbbox() is None:
            continue
        if miroir:
            case = ImageOps.mirror(case)
        a = scale2x(scale2x(np.array(case)))
        sortie.paste(Image.fromarray(a, "RGBA"), (c * C * F, ligne * C * F))
sortie.save(DST, optimize=True)
print(DST, sortie.size)
if len(sys.argv) > 1:
    fond = Image.new("RGBA", sortie.size, (70, 110, 70, 255))
    fond.alpha_composite(sortie)
    fond.resize((sortie.width // 3, sortie.height // 3), Image.LANCZOS).save(sys.argv[1])
