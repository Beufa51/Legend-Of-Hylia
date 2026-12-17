"""Outil de développement : écrit Scenes/aile_droite.tscn (AILE DROITE du donjon) à partir des plans ci-dessous.
Usage : python3 Outils/generer_aile_droite.py
Lettres des plans : voir l'en-tête de Scripts/room.gd. Une salle = 25 x 14 cases ; murs du bord de 2 cases.

L'aile droite est le MIROIR de l'aile gauche (voir generer_monde.py) :
  vestibule (0,1) -> entrée (0,0) -> épine qui part vers l'OUEST (-1..-5, 0) avec 5 plumes qui montent,
  de plus en plus longues de DROITE à GAUCHE. Drapeaux : plumeD1..plumeD4, fragment_droite.
Mécaniques (1 nouvelle par plume) : 1 plots orange/bleus, 2 dalles de couleur, 3 glace, 4 sablier, 5 combinaison -> fragment (faites). AILE DROITE COMPLÈTE.
"""
import os, re
PREFIXE, FRAGMENT = 'plumeD', 'fragment_droite'
W, H, E = 25, 14, 2
RACINE = os.path.join(os.path.dirname(__file__), "..")


def vide(): return [['#'] * W for _ in range(H)]
def sol(g, x0, x1, y0, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): g[y][x] = '.'
def put(g, c, *pts):
    for (x, y) in pts: g[y][x] = c
def sortie(g): return 'PackedStringArray(' + ', '.join('"' + ''.join(r) + '"' for r in g) + ')'

ECHANGE = {'<': '>', '>': '<', 'M': 'N', 'N': 'M'}
def miroir(g):
    """Retourne le plan gauche-droite (les sentinelles et les miroirs changent de sens)."""
    return [[ECHANGE.get(c, c) for c in reversed(ligne)] for ligne in g]


# --- Vestibule (0,1) : on entre ici depuis le temple de l'aile droite. Leçon : LA CLÉ. La porte de bois du nord (E)
#     est fermée à clé ; la clé est dans le coffre (Q), qu'on ouvre d'un coup de lance.
vest = vide(); sol(vest, 2, 22, 2, 11); sol(vest, 11, 13, 0, 1)
for x in (11, 12, 13): vest[0][x] = 'E'; vest[1][x] = 'E'
put(vest, 'Q', (19, 8))
for x in (11, 12, 13): vest[12][x] = 'H'; vest[13][x] = 'H'   # grande porte du sud = sortie (s'ouvre avec le fragment)
put(vest, 'B', (9, 2), (15, 2))   # braseros de part et d'autre de la porte
put(vest, 'V', (22, 11), (21, 11), (22, 10), (20, 11), (2, 2), (3, 2), (2, 3), (21, 7), (21, 9))   # 2 grappes + 2 pots près du coffre
put(vest, 'S', (9, 6)); put(vest, 'O', (15, 6))
put(vest, '&', (2, 10)); put(vest, '$', (3, 5)); put(vest, '%', (22, 3))   # décor isolé
for x in range(11, 14):
    for y in range(2, 12): put(vest, 'T', (x, y))

# --- Entrée (0,0) : grande salle, porte au sud (vers le vestibule) et sortie à l'OUEST (rangées 5-8).
#     Leçon : LE LEVIER. La grille de l'ouest (D) s'ouvre quand on bascule le levier (J) d'un coup de lance.
ent = vide(); sol(ent, 2, 22, 2, 11); sol(ent, 0, 1, 5, 8); sol(ent, 11, 13, 12, 13)
for y in range(5, 9): ent[y][1] = 'D'
put(ent, 'B', (3, 3), (21, 3), (3, 10), (21, 10)); put(ent, 'O', (5, 4)); put(ent, 'S', (19, 4))
put(ent, 'V', (2, 11), (3, 11), (22, 11), (21, 11), (22, 6), (22, 7))
put(ent, '@', (2, 2)); put(ent, '%', (21, 4)); put(ent, '=', (22, 2)); put(ent, '}', (3, 9))   # décor isolé (traiter_donjon_isole.py)
put(ent, 'J', (12, 2))   # levier contre le mur du haut, au centre
for x in range(6, 19): put(ent, 'T', (x, 6), (x, 7))


