#!/usr/bin/env python3
"""Fabrique les planches HD du SAGE (sorcier violet, `Assets/Heros/sources/sage_sorcier.png`, 6 colonnes x 16 lignes de 32 px) :
rangées bas / haut / côté (ligne 0 / 4 / 6 de la source, le côté est retourné pour regarder à droite), x3 sans lissage.
-> Assets/HD/pnj_Sage.png (4 poses), pnj_Sage_repos.png et pnj_Sage_marche.png (6 images x 3 rangées de 96 px)."""
from PIL import Image
src = Image.open('Assets/Heros/sources/sage_sorcier.png').convert('RGBA')
def case(l, c, flip=False):
    t = src.crop((c * 32, l * 32, c * 32 + 32, l * 32 + 32))
    if flip: t = t.transpose(Image.FLIP_LEFT_RIGHT)
    return t.resize((96, 96), Image.NEAREST)
LIGNES = [(0, False), (4, False), (6, True)]
planche = Image.new('RGBA', (6 * 96, 3 * 96))
for r, (l, f) in enumerate(LIGNES):
    for c in range(6): planche.paste(case(l, 0, f), (c * 96, r * 96))   # même image : le sage ne marche pas sur place
planche.save('Assets/HD/pnj_Sage_repos.png'); planche.save('Assets/HD/pnj_Sage_marche.png')
poses = Image.new('RGBA', (4 * 96, 96))
for i, (l, f) in enumerate([(0, False), (4, False), (6, False), (6, True)]): poses.paste(case(l, 0, f), (i * 96, 0))
poses.save('Assets/HD/pnj_Sage.png')
