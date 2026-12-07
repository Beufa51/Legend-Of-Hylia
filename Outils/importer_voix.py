#!/usr/bin/env python3
"""Importe des voix enregistrées à la main (ex. ElevenLabs Voice Changer).
1) python3 Outils/importer_voix.py liste Maman   -> écrit Voix/liste_Maman.md (lignes numérotées à lire)
2) Déposer les mp3 dans Voix/enregistrements/ nommés Maman_01.mp3, Maman_02.mp3...
3) python3 Outils/importer_voix.py importer Maman -> copie vers Assets/Voix/<Nom>_<md5>.mp3 (remplace l'existant)."""
import os, shutil, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from generer_voix import RACINE, lignes_de, nom_fichier

DOSSIER = os.path.join(RACINE, "Voix")
ENREG = os.path.join(DOSSIER, "enregistrements")

def main():
    if len(sys.argv) < 3 or sys.argv[1] not in ("liste", "importer"):
        sys.exit(__doc__)
    cmd, nom = sys.argv[1], sys.argv[2]
    lignes = lignes_de(nom)
    os.makedirs(ENREG, exist_ok=True)
    if cmd == "liste":
        out = ["# %s : %d répliques à enregistrer\n" % (nom, len(lignes)),
               "Fichiers à produire : `%s_01.mp3`, `%s_02.mp3`... dans `Voix/enregistrements/`.\n" % (nom, nom)]
        for i, l in enumerate(lignes, 1):
            out.append("%02d. %s" % (i, l))
        open(os.path.join(DOSSIER, "liste_%s.md" % nom), "w", encoding="utf-8").write("\n".join(out) + "\n")
        print("\n".join(out))
        return
    n = 0
    for i, l in enumerate(lignes, 1):
        src = os.path.join(ENREG, "%s_%02d.mp3" % (nom, i))
        if os.path.exists(src):
            shutil.copy(src, os.path.join(RACINE, "Assets", "Voix", nom_fichier(nom, l)))
            n += 1
            print("OK  %02d" % i, l)
        else:
            print("--  %02d manquant" % i)
    print(n, "/", len(lignes), "importés")

main()