# --- Épine : couloir horizontal (rangées 5-8) + tige vers le haut (colonnes 11-13). Plan écrit « à l'endroit »
#     (comme l'aile gauche) puis retourné par miroir() : la porte se retrouve à l'OUEST (colonne 1).
def epine(porte=False, ferme=False, tige=True):
    g = vide(); sol(g, 0, 24, 5, 8)
    if tige: sol(g, 11, 13, 0, 4)
    put(g, 'B', (6, 5), (18, 5))
    for x in range(2, 23):
        if not (11 <= x <= 13): put(g, 'T', (x, 7))
    if porte:
        for y in range(5, 9): g[y][23] = 'D'
    if ferme:
        for y in range(5, 9): g[y][23] = '#'; g[y][24] = '#'
    return miroir(g)


e1 = epine(porte=True)            # la porte ouest s'ouvre quand la plume D1 est obtenue
e2 = epine(porte=True)            # la porte ouest s'ouvre quand la plume D2 est obtenue
# Dans l'épine 2, deux colonnes de PICS (Z) barrent le couloir entre l'entrée (à l'est) et la tige de la plume D2 :
# elles sortent à tour de rôle ; il faut passer au bon moment. Touché = retour à l'entrée de l'épine (23,6).
for y in range(5, 9):
    for x in (16, 19): e2[y][x] = 'Z'
RETOUR_E2 = 'Vector2(%d, %d)' % (-2 * 400 + 23 * 16 + 8, 6 * 16 + 3)
e3 = epine(porte=True)            # la porte ouest s'ouvre quand la plume D3 est obtenue
e4 = epine(porte=True)            # la porte ouest s'ouvre quand la plume D4 est obtenue
e5 = epine(ferme=True)            # dernière épine : fermée à l'ouest (fin de l'aile), la tige monte vers la plume D5 (pointe de l'aile)

# --- PLUME D1 : « LES PLOTS ». Leçon : le cristal commute les plots orange (o) et bleus (u).
#     Au départ : orange LEVÉS (la barrière de la rangée 9 bloque), bleus BAISSÉS (la grille bleue du nord est ouverte).
#     1) Frapper le cristal depuis le sud : la barrière orange se baisse... mais les bleus se lèvent au nord.
#     2) Passer, puis frapper le cristal DE L'AUTRE CÔTÉ : la barrière orange se relève derrière soi, les bleus se baissent.
p1 = vide(); sol(p1, 2, 22, 2, 11); sol(p1, 11, 13, 12, 13)
for x in range(2, 23): p1[5][x] = '#'
for x in (11, 12, 13): p1[5][x] = 'u'                       # « porte » de plots bleus vers l'alcôve de la plume
put(p1, 'G', (12, 3)); put(p1, 'B', (9, 3), (15, 3))
for x in range(10, 15): put(p1, 'T', (x, 4))
for x in range(2, 23): p1[9][x] = 'o'                       # barrière de plots orange
put(p1, 'K', (12, 9))                                       # le cristal, DANS la barrière : on le frappe des deux côtés
put(p1, 'V', (3, 11), (21, 11), (3, 6), (21, 6)); put(p1, 'S', (6, 7)); put(p1, 'O', (18, 7))
for x in range(10, 15): put(p1, 'T', (x, 11))
# Au nord de la barrière : 2 colonnes de plots orange (elles s'abaissent au passage de l'onde) et 2 « poteaux » bleus de part et
# d'autre du chemin central (ils se lèvent au 1er coup, se rebaissent au 2e) ; colonnes 11-13 toujours libres.
put(p1, 'o', (8, 6), (8, 7), (8, 8), (16, 6), (16, 7), (16, 8)); put(p1, 'u', (10, 7), (14, 7))

# --- PLUME D2 : « LES DALLES DE COULEUR » (façon Zelda). Chaque pas sur une dalle z la retourne : rouge -> bleue,
#     bleue -> rouge. Il faut rendre TOUTES les dalles bleues (donc passer une seule fois sur chacune, ou un nombre impair de fois).
#     R remet tout en rouge. Toutes bleues : la grille s'ouvre et les dalles restent bleues.
def retour_d2(n):   # bas de l'écran n de la plume D2 (case (12,12)), en position dans le monde
    return 'Vector2(%d, %d)' % (-2 * 400 + 12 * 16 + 8, -224 * n + 194)

# D2a (en bas) : leçon. Un champ de 5 x 4 dalles traverse la salle ; un serpentin suffit (on peut aussi sortir et revenir).
p2a = vide(); sol(p2a, 2, 22, 2, 3); sol(p2a, 2, 22, 8, 11); sol(p2a, 11, 13, 12, 13); sol(p2a, 11, 13, 0, 1)
for x in (11, 12, 13): p2a[0][x] = 'D'; p2a[1][x] = 'D'
for y in range(4, 8):
    for x in range(10, 15): p2a[y][x] = 'z'
