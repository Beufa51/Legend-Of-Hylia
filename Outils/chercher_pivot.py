"""Outil de développement : cherche les 5 salles « qui pivotent » (plume D5 de l'aile droite) et écrit Outils/pivot_plans.json.
Usage : python3 Outils/chercher_pivot.py [graine]      (relancer pour d'autres plans ; generer_aile_droite.py lit le json)
Règles simulées (voir Room.pivoter) : le héros frappe le pivot depuis une case voisine ; tous les blocs glissent à l'opposé
(le plus avancé d'abord) jusqu'à un obstacle (mur, pilier, bloc, pivot, héros) ; un trou arrête le bloc, qui le comble.
But : toutes les marques P couvertes ET tous les trous q comblés ; la sortie (12,2) doit rester atteignable.
"""
import json, os, random, sys
from collections import deque

W, H = 25, 14
X0, X1, Y0, Y1 = 2, 22, 2, 11          # zone de jeu (cases de sol)
DEPART = (12, 11)
SORTIE = (12, 2)
BORNE = (2, 2)   # la borne de remise à zéro : dans le COIN haut-gauche de l'aire de jeu (solide : les blocs la contournent)
DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1)]


def resoudre(pivot, murs, blocs, marques, trous, limite=14, sans_astuce=False):
    """BFS : retourne le plus petit nombre de bascules (ou None) et la liste des (voisin, direction)."""
    murs = set(murs); marques = set(marques)

    def libre_joueur(c, blocs_, remplis):
        x, y = c
        if not (X0 <= x <= X1 and Y0 <= y <= Y1): return False
        if c in murs or c == pivot or c in blocs_: return False
        if c in trous and c not in remplis: return False
        return True

    def region(depart, blocs_, remplis):
        vu = {depart}; file = deque([depart])
        while file:
            c = file.popleft()
            for d in DIRS:
                n = (c[0] + d[0], c[1] + d[1])
                if n not in vu and libre_joueur(n, blocs_, remplis):
                    vu.add(n); file.append(n)
        return vu

    def but(blocs_, remplis):
        return all(m in blocs_ for m in marques) and len(remplis) == len(trous)

    debut = (frozenset(blocs), frozenset(), DEPART)
    vus = {}
    file = deque([(debut, [])])
    reg0 = region(DEPART, debut[0], debut[1])
    vus[(debut[0], debut[1], min(reg0))] = True
    while file:
        (bl, rem, jou), chemin = file.popleft()
        reg = region(jou, bl, rem)
        if but(bl, rem):
            if SORTIE in reg: return len(chemin), chemin
            continue
        if len(chemin) >= limite: continue
        for d in DIRS:
            n = (pivot[0] - d[0], pivot[1] - d[1])   # voisin d'où l'on frappe : le bloc glisse dans la direction d
            if n not in reg: continue
            nb = set(bl); nrem = set(rem)
            ordre = sorted(bl, key=lambda b: -(b[0] * d[0] + b[1] * d[1]))
            for b in ordre:
                c = b; nb.discard(b)
                tombe = False
                while True:
                    s = (c[0] + d[0], c[1] + d[1])
                    if not (X0 <= s[0] <= X1 and Y0 <= s[1] <= Y1): break
                    if s in murs or s == pivot or s in nb or s == n: break
                    if s in trous and s not in nrem:
                        nrem.add(s); tombe = True; break
                    c = s
                if not tombe: nb.add(c)
            if sans_astuce:
                # on refuse les bascules où le CORPS du héros arrête un bloc (astuce peu lisible pour le joueur)
                sb, sr = glisser(bl, d, (-9, -9), pivot, murs, trous, rem)
                if sb != nb or sr != nrem: continue
            etat = (frozenset(nb), frozenset(nrem), n)
            reg_n = region(n, etat[0], etat[1])
            cle = (etat[0], etat[1], min(reg_n))
            if cle in vus: continue
            vus[cle] = True
            file.append((etat, chemin + [(n, d)]))
    return None, None


