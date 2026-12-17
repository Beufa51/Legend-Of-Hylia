"""Outil de test : vérifie que les étapes de l'AIDE GUIDÉE (export `aide_etapes`) de chaque salle correspondent au plan de la salle
(objet présent à la case visée, trajet des blocs libre, dalles listées existantes...). Usage : python3 Outils/verifier_aide.py (code de sortie 1 s'il y a un problème)."""
import os, re, sys
RACINE = os.path.join(os.path.dirname(__file__), "..")
DIRS = {'haut': (0, -1), 'bas': (0, 1), 'gauche': (-1, 0), 'droite': (1, 0)}
FRAPPABLES = set("KJQhCMNlLxUj!Y123456789") | {'S'}   # objets que la lance touche
MARCHABLE = set(".TPFXVouzipeyqwh")                    # (approximation : sol, marques, plots, dalles, glace...)
erreurs = 0


def err(salle, ligne, msg):
    global erreurs
    erreurs += 1
    print("  !! %s : « %s » : %s" % (salle, ligne, msg))


def lire(fichier):
    texte = open(os.path.join(RACINE, "Scenes", fichier), encoding="utf-8").read()
    for bloc in re.split(r'\n\[node name="', texte)[1:]:
        nom = bloc.split('"', 1)[0]
        m = re.search(r"aide_etapes = PackedStringArray\((.*?)\)\n", bloc)
        lay = re.search(r"layout = PackedStringArray\((.*?)\)\n", bloc)
        if m and lay:
            yield nom, re.findall(r'"([^"]*)"', m.group(1)), re.findall(r'"([^"]+)"', lay.group(1))


def verifier(fichier):
    n = 0
    for nom, etapes, plan in lire(fichier):
        n += 1
        def lettre(x, y):
            return plan[y][x] if 0 <= y < len(plan) and 0 <= x < len(plan[y]) else '#'
        for e in etapes:
            mots = e.split()
            v = mots[0]
            try:
                if v in ("frapper", "allumer", "bruler"):
                    x, y = int(mots[1]), int(mots[2])
                    l = lettre(x, y)
                    attendu = {"allumer": "L", "bruler": "x"}.get(v)
                    if attendu and l != attendu: err(nom, e, "la case contient %r, pas %r" % (l, attendu))
                    if v == "frapper" and l not in FRAPPABLES: err(nom, e, "rien à frapper en %r" % l)
                    if len(mots) > 3:
                        dx, dy = DIRS[mots[3]]
                        if lettre(x + dx, y + dy) not in MARCHABLE: err(nom, e, "on ne peut pas se tenir de ce côté")
                elif v in ("aller", "aller!"):
                    x, y = int(mots[1]), int(mots[2])
                    if lettre(x, y) == '#': err(nom, e, "la case est un mur")
                elif v == "pousser":
                    x, y, d, k = int(mots[1]), int(mots[2]), DIRS[mots[3]], int(mots[4])
                    if lettre(x, y) != 'X' and not mots[0] == 'pousser': err(nom, e, "pas de bloc")
                    for i in range(1, k + 1):
                        c = lettre(x + d[0] * i, y + d[1] * i)
                        if c not in MARCHABLE: err(nom, e, "la case %d du trajet contient %r" % (i, c))
                    if lettre(x - d[0], y - d[1]) not in MARCHABLE and lettre(x, y) == 'X': err(nom, e, "personne ne peut se placer derrière le bloc")
                elif v == "miroir":
                    x, y = int(mots[1]), int(mots[2])
                    if lettre(x, y) not in "MN": err(nom, e, "pas de miroir")
                elif v == "pivot":
                    x, y = int(mots[1]), int(mots[2])
                    if lettre(x, y) != '!': err(nom, e, "pas de pivot")
                elif v == "dalles":
                    for c in mots[1:]:
                        x, y = map(int, c.split(","))
                        if lettre(x, y) != 'z': err(nom, e, "pas de dalle en %s" % c)
                    pas = [tuple(map(int, c.split(","))) for c in mots[1:]]
                    for a, b in zip(pas, pas[1:]):
                        if abs(a[0] - b[0]) + abs(a[1] - b[1]) != 1: err(nom, e, "%s -> %s : pas voisines" % (a, b))
                elif v == "plot":
                    if lettre(int(mots[1]), int(mots[2])) not in "ou": err(nom, e, "pas de plot")
                elif v in ("chant", "melodie", "bloc_en", "attendre", "fin"):
                    pass
                else:
                    err(nom, e, "verbe inconnu")
            except Exception as exc:
                err(nom, e, "ligne illisible (%s)" % exc)
    return n


total = verifier("world.tscn") + verifier("aile_droite.tscn")
print("%d salles avec aide guidée" % total)
if "chant" in "".join(sys.argv): pass
sys.exit(1 if erreurs else 0)