put(p2a, 'V', (3, 11), (21, 11), (3, 2), (21, 2)); put(p2a, 'S', (8, 9)); put(p2a, 'O', (16, 9)); put(p2a, 'B', (5, 9), (19, 9))
# Stèle à inscription (demande de l'utilisateur : indice POÉTIQUE, pas une explication) ; on la lit depuis la case du sud (12,10).
put(p2a, 'I', (12, 9)); put(p2a, 'j', (21, 8))
BORNE_D2 = "21 9 ! Frappe la borne : le sol redeviendra tel que tu l'as trouvé."
ENIGME_D2 = "12 10 ! « Le rouge m'insupporte. Seul un sol d'un bleu uniforme ouvrira le chemin vers la plume. »"

# D2b (la pointe) : MÊME RÈGLE que D2a (tout mettre en bleu), complication = un CARRÉ de 5 x 5 dalles (colonnes 10-14, rangées 6-10)
#     avec 2 POTEAUX sur la diagonale (11,7) et (13,9). Le serpentin ligne par ligne de D2a bute sur un poteau : il faut penser le
#     tracé. Sol à gauche, à droite et en bas du carré : on entre et on ressort par ces 3 côtés. Solveur : 29 tracés d'un seul trait
#     (entrée et sortie sur un bord, ex. entrer par (10,10) ... ), et d'autres en ressortant puis en revenant.
p2b = vide(); sol(p2b, 2, 22, 2, 4); sol(p2b, 2, 22, 6, 11); sol(p2b, 11, 13, 12, 13)
for x in range(2, 23): p2b[5][x] = '#'
for x in (11, 12, 13): p2b[5][x] = 'D'
put(p2b, 'G', (12, 3)); put(p2b, 'B', (9, 3), (15, 3))
for x in range(10, 15): put(p2b, 'T', (x, 4))
for y in range(6, 11):
    for x in range(10, 15): p2b[y][x] = 'z'
put(p2b, '#', (11, 7), (13, 9)); put(p2b, 'j', (21, 8))      # les 2 poteaux
put(p2b, 'B', (6, 7), (18, 7)); put(p2b, 'S', (5, 2)); put(p2b, 'O', (19, 2))
put(p2b, 'V', (3, 11), (21, 11), (3, 10), (21, 10), (4, 11), (20, 11))

# --- PLUME D3 : « LA GLACE ». Sur la glace (i), on glisse tout droit jusqu'à un obstacle (ou jusqu'au sol normal).
#     Un bloc poussé sur la glace glisse aussi. Un plot BAISSÉ n'est pas glissant : on s'arrête dessus.
#     R = retour au début de la salle (on peut se coincer). Les 3 salles ont été vérifiées par un solveur (mêmes règles) :
#     3a = 5 coups (leçon) ; 3b = 9 coups, pousser le bloc sur la marque ; 3c = 10 coups, marque gelée + cristal (impossible sans). Pleine largeur.
def retour_d3(n):   # bas de l'écran n de la plume D3 (case (12,11), sol normal), en position dans le monde
    return 'Vector2(%d, %d)' % (-3 * 400 + 12 * 16 + 8, -224 * n + 11 * 16 + 3)

def champ_de_glace(g):
    """Grand champ (plume D5c) : glace sur les rangées 3 à 10, sol rangée 11, entrée en bas, sortie en haut (colonnes 11-13)."""
    for y in range(3, 11):
        for x in range(2, 23): g[y][x] = 'i'
    sol(g, 2, 22, 11, 11); sol(g, 11, 13, 12, 13); sol(g, 11, 13, 0, 2)

def salle_gelee(g, alcove=False):
    """Salle de glace PLEINE LARGEUR : glace colonnes 2-22, quai de sol rangée 11, entrée en bas.
    Sortie en haut par les colonnes 11-13 (rangées 0-2) ; ou (alcove=True) mur rangée 3 avec une porte D vers l'alcôve de la plume (rangées 1-2)."""
    y0 = 4 if alcove else 3
    for y in range(y0, 11):
        for x in range(2, 23): g[y][x] = 'i'
    sol(g, 2, 22, 11, 11); sol(g, 11, 13, 12, 13)
    if alcove:
        sol(g, 10, 14, 1, 2)
        for x in (11, 12, 13): g[3][x] = 'D'
    else:
        sol(g, 11, 13, 0, 2)