def glisser(bl, d, n, pivot, murs, trous, rem):
    """Une bascule (même règle que le solveur) : retourne (blocs, trous remplis)."""
    nb = set(bl); nrem = set(rem)
    for b in sorted(bl, key=lambda b: -(b[0] * d[0] + b[1] * d[1])):
        c = b; nb.discard(b); tombe = False
        while True:
            s = (c[0] + d[0], c[1] + d[1])
            if not (X0 <= s[0] <= X1 and Y0 <= s[1] <= Y1): break
            if s in murs or s == pivot or s in nb or s == n: break
            if s in trous and s not in nrem:
                nrem.add(s); tombe = True; break
            c = s
        if not tombe: nb.add(c)
    return nb, nrem


def impasses(pl, limite=60000):
    """(nombre d'états atteignables, nombre d'états SANS ISSUE) : 0 sans issue = on ne peut jamais se coincer."""
    regler(pl['y0'])
    pivot=tuple(pl['pivot']); murs={tuple(x) for x in pl['piliers']} | {BORNE}; trous={tuple(x) for x in pl['trous']}
    marques={tuple(x) for x in pl['marques']}
    def region(dep,b,rem):
        vu={dep};f=deque([dep])
        while f:
            p=f.popleft()
            for d in DIRS:
                n=(p[0]+d[0],p[1]+d[1])
                if n in vu or not(X0<=n[0]<=X1 and Y0<=n[1]<=Y1) or n in murs or n==pivot or n in b: continue
                if n in trous and n not in rem: continue
                vu.add(n);f.append(n)
        return vu
    def key(s):
        return (s[0],s[1],min(region(s[2],s[0],s[1])))
    start=(frozenset(tuple(x) for x in pl['blocs']),frozenset(),(12,11))
    idx={key(start):0};etats=[start];succ=[[]];f=deque([0])
    while f:
        i=f.popleft();b,r,j=etats[i];reg=region(j,b,r)
        for d in DIRS:
            nn=(pivot[0]-d[0],pivot[1]-d[1])
            if nn not in reg: continue
            nb,nr=glisser(b,d,nn,pivot,murs,trous,r)
            st=(frozenset(nb),frozenset(nr),nn);k=key(st)
            if k not in idx:
                idx[k]=len(etats);etats.append(st);succ.append([]);f.append(idx[k])
                if len(etats)>limite: return None
            succ[i].append(idx[k])
    # gagnants
    gagn=[i for i,(b,r,j) in enumerate(etats) if all(m in b for m in marques) and len(r)==len(trous)]
    pred=[[] for _ in etats]
    for i,ss in enumerate(succ):
        for t in ss: pred[t].append(i)
    ok=set(gagn);f=deque(gagn)
    while f:
        t=f.popleft()
        for p in pred[t]:
            if p not in ok: ok.add(p);f.append(p)
    return len(etats),len(etats)-len(ok)


def tirer(rng, nb, nm, nt, npil):
    """Tire une salle SOLUBLE : on place pivot, piliers et blocs, on joue quelques bascules au hasard,
    puis on pose les marques là où des blocs se sont arrêtés et les trous là où d'autres se sont arrêtés."""
    cases = [(x, y) for x in range(X0, X1 + 1) for y in range(Y0, Y1 + 1)]
    interdit = {BORNE} | {(x, y) for x in range(10, 15) for y in (9, 10, 11)} | {(x, Y0) for x in range(11, 14)} | {(x, Y0 + 1) for x in range(11, 14)}
    cases = [c for c in cases if c not in interdit]
    rng.shuffle(cases)
    pivot = cases.pop()
    if not (4 <= pivot[0] <= 20 and Y0 + 1 <= pivot[1] <= 10): return None
    piliers = [cases.pop() for _ in range(npil)]
    depart = [cases.pop() for _ in range(nb)]
    bl = set(depart); murs = set(piliers) | {BORNE}
    for _ in range(rng.randint(3, 6)):
        d = rng.choice(DIRS)
        n = (pivot[0] - d[0], pivot[1] - d[1])
        if n in murs or n in bl or not (X0 <= n[0] <= X1 and Y0 <= n[1] <= Y1): continue
        bl, _r = glisser(bl, d, n, pivot, murs, set(), set())
    fin = list(bl)
    rng.shuffle(fin)
    if len(set(fin) & set(depart)) > 0 and nb > 1: return None
    marques = fin[:nm]
    trous = fin[nm:nm + nt]
    if len(marques) < nm or len(trous) < nt: return None
    cols = [t[0] for t in trous]
    if any(cols.count(c) >= 3 for c in cols): return None
    if set(marques) & set(depart) or set(trous) & set(depart): return None
    return pivot, piliers, depart, marques, trous


