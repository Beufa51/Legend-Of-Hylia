"""Héros d'essai « Rogue » (Tiny Questers, Bobddadoo : usage commercial autorisé, crédit apprécié) -> Assets/HD/heros_rogue_hd.png.
Source : Assets/Heros/animations/<anim>/<direction>/frame_NNN.png (256 px, 8 directions) + Assets/Heros/Update/Animations/hit.
Sortie : cases de 128 px (réduction de moitié, Lanczos), 13 lignes dans l'ordre de player.gd::LIGNE_ROGUE, colonnes = images.
Lancer : python3 Outils/preparer_rogue.py"""
import glob, os
from PIL import Image

RACINE = os.path.join(os.path.dirname(__file__), "..", "Assets", "Heros")
CASE = 128
LIGNES = [("repos_bas", "idle", "south"), ("repos_droite", "idle", "east"), ("repos_haut", "idle", "north"),
          ("marche_bas", "walk", "south"), ("marche_droite", "walk", "east"), ("marche_haut", "walk", "north"),
          ("attaque_bas", "dagger-slash", "south"), ("attaque_droite", "dagger-slash", "east"), ("attaque_haut", "dagger-slash", "north"),
          ("touche", "hit", "south"),
          ("repos_gauche", "idle", "west"), ("marche_gauche", "walk", "west"), ("attaque_gauche", "dagger-slash", "west")]


def images(anim, d):
    base = "Update/Animations/hit" if anim == "hit" else f"animations/{anim}"
    return sorted(glob.glob(os.path.join(RACINE, base, d, "frame_*.png")))


def main():
    lignes = [(n, images(a, d)) for n, a, d in LIGNES]
    L = max(len(f) for _, f in lignes)
    planche = Image.new("RGBA", (L * CASE, len(lignes) * CASE), (0, 0, 0, 0))
    for r, (n, fichiers) in enumerate(lignes):
        print(n, len(fichiers))
        for c, f in enumerate(fichiers):
            im = Image.open(f).convert("RGBA")
            a = im.split()[3]
            im.putalpha(a)
            planche.paste(im.resize((CASE, CASE), Image.LANCZOS), (c * CASE, r * CASE))
    sortie = os.path.join(RACINE, "..", "HD", "heros_rogue_hd.png")
    planche.save(sortie)
    print(sortie, planche.size)


if __name__ == "__main__":
    main()