# Plans SYMÉTRIQUES (ils se lisent comme dessinés), choisis parmi des centaines de dispositions testées par le solveur
# (Outils/resoudre_glace.py) : peu d'obstacles, solution courte, mécanique obligatoire. k = pilier givré, c = statue prise dans la glace.
# D3a (leçon, 5 coups) : une « porte » de 2 piliers au milieu et un pilier sous la sortie : on monte, on bute sous ce pilier,
#      on glisse contre le mur de gauche, on monte, on glisse vers la droite et on bute contre le pilier : on est sous la sortie.
p3a = vide(); salle_gelee(p3a)
put(p3a, 'k', (12, 3), (11, 6), (13, 6))
# D3b « le bloc sur la marque » (9 coups) : la MARQUE dorée est sur un îlot de sol enneigé au centre (12,7) ; le BLOC est sur la
#      même rangée (20,7) : il faut se placer derrière lui (à droite) et le pousser : il glisse et s'arrête sur l'îlot -> la grille s'ouvre.
p3b = vide(); salle_gelee(p3b)
for x in (11, 12, 13): p3b[0][x] = 'D'; p3b[1][x] = 'D'
put(p3b, 'k', (12, 3), (2, 8), (22, 8)); put(p3b, 'P', (12, 7)); put(p3b, 'X', (20, 7))
# D3c « la marque gelée » (10 coups, combinaison avec les plots de D1) : même image qu'en 3b, mais la marque (12,7) est SUR LA GLACE :
#      le bloc (19,7) glisserait par-dessus. Le CRISTAL (22,8) fait deux choses : il BAISSE le plot orange (20,7) collé derrière le bloc
#      (on peut enfin s'y placer pour pousser) et LÈVE le plot bleu (11,7) juste après la marque : le bloc s'y arrête -> alcôve de la plume.
p3c = vide(); salle_gelee(p3c, alcove=True)
put(p3c, 'p', (12, 7)); put(p3c, 'u', (11, 7)); put(p3c, 'X', (19, 7)); put(p3c, 'K', (22, 8))
put(p3c, 'o', (4, 7), (20, 7), (10, 6), (14, 6)); put(p3c, 'c', (8, 6), (16, 6), (10, 10), (14, 10))
put(p3c, 'G', (12, 1)); put(p3c, 'B', (10, 1), (14, 1))
for x in (11, 12, 13): put(p3c, 'T', (x, 2))

# --- PLUME D4 : « LE SABLIER » (remplace l'écho, 2026-11-18). Le sablier (h) : un coup de lance RETIENT L'INSTANT (copies violettes
#     des blocs, plots cerclés de violet) ; quand le sable est écoulé (ou au 2e coup), les blocs, les plots et les trous REVIENNENT
#     à cet instant... mais pas toi. Dans ces salles, un bouton P retient les plots (orange baissés) TANT QU'UN BLOC est dessus.
#     Réussie (rangée `rangee_sortie` atteinte) : le sablier s'éteint, les plots restent baissés, un pont rebouche le gouffre.
#     Vérifié par le bot en vraie physique (Tests/bot_jeu.gd, scénario « sablier »).
def retour_d4(n):   # bas de l'écran n de la plume D4 (case (12,11)), en position dans le monde
    return 'Vector2(%d, %d)' % (-4 * 400 + 12 * 16 + 8, -224 * n + 11 * 16 + 3)

def depuis(lignes): return [list(l) for l in lignes]

def salle_reflet(sortie):
    """Salle ouverte en bas ; en haut (rangées 0-1, colonnes 11-13) une porte de la lettre `sortie` (plume D5b, le reflet)."""
    g = vide(); sol(g, 2, 22, 2, 11); sol(g, 11, 13, 12, 13); sol(g, 11, 13, 0, 1)
    for x in (11, 12, 13): g[0][x] = sortie; g[1][x] = sortie
    return g

# D4a « le couloir » (leçon : les objets reviennent, pas toi) : un bloc bouche le couloir étroit. Pousse-le jusqu'au bout :
#     il se coince en haut et toi derrière lui. Si tu as frappé le sablier AVANT, le bloc redescend à sa place, DERRIÈRE toi : le passage est libre.
p4a = depuis(['###########...###########', '###########...###########',
    '######........###########', '######.##################', '######.##################', '######.##################',
    '######.##################', '######X##################', '##.....................##', '##.....................##',
    '##.....................##', '##.....................##', '###########...###########', '###########...###########'])
