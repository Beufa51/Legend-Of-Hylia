"""Outil de développement : fabrique les listes d'étapes de l'AIDE GUIDÉE des salles (voir Scripts/aide_guidee.gd pour le vocabulaire).
Les générateurs d'ailes (generer_monde.py, generer_aile_droite.py) l'importent : `aide(...)` renvoie la valeur de l'export `aide_etapes` de la salle."""
import os, re, sys
sys.path.insert(0, os.path.dirname(__file__))


def aide(*lignes):
    """PackedStringArray prêt à écrire dans un .tscn."""
    plat = []
    for l in lignes:
        plat.extend(l if isinstance(l, (list, tuple)) else [l])
    return 'PackedStringArray(' + ', '.join('"%s"' % l for l in plat) + ')'


def serpentin(x0, x1, y0, y1, depart_en_bas=True):
    """Tracé d'un seul trait qui couvre un rectangle de dalles colonne par colonne (premier pas = coin bas-gauche, puis on monte, on décale, on descend...)."""
    cases, monte = [], depart_en_bas
    for x in range(x0, x1 + 1):
        ys = range(y1, y0 - 1, -1) if monte else range(y0, y1 + 1)
        cases.extend((x, y) for y in ys)
        monte = not monte
    return cases


def trait_unique(champ, poteaux, depart):
    """Tracé hamiltonien (chaque dalle une seule fois) d'un champ rectangulaire (x0, x1, y0, y1) sans les cases `poteaux`, en partant de `depart`."""
    x0, x1, y0, y1 = champ
    cases = {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)} - set(poteaux)
    sys.setrecursionlimit(10000)
    def explorer(chemin, vus):
        if len(chemin) == len(cases):
            return chemin
        x, y = chemin[-1]
        for d in ((1, 0), (0, -1), (-1, 0), (0, 1)):
            n = (x + d[0], y + d[1])
            if n in cases and n not in vus:
                vus.add(n)
                r = explorer(chemin + [n], vus)
                if r: return r
                vus.discard(n)
        return None
    return explorer([depart], {depart})


def ligne_dalles(cases):
    return 'dalles ' + ' '.join('%d,%d' % c for c in cases)


def etapes_pivot(plan_json):
    """Une étape par bascule de la solution (Outils/pivot_plans.json)."""
    px, py = plan_json['pivot']
    return ['pivot %d %d %d %d' % (px, py, d[0], d[1]) for d in plan_json['solution']]


def etapes_glace(nom, depart, buts, fichier='aile_droite.tscn'):
    """Étapes de la solution la plus courte d'une salle de glace (résolue par Outils/resoudre_glace.py depuis le plan écrit dans la scène)."""
    import resoudre_glace
    racine = os.path.join(os.path.dirname(__file__), '..')
    w = open(os.path.join(racine, 'Scenes', fichier), encoding='utf-8').read()
    bloc = w.split('name="%s"' % nom)[1]
    plan = re.findall(r'"([^"]+)"', re.search(r"layout = PackedStringArray\((.*?)\)\n", bloc).group(1))
    return resoudre_glace.etapes_aide(plan, depart, buts)


def chemin_sur(g, vues, debut, fin):
    """Plus court chemin de `debut` à `fin` hors des cases `vues` et des murs, réduit à ses coins (une ligne « aller x y » par coin)."""
    from collections import deque
    libre = lambda c: 0 <= c[1] < len(g) and 0 <= c[0] < len(g[0]) and g[c[1]][c[0]] in '.T'
    prec, file = {debut: None}, deque([debut])
    while file:
        c = file.popleft()
        if c == fin: break
        for d in ((0, -1), (1, 0), (-1, 0), (0, 1)):
            n = (c[0] + d[0], c[1] + d[1])
            if n not in prec and libre(n) and n not in vues:
                prec[n] = c
                file.append(n)
    if fin not in prec:
        return None
    chemin, c = [], fin
    while c is not None:
        chemin.append(c); c = prec[c]
    chemin.reverse()
    coins = []
    for i in range(1, len(chemin)):
        sens = (chemin[i][0] - chemin[i - 1][0], chemin[i][1] - chemin[i - 1][1])
        suivant = (chemin[i + 1][0] - chemin[i][0], chemin[i + 1][1] - chemin[i][1]) if i + 1 < len(chemin) else None
        if suivant != sens:
            coins.append(chemin[i])
    return ['aller %d %d' % c for c in coins]
