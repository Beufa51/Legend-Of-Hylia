"""Vérifie la plume 2b (« les palissades ») : temps de trajet du feu (lance enflammée 4 s, marche 8,75 cases/s, + 0,35 s de coup).
Usage : python3 Outils/verifier_barricades.py   (lit Scenes/world.tscn, salle Plume2b)"""
import os, re
from collections import deque
FEU, VIT = 4.0, 8.75
w = open(os.path.join(os.path.dirname(__file__), "..", "Scenes", "world.tscn"), encoding="utf-8").read()
bloc = w.split('name="Plume2b"')[1]
plan = re.findall(r'"([^"]+)"', re.search(r"layout = PackedStringArray\((.*?)\)", bloc).group(1))
H, W = len(plan), len(plan[0])
at = lambda c: [(x, y) for y in range(H) for x in range(W) if plan[y][x] == c]
foyer, braseros, pal = at('l')[0], at('L'), set(at('x'))
def groupes():
    res, vus = [], set()
    for c in sorted(pal):
        if c in vus: continue
        g, f = {c}, [c]
        while f:
            a = f.pop()
            for d in ((1,0),(-1,0),(0,1),(0,-1)):
                n = (a[0]+d[0], a[1]+d[1])
                if n in pal and n not in g: g.add(n); f.append(n)
        vus |= g; res.append(g)
    return res
def temps(src, but, brules):
    """Secondes de marche du feu d'une case voisine de src jusqu'à une case voisine de but (eau et palissades debout : impossible)."""
    def marchable(c):
        x, y = c
        if not (0 <= x < W and 0 <= y < H): return False
        return c in brules or plan[y][x] in '.T'
    voisins = lambda c: [(c[0]+d[0], c[1]+d[1]) for d in ((1,0),(-1,0),(0,1),(0,-1))]
    dep = [n for n in voisins(src) if marchable(n)]
    buts = {n for n in voisins(but) if marchable(n)}
    vus = {d: 0 for d in dep}; f = deque(dep)
    while f:
        c = f.popleft()
        if c in buts: return vus[c] / VIT + 0.35
        for n in voisins(c):
            if n not in vus and marchable(n): vus[n] = vus[c] + 1; f.append(n)
    return None
G = groupes()
print("groupes de palissades :", [sorted(g) for g in G])
pa = next(g for g in G if min(g)[0] < 10); pb = next(g for g in G if min(g)[0] > 10)
l1 = min(braseros); l2 = max(braseros)
etapes = [("foyer -> palissade gauche", temps(foyer, next(iter(pa)), set())),
          ("foyer (palissade gauche brulee) -> brasero gauche", temps(foyer, l1, pa)),
          ("brasero gauche (relais) -> palissade droite", temps(l1, next(iter(pb)), pa)),
          ("brasero gauche (relais) -> brasero droit", temps(l1, l2, pa | pb)),
          ("foyer SANS relais -> brasero droit (tout brule)", temps(foyer, l2, pa | pb)),
          ("foyer -> brasero droit AVANT d'avoir brule la palissade droite", temps(foyer, l2, pa))]
ok = True
for nom, t in etapes:
    bon = t is not None and t <= FEU
    print(("OK  " if bon else "--  ") + nom + " : " + ("inatteignable" if t is None else "%.1f s" % t))
    if not nom.endswith("AVANT d'avoir brule la palissade droite") and not nom.startswith("foyer SANS") and not bon: ok = False
if etapes[-1][1] is not None and etapes[-1][1] <= FEU: ok = False; print("!! le brasero droit est atteignable sans brûler la palissade droite")
print("RÉSOLUBLE" if ok else "PROBLÈME"); raise SystemExit(0 if ok else 1)