put(p4a, 'h', (10, 9)); put(p4a, 'B', (3, 8), (21, 8)); put(p4a, 'S', (15, 8)); put(p4a, 'O', (12, 8))   # statues déplacées par l'éditeur F2 (2026-12-05)
put(p4a, 'V', (2, 11), (3, 11), (22, 11), (22, 10), (21, 11)); put(p4a, 'B', (13, 2))

# D4b « les deux barrières » : le cristal baisse l'orange mais lève le bleu ; on reste coincé entre les deux.
#     Frappe le sablier AVANT le cristal, passe l'orange, attends : les plots reviennent (orange levé derrière toi, bleu baissé devant).
p4b = depuis(['###########...###########', '###########...###########',
    '##.....................##', '##.....................##', '##uuuuuuuuuuuuuuuuuuuuu##', '##.....................##',
    '##.....................##', '##ooooooooooooooooooooo##', '##.....................##', '##.....................##',
    '##.....................##', '##.....................##', '###########...###########', '###########...###########'])
put(p4b, 'K', (15, 10)); put(p4b, 'h', (9, 10)); put(p4b, 'B', (5, 2), (19, 2)); put(p4b, 'S', (4, 5)); put(p4b, 'O', (20, 5))
put(p4b, 'V', (2, 11), (3, 11), (22, 11), (22, 10), (2, 2), (22, 2))

# D4c « le pont et le poids » : un seul bloc pour deux rôles. Sur le bouton (12,8), il retient la barrière orange ; dans le gouffre, il fait un pont.
#     Pousse-le sur le bouton, frappe le sablier, pousse-le dans le gouffre, traverse : le bloc remonte du trou et revient sur le bouton.
p4c = depuis(['###########...###########', '###########...###########',
    '##.....................##', '##ooooooooooooooooooooo##', '##.....................##', '##.....................##',
    '##qqqqqqqqqqqqqqqqqqqqq##', '##.....................##', '##..........P..........##', '##.....................##',
    '##..........X..........##', '##.....................##', '###########...###########', '###########...###########'])
put(p4c, 'h', (8, 9)); put(p4c, 'B', (5, 2), (19, 2)); put(p4c, 'S', (4, 9)); put(p4c, 'O', (20, 9))
put(p4c, 'V', (2, 11), (3, 11), (22, 11), (22, 10), (2, 4), (22, 4))

# D4d (combinaison) « retenir l'avenir » : il faut l'orange BAISSÉ une fois de l'autre côté du gouffre, mais le bloc ne passe la ligne bleue
#     que quand l'orange est LEVÉ. Cristal (orange baissé), sablier (on retient CET instant), cristal (bleu baissé), le bloc dans le gouffre,
#     traverse : les plots reviennent à l'instant retenu, l'orange de l'alcôve tombe -> la plume.
p4d = depuis(['#########################', '#########################',
    '#########.......#########', '#########.......#########', '###########ooo###########', '##.....................##',
    '##qqqqqqqqqqqqqqqqqqqqq##', '##.....................##', '##uuuuuuuuuuuuuuuuuuuuu##', '##.....................##',
    '##..........X..........##', '##.....................##', '###########...###########', '###########...###########'])
put(p4d, 'G', (12, 2)); put(p4d, 'B', (9, 2), (15, 2))
for x in range(10, 15): put(p4d, 'T', (x, 3))
put(p4d, 'K', (15, 10)); put(p4d, 'h', (9, 10)); put(p4d, 'S', (4, 9)); put(p4d, 'O', (20, 9)); put(p4d, 'V', (2, 11), (3, 11), (22, 11), (22, 10))

# --- PLUME D5 : LA POINTE DE L'AILE (5 écrans, colonne x=-5) : chaque écran COMBINE des mécaniques de l'aile droite.
#     Vérifié par Outils/resoudre_d5.py (sauf 5a : le rythme des pics n'est pas simulé).
def retour_d5(n):   # bas de l'écran n de la plume D5 (case (12,11)), en position dans le monde
    return 'Vector2(%d, %d)' % (-5 * 400 + 12 * 16 + 8, -224 * n + 11 * 16 + 3)