# Les 2 premières salles sont des LEÇONS dessinées à la main (1 puis 2 coups) ; la marque est dans un COIN : de n'importe où le bloc peut y revenir en 2 coups (jamais coincé) ;
# les 3 autres sont tirées au hasard, SANS l'astuce du corps du héros.
LECONS = [
    dict(y0=2, pivot=(4, 6), piliers=[], blocs=[(9, 2)], marques=[(22, 2)], trous=[]),
    dict(y0=2, pivot=(4, 6), piliers=[], blocs=[(9, 6)], marques=[(2, 11)], trous=[]),
]
NIVEAUX = [
    # (blocs, marques, trous, piliers, bascules mini, maxi)
    (2, 2, 0, 1, 3, 4),
    (2, 0, 2, 0, 3, 5),
    (3, 1, 2, 2, 6, 8),
]


def regler(y0):
    global Y0, SORTIE, BORNE
    Y0 = y0
    SORTIE = (12, y0)
    BORNE = (X0, y0)


def main():
    graine = int(sys.argv[1]) if len(sys.argv) > 1 else 7
    rng = random.Random(graine)
    plans = []
    for lc in LECONS:
        regler(lc['y0'])
        n, chemin = resoudre(lc['pivot'], lc['piliers'] + [BORNE], lc['blocs'], lc['marques'], lc['trous'], 6, True)
        assert n is not None, lc
        print("leçon : %d bascules" % n)
        plans.append(dict(lc, borne=list(BORNE), pivot=list(lc['pivot']), piliers=[list(c) for c in lc['piliers']], blocs=[list(c) for c in lc['blocs']],
                          marques=[list(c) for c in lc['marques']], trous=[], bascules=n, solution=[list(d) for _, d in chemin]))
    for i, (nb, nm, nt, npil, mini, maxi) in enumerate(NIVEAUX):
        regler(6 if i == 2 else 2)   # la dernière salle a l'alcôve du fragment en haut : on joue sur les rangées 6 à 11
        essais = 0
        while True:
            essais += 1
            t = tirer(rng, nb, nm, nt, npil)
            if t is None: continue
            pivot, piliers, blocs, marques, trous = t
            # un bloc déjà sur une marque / un trou plein de départ n'a pas d'intérêt : tirage sans recouvrement garanti
            n, chemin = resoudre(pivot, piliers + [BORNE], blocs, marques, trous, maxi, True)
            if n is None or n < mini: continue
            etats, sans_issue = impasses(dict(y0=Y0, pivot=pivot, piliers=piliers, blocs=blocs, marques=marques, trous=trous))
            if sans_issue > 0: continue   # on ne veut AUCUN état où le joueur serait coincé
            print("niveau %d : %d bascules après %d essais" % (i + 1, n, essais))
            plans.append(dict(y0=Y0, borne=list(BORNE), pivot=pivot, piliers=piliers, blocs=blocs, marques=marques, trous=trous, bascules=n,
                              solution=[list(d) for _, d in chemin]))
            break
    out = os.path.join(os.path.dirname(__file__), 'pivot_plans.json')
    json.dump(plans, open(out, 'w'), indent=1)
    print("écrit", out)


if __name__ == '__main__':
    main()