# PLUME D5 = LA SALLE QUI PIVOTE (retour utilisateur : nouveau style d'énigme, pas de doublon avec les devinettes de la Forteresse).
#       Un PIVOT (lettre `!`, piédestal à rose des vents) : un coup d'épée fait basculer la salle à l'opposé du côté d'où l'on frappe,
#       tous les blocs (trop lourds pour être poussés) glissent jusqu'au premier obstacle ; marques `P` à couvrir, trous `q` à combler.
#       Plans trouvés par Outils/chercher_pivot.py (recherche + solveur) et lus dans Outils/pivot_plans.json.
import json
PLANS_PIVOT = json.load(open(os.path.join(RACINE, 'Outils', 'pivot_plans.json')))
def salle_pivot(i, fin=False):
    pl = PLANS_PIVOT[i]
    g = vide(); sol(g, 2, 22, 2, 11); sol(g, 11, 13, 12, 13)
    if not fin: sol(g, 11, 13, 0, 1)
    for x in (11, 12, 13): g[0][x] = 'D'; g[1][x] = 'D'
    if fin:
        for y in range(0, 12): g[y] = ['#'] * W
        sol(g, 2, 22, 6, 11); sol(g, 11, 13, 12, 13); sol(g, 9, 15, 2, 4)
        put(g, 'W', (12, 3)); put(g, 'D', (11, 5), (12, 5), (13, 5))
        put(g, 'B', (9, 2), (15, 2))
    put(g, '!', tuple(pl['pivot']))
    put(g, 'j', tuple(pl['borne']))   # borne de remise à zéro : dans le coin haut-gauche de l'aire de jeu (comptée comme un mur par le solveur)
    for c in pl['piliers']: put(g, '#', tuple(c))
    for c in pl['blocs']: put(g, 'X', tuple(c))
    for c in pl['marques']: put(g, 'P', tuple(c))
    for c in pl['trous']: put(g, 'q', tuple(c))
    return g
p5a = salle_pivot(0); p5b = salle_pivot(1); p5c = salle_pivot(2); p5d = salle_pivot(3)
p5e = salle_pivot(4, fin=True)
def borne_d5(i):
    b = PLANS_PIVOT[i]['borne']
    return 'PackedStringArray("%d %d ! Frappe la borne : les blocs reprennent leur place de départ.")' % (b[0], b[1] + 1)
# Chemin de runes de l'Entrée : du levier (12,2) vers la grille ouest (colonne 1), par le sol de la rangée 5.
RUNES_ENT = ['12 3', '12 4'] + ['%d 5' % x for x in range(12, 1, -1)]
RUNES_ENT_P = 'PackedStringArray(%s)' % ', '.join('"%s"' % r for r in RUNES_ENT)

salles = [
    ('Vestibule', (0, 1), vest, (0.98, 0.95, 1.06), {'drapeau_porte2': 'fragment_droite', 'niches': 'false',
        'drapeau_coffre': 'd_cle_vestibule', 'drapeau_cle': 'd_cle_vestibule', 'drapeau_serrure': 'd_porte_vestibule'}),
    ('Entree', (0, 0), ent, (1.0, 0.94, 0.92), {'drapeau_levier': 'd_levier_entree', 'drapeau_porte': 'd_levier_entree', 'chemin_runes': RUNES_ENT_P, 'drapeau_runes': 'd_levier_entree'}),
    ('Epine1', (-1, 0), e1, (0.90, 0.88, 0.98), {'drapeau_porte': 'plumeD1'}),
    ('PlumeD1', (-1, -1), p1, (0.98, 0.94, 1.06), {'drapeau_gemme': 'plumeD1'}),
    ('Epine2', (-2, 0), e2, (0.90, 0.88, 0.98), {'drapeau_porte': 'plumeD2', 'retour': RETOUR_E2}),
    ('PlumeD2a', (-2, -1), p2a, (1.0, 0.97, 0.92), {'drapeau_fragile': 'd2_sol1', 'drapeau_porte': 'd2_sol1', 'retour': retour_d2(1),
        'passages': 'PackedStringArray("%s", "%s")' % (ENIGME_D2, BORNE_D2)}),
    ('PlumeD2b', (-2, -2), p2b, (0.98, 0.95, 0.9), {'drapeau_fragile': 'd2_sol2', 'drapeau_porte': 'd2_sol2', 'retour': retour_d2(2),
        'drapeau_gemme': 'plumeD2', 'passages': 'PackedStringArray("%s")' % BORNE_D2}),
    ('Epine3', (-3, 0), e3, (0.90, 0.88, 0.98), {'drapeau_porte': 'plumeD3'}),
    ('PlumeD3a', (-3, -1), p3a, (0.92, 0.98, 1.08), {'retour': retour_d3(1)}),
    ('PlumeD3b', (-3, -2), p3b, (0.9, 0.97, 1.1), {'retour': retour_d3(2), 'drapeau_plaque': 'd3_marque', 'drapeau_porte': 'd3_marque'}),
    ('PlumeD3c', (-3, -3), p3c, (0.94, 0.96, 1.1), {'retour': retour_d3(3), 'drapeau_gemme': 'plumeD3', 'drapeau_plaque': 'd3_marque_gelee', 'drapeau_porte': 'd3_marque_gelee'}),
    ('Epine4', (-4, 0), e4, (0.90, 0.88, 0.98), {'drapeau_porte': 'plumeD4'}),
    ('PlumeD4a', (-4, -1), p4a, (0.96, 0.94, 1.08), {'retour': retour_d4(1), 'drapeau_sortie': 'd4_temps1', 'rangee_sortie': '1', 'duree_sablier': '8.0'}),
    ('PlumeD4b', (-4, -2), p4b, (0.95, 0.93, 1.06), {'retour': retour_d4(2), 'drapeau_sortie': 'd4_temps2', 'rangee_sortie': '3', 'duree_sablier': '6.0'}),
    ('PlumeD4c', (-4, -3), p4c, (0.94, 0.95, 1.08), {'retour': retour_d4(3), 'drapeau_sortie': 'd4_temps3', 'rangee_sortie': '2', 'duree_sablier': '8.0', 'colonne_pont': '12'}),
    ('PlumeD4d', (-4, -4), p4d, (0.96, 0.94, 1.06), {'retour': retour_d4(4), 'drapeau_sortie': 'd4_temps4', 'rangee_sortie': '3', 'duree_sablier': '12.0', 'colonne_pont': '12', 'drapeau_gemme': 'plumeD4'}),
    ('Epine5', (-5, 0), e5, (0.90, 0.88, 0.98), {}),
    ('PlumeD5a', (-5, -1), p5a, (1.0, 0.95, 0.92), {'retour': retour_d5(1), 'drapeau_porte': 'd5_pivot1', 'passages': borne_d5(0)}),
    ('PlumeD5b', (-5, -2), p5b, (1.0, 0.95, 0.92), {'retour': retour_d5(2), 'drapeau_porte': 'd5_pivot2', 'passages': borne_d5(1)}),
    ('PlumeD5c', (-5, -3), p5c, (1.0, 0.95, 0.92), {'retour': retour_d5(3), 'drapeau_porte': 'd5_pivot3', 'passages': borne_d5(2)}),
    ('PlumeD5d', (-5, -4), p5d, (1.0, 0.95, 0.92), {'retour': retour_d5(4), 'drapeau_porte': 'd5_pivot4', 'passages': borne_d5(3)}),
    ('PlumeD5e', (-5, -5), p5e, (1.0, 0.95, 0.92), {'retour': retour_d5(5), 'drapeau_porte': 'd5_pivot5', 'drapeau_gemme': 'fragment_droite', 'passages': borne_d5(4)}),
]

# --- AIDE GUIDÉE (Scripts/aide_guidee.gd) : la solution de chaque énigme en étapes (le marqueur doré montre le prochain geste).
#     La glace et les pivots sont calculés par les solveurs (resoudre_glace.py, pivot_plans.json) : l'aide suit toujours les plans.
from aide_etapes import aide, serpentin, trait_unique, ligne_dalles, etapes_pivot, etapes_glace
_but_haut = {(11, 2), (12, 2), (13, 2)}
_trait_2b = trait_unique((10, 14, 6, 10), [(11, 7), (13, 9)], (10, 7))
AIDES = {
    'Vestibule': aide('frapper 19 8', 'aller 12 2'),
    'Entree': aide('frapper 12 2'),
    'PlumeD1': aide('frapper 12 9 bas', 'aller 12 8', 'frapper 12 9 haut', 'aller 12 3'),
    'PlumeD2a': aide(ligne_dalles(serpentin(10, 14, 4, 7))),
    'PlumeD2b': aide(ligne_dalles(_trait_2b), 'aller 12 3'),
    'PlumeD3a': aide(etapes_glace('PlumeD3a', (12, 11), _but_haut)),
    'PlumeD3b': aide(etapes_glace('PlumeD3b', (12, 11), _but_haut), 'fin -'),
    'PlumeD3c': aide(etapes_glace('PlumeD3c', (12, 11), {(11, 3), (12, 3), (13, 3)}), 'aller 12 1'),
    'PlumeD4a': aide('frapper 10 9', 'pousser 6 7 haut 5', 'bloc_en 6 7', 'aller 12 1'),
    'PlumeD4b': aide('frapper 9 10', 'frapper 15 10', 'aller 12 6', 'plot 12 4 baisse', 'aller 12 3'),
    'PlumeD4c': aide('pousser 12 10 haut 2', 'frapper 8 9', 'pousser 12 8 haut 2', 'aller 12 5', 'bloc_en 12 8', 'aller 12 2'),
    'PlumeD4d': aide('frapper 15 10', 'frapper 9 10', 'frapper 15 10', 'pousser 12 10 haut 4', 'aller 12 5', 'plot 12 4 baisse', 'aller 12 2'),
}
for _i, _lettre in enumerate('abcde'):
    AIDES['PlumeD5' + _lettre] = aide(etapes_pivot(PLANS_PIVOT[_i]), 'aller 12 3' if _lettre == 'e' else [])
for _nom, _, _, _, _ex in salles:
    if _nom in AIDES: _ex['aide_etapes'] = AIDES[_nom]

depart = (200, 224 + 180)   # (seulement si on lance la scène directement : sinon on arrive par le temple)

out = '''[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://Scripts/world.gd" id="1"]
[ext_resource type="PackedScene" path="res://Scenes/room.tscn" id="2"]
[ext_resource type="PackedScene" path="res://Scenes/player.tscn" id="3"]

; FICHIER GÉNÉRÉ par Outils/generer_aile_droite.py : modifie les plans là-bas, pas ici.
; AILE DROITE (en construction) : vestibule (0,1) -> entrée (0,0) -> épine vers l'ouest (-1..-5, 0), 5 plumes qui montent.

[node name="World" type="Node2D"]
script = ExtResource("1")
cote = "droite"
'''
for nom, (gx, gy), g, c, ex in salles:
    out += '\n[node name="%s" parent="." instance=ExtResource("2")]\n' % nom
    if (gx, gy) != (0, 0): out += 'grille = Vector2i(%d, %d)\n' % (gx, gy)
    out += 'teinte = Color(%s, %s, %s, 1)\n' % c
    for k, v in ex.items():
        # Même règle que generer_monde.py : les mélodies ("132") restent des TEXTES.
        brut = v in ('true', 'false') or v.startswith(('Vector2(', 'PackedFloat32Array(', 'PackedStringArray(')) or ('.' in v and v.replace('.', '').isdigit()) or k in ('rangee_sortie', 'colonne_pont', 'bonne_reponse')
        out += ('%s = %s\n' % (k, v)) if brut else ('%s = "%s"\n' % (k, v.replace('"', '\\"')))
    m = re.match(r'PlumeD?(\d)', nom)   # plumes de pierre gravées au mur = numéro de la plume (décor repris de la façade)
    if m:
        n = int(m.group(1))
        if not nom.startswith('PlumeD3'): out += 'plumes_gravees = %d\n' % n   # D3 (glace) : pas de plumes gravées, elles jurent avec la neige
        if nom.startswith('PlumeD5'): out += 'sol_style = "marbre_clair"\n'   # devinettes : marbre clair
        elif nom.startswith('PlumeD') and n != 5: out += 'sol_style = "%s"\n' % {1: 'rouille', 2: 'marbre_sombre', 3: 'ardoise', 4: 'miroir_sombre', 5: 'rouille2'}[n]   # Outils/traiter_sols_droite.py
        # les plumes gravées deviennent dorées quand la plume de la colonne est ramassée (la 5e = le fragment)
        out += 'drapeau_plumes_gravees = "%s"\n' % (('%s%d' % (PREFIXE, n)) if n < 5 else FRAGMENT)
    if nom.startswith(('Vestibule', 'Entree', 'Epine')): out += 'sol_style = "humide"\n'   # halls et épines : sol propre à chaque aile
    if nom.startswith('Epine'): out += 'fenetres = true\n'   # épine = le rempart de la façade : fenêtres en arche
    out += 'layout = %s\n' % sortie(g)
out += '''
[node name="Player" parent="." instance=ExtResource("3")]
position = Vector2(%d, %d)

[node name="Camera2D" type="Camera2D" parent="."]
''' % depart
open(os.path.join(RACINE, 'Scenes', 'aile_droite.tscn'), 'w', encoding='utf-8').write(out)
print("aile_droite.tscn écrit :", [s[0] for s in salles])
