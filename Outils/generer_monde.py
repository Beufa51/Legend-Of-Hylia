"""Outil de développement : écrit Scenes/world.tscn (aile gauche) à partir des plans ci-dessous.
Usage : python3 Outils/generer_monde.py
Lettres des plans : voir l'en-tête de Scripts/room.gd. Une salle = 25 x 14 cases ; murs du bord de 2 cases."""
import os, re
PREFIXE, FRAGMENT = 'plume', 'fragment_gauche'
W, H, E = 25, 14, 2
RACINE = os.path.join(os.path.dirname(__file__), "..")


def vide(): return [['#'] * W for _ in range(H)]
def sol(g, x0, x1, y0, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): g[y][x] = '.'
def put(g, c, *pts):
    for (x, y) in pts: g[y][x] = c
def sortie(g): return 'PackedStringArray(' + ', '.join('"' + ''.join(r) + '"' for r in g) + ')'


# --- Vestibule (0,1) : on commence ici. Leçon : frapper le cristal avec la lance ouvre la porte du nord.
#     Une ligne de RUNES gravées au sol relie le cristal à la porte : frappé, l'énergie court jusqu'à la herse (sans texte).
#     Pas de tapis (l'escalier d'arrivée le cachait) ; braseros de part et d'autre de la porte ; pots en 2 grappes.
vest = vide(); sol(vest, 2, 22, 2, 11); sol(vest, 11, 13, 0, 1)
for x in (11, 12, 13): vest[0][x] = 'D'; vest[1][x] = 'D'   # porte de 3 x 2 cases
for x in (11, 12, 13): vest[12][x] = 'H'; vest[13][x] = 'H'   # grande porte du sud = sortie du donjon (s'ouvre avec le fragment)
put(vest, 'K', (12, 7))
RUNES_VEST = ['12 %d' % y for y in (6, 5, 4, 3, 2)]   # du cristal vers la porte
put(vest, 'B', (9, 2), (15, 2))
put(vest, 'V', (2, 11), (3, 11), (2, 10), (4, 11), (22, 2), (21, 2), (22, 3))
put(vest, '&', (2, 2)); put(vest, '%', (3, 3)); put(vest, '$', (22, 10)); put(vest, '}', (21, 11))   # décor isolé (traiter_donjon_isole.py)

# --- Entrée (0,0) : grande salle, porte au sud (vers le vestibule) et sortie à l'est (rangées 5-8)
ent = vide(); sol(ent, 2, 22, 2, 11); sol(ent, 23, 24, 5, 8); sol(ent, 11, 13, 12, 13)
put(ent, 'B', (3, 3), (21, 3), (3, 10), (21, 10)); put(ent, 'S', (5, 4)); put(ent, 'O', (19, 4))
put(ent, 'V', (2, 11), (3, 11), (22, 11), (21, 11), (2, 6), (2, 7))
put(ent, '&', (2, 2)); put(ent, '%', (4, 3)); put(ent, '=', (22, 2)); put(ent, '*', (2, 9))   # décor isolé
for x in range(6, 19): put(ent, 'T', (x, 5), (x, 6), (x, 7))   # 3 rangées : l'emblème du coq (3x3) au centre


# --- Épine : couloir horizontal (rangées 5-8) + tige vers le haut (colonnes 11-13)
def epine(est_ferme=False, porte_est=False, tige=True):
    g = vide(); sol(g, 0, 24, 5, 8)
    if tige: sol(g, 11, 13, 0, 4)
    put(g, 'B', (6, 5), (18, 5))
    for x in range(2, 23):
        if not (11 <= x <= 13): put(g, 'T', (x, 7))
    if porte_est:
        for y in range(5, 9): g[y][23] = 'D'   # porte de 1 x 4 cases
    if est_ferme:
        for y in range(5, 9): g[y][23] = '#'; g[y][24] = '#'
    return g


e1 = epine(porte_est=True)            # la porte est s'ouvre quand la plume 1 est obtenue
e2 = epine(porte_est=True)            # la porte est s'ouvre quand la plume 2 est obtenue
e3 = epine(porte_est=True)            # la porte est s'ouvre quand la plume 3 est obtenue
e4 = epine(porte_est=True)            # la porte est s'ouvre quand la plume 4 est obtenue
e5 = epine(est_ferme=True)            # dernière épine : fermée à l'est, la tige monte vers la plume 5 (pointe de l'aile)

# --- Plume 1 : blocs + marques au sol en triangle (leçon : pousser un bloc sur sa marque)
p1 = vide(); sol(p1, 2, 22, 2, 11); sol(p1, 11, 13, 12, 13)
for x in range(2, 23): p1[5][x] = '#'
for x in (11, 12, 13): p1[5][x] = 'D'
put(p1, 'G', (12, 3)); put(p1, 'B', (9, 3), (15, 3))
for x in range(10, 15): put(p1, 'T', (x, 4))
# Énigme VISUELLE (sans texte) : 3 marques dorées au sol forment un TRIANGLE dont la pointe vise la porte du fond ; 3 blocs alignés en bas
# (une ligne), chacun pile sous sa marque : on comprend qu'il faut les pousser vers le haut pour former le triangle (1, 3 et 1 poussées ; le sommet reste à 2 cases de la porte pour ne jamais la boucher).
put(p1, 'P', (12, 7), (9, 9), (15, 9)); put(p1, 'X', (9, 10), (12, 10), (15, 10))
put(p1, 'V', (2, 11), (3, 11), (2, 10), (22, 11), (21, 11)); put(p1, 'S', (21, 6)); put(p1, 'O', (3, 7))

# --- Plume 2, écran du bas : SALLE SOMBRE, « LA LANCE ENFLAMMÉE ». Un foyer (l) brûle près de l'entrée : le frapper enflamme la lance quelques
#     secondes. Avec une lance enflammée, on allume les braseros (L) éteints ; chaque brasero allumé devient un nouveau foyer (relais). Les
#     flaques d'eau (w) éteignent la lance : une rivière de flaques coupe la salle, il faut passer par les gaps des bords et se servir des relais.
#     Les 6 braseros allumés = la porte du haut s'ouvre. Aucun texte : le foyer brille, les braseros éteints rougeoient, les flaques luisent en bleu.
p2a = vide(); sol(p2a, 2, 22, 2, 11); sol(p2a, 11, 13, 12, 13); sol(p2a, 11, 13, 0, 1)
for x in (11, 12, 13): p2a[0][x] = 'D'; p2a[1][x] = 'D'
put(p2a, 'l', (12, 9))                                                     # le foyer (toujours allumé)
put(p2a, 'L', (15, 10), (4, 10), (20, 10), (4, 3), (12, 3), (20, 3))        # les 6 braseros à allumer
for x in range(4, 21): put(p2a, 'w', (x, 6))                               # la rivière de flaques (gaps en x=2-3 et x=21-22)
for y in range(8, 12): put(p2a, 'w', (7, y), (17, y))                       # deux barrages : B et C ne sont joignables que par la rangée 7
put(p2a, 'V', (2, 2), (3, 2), (22, 2), (21, 2), (22, 11), (21, 11))

# --- Plume 2, écran du haut (la pointe) : « LES PALISSADES ». Même feu que la 2a : le foyer (l) enflamme la lance. Ici une lance enflammée met
#     le feu aux PALISSADES de bois (x) : la flamme gagne toutes les palissades voisines, qui flambent puis tombent en cendres (le passage
#     est ouvert pour de bon). Un anneau d'eau (w) enferme la cour du foyer : le feu y meurt, la SEULE issue est la palissade de gauche.
#     Il faut allumer les 2 braseros (L), un dans l'aile de gauche, un dans l'aile de droite : celle-ci ne s'ouvre que par une 2e palissade,
#     au bout du couloir du haut. Chaque palissade brûlée éteint la lance (retour au foyer ou à un brasero déjà allumé = relais). Aucun texte.
p2b = vide(); sol(p2b, 2, 22, 2, 11); sol(p2b, 11, 13, 12, 13)
for x in range(2, 23): p2b[4][x] = '#'
for x in (11, 12, 13): p2b[4][x] = 'D'
for x in range(11, 14): put(p2b, 'T', (x, 3), (x, 2))
put(p2b, 'G', (12, 2)); put(p2b, 'B', (9, 2), (15, 2))
put(p2b, 'l', (12, 10))                                                        # le foyer, au cœur de la cour
for x in range(7, 18): put(p2b, 'w', (x, 7))                                   # l'anneau d'eau : toit de la cour...
put(p2b, 'w', (7, 8), (7, 9))                                                  # ...côté gauche (la palissade de sortie est juste en dessous)
for y in range(8, 12): put(p2b, 'w', (17, y))                                  # ...côté droit (pas d'issue)
put(p2b, 'x', (7, 10), (7, 11))                                                # PREMIÈRE palissade : la porte de la cour
put(p2b, 'x', (17, 5), (17, 6))                                                # SECONDE palissade : l'entrée de l'aile de droite
put(p2b, 'L', (3, 8), (21, 9))                                                 # les 2 braseros à allumer
put(p2b, 'V', (2, 11), (3, 11), (2, 5), (22, 5), (22, 11), (21, 11))

# --- PLUME 3 : « LE CHANT DU COQ ». Frapper la statue du coq (C) : elle chante une mélodie et chaque cloche
#     s'allume quand sa note passe. Il faut rejouer la mélodie sur les cloches (1 à 5) avec la lance.
def plume_bas_haut(g):
    """Salle d'une plume avec une ouverture en bas (vers l'écran du dessous) et une grille en haut."""
    sol(g, 2, 22, 2, 11); sol(g, 11, 13, 12, 13); sol(g, 11, 13, 0, 1)
    for x in (11, 12, 13): g[0][x] = 'D'; g[1][x] = 'D'

# 3a (en bas) : leçon, 3 cloches, 3 notes
p3a = vide(); plume_bas_haut(p3a)
put(p3a, 'C', (12, 8))
for y in (9, 10, 11): put(p3a, 'T', (11, y), (12, y), (13, y))
put(p3a, '3', (6, 5)); put(p3a, '2', (18, 5)); put(p3a, '1', (12, 4))
put(p3a, 'B', (3, 3), (21, 3)); put(p3a, 'V', (2, 11), (3, 11), (22, 11), (21, 11)); put(p3a, 'S', (20, 8))

# 3b (au milieu) : 4 cloches, 4 notes. Un GOUFFRE (3 rangées de large) coupe toute la salle : la cloche 3 et la porte sont de l'autre côté.
#     Il faut combler 3 cases d'une même colonne avec 3 blocs (chaque bloc poussé dans le gouffre tombe, comble sa case et fait un pont).
p3b = vide(); plume_bas_haut(p3b)
put(p3b, 'C', (12, 9))
for y in (10, 11): put(p3b, 'T', (11, y), (12, y), (13, y))
for y in (4, 5, 6):
    for x in range(2, 23): put(p3b, 'q', (x, y))                              # le gouffre
put(p3b, '3', (17, 2))                                                      # la cloche 3, au nord du gouffre
put(p3b, 'X', (17, 8), (14, 8), (20, 9))                                    # les 3 blocs (au sud)
put(p3b, '2', (5, 9)); put(p3b, '1', (5, 11)); put(p3b, '4', (20, 11))   # les cloches sont hautes (34 px) : loin du gouffre, sinon elles le chevauchent
put(p3b, 'j', (22, 8))                                                      # borne de remise à zéro (visible, pour le joueur)
put(p3b, 'V', (2, 11), (3, 11), (2, 10), (3, 10), (2, 9)); put(p3b, 'O', (3, 2)); put(p3b, 'B', (9, 2), (15, 2))   # pots regroupés à l'ouest, loin des blocs (pas de coin mort à l'est)

# 3c (la pointe) : « LE CHANT ENTRE LES PICS » = combinaison des cloches (3a) et du bloc (3b) + rapidité.
#     Deux BANDES DE PICS (colonnes 6-8 et 16-18) coupent la salle de haut en bas ; les cloches sont de part et d'autre.
#     Bande de GAUCHE = pics TOUJOURS sortis (un mur de pics) : on pousse le BLOC (10,6) dans le TROU (10,9) ; il tombe sur l'INTERRUPTEUR
#     qui dort au fond : le bouton s'enfonce et les pics de gauche rentrent dans le sol pour de bon.
#     Bande de DROITE = pics qui sortent et rentrent : on traverse au bon moment (rapidité).
#     Pas frustrant : des pics sortis renvoient juste sur la dernière case sûre ; les cloches justes RESTENT allumées.
#     La mélodie ouvre l'alcôve où se trouve la plume.
p3c = vide(); sol(p3c, 2, 22, 2, 3); sol(p3c, 2, 22, 5, 11); sol(p3c, 11, 13, 12, 13)
for x in (11, 12, 13): p3c[4][x] = 'D'
put(p3c, 'G', (12, 2)); put(p3c, 'V', (2, 2), (3, 2), (22, 2), (21, 2), (2, 3), (22, 3))
for y in range(5, 12):
    for x in (6, 7, 8, 16, 17, 18): put(p3c, 'Z', (x, y))                      # les deux bandes de pics
put(p3c, 'C', (12, 9))
for y in (10, 11): put(p3c, 'T', (11, y), (12, y), (13, y))
put(p3c, 'X', (10, 6)); put(p3c, 'q', (10, 9))                                 # le bloc, et un TROU avec un interrupteur au fond (3 poussées vers le bas)
put(p3c, '3', (3, 6)); put(p3c, '2', (4, 9)); put(p3c, '1', (14, 7)); put(p3c, '5', (21, 6)); put(p3c, '4', (20, 9))   # à mi-hauteur
put(p3c, 'V', (2, 11), (3, 11), (22, 11), (21, 11))

# --- PLUME 4 : « LES SENTINELLES ». Des statues de garde (^ v < >) surveillent les cases éclairées devant elles.
#     Le regard s'arrête aux obstacles. Repéré = un garde te ramène à l'entrée de la plume (bas de 4a).
def plume_ouverte(g):
    """Salle d'une plume ouverte en bas et en haut (pas de grille : les sentinelles suffisent)."""
    sol(g, 11, 13, 12, 13); sol(g, 11, 13, 0, 1)

# 4a (en bas) : leçon. Une sentinelle fixe surveille le passage ; on passe dans l'ombre du pilier (à droite).
p4a = vide(); plume_ouverte(p4a); sol(p4a, 2, 22, 2, 11)
for y in range(3, 8):
    for x in list(range(2, 7)) + list(range(14, 23)): p4a[y][x] = '#'
put(p4a, '>', (6, 5)); put(p4a, '#', (11, 4), (11, 5), (11, 6))
put(p4a, 'B', (3, 2), (21, 2)); put(p4a, 'V', (3, 11), (21, 11), (4, 8), (20, 8)); put(p4a, 'S', (8, 9), (16, 9))

# 4b : deux sentinelles qui tournent la tête (toutes les 2 s et toutes les 3 s) : observer le rythme, courir au bon moment.
p4b = vide(); plume_ouverte(p4b); sol(p4b, 6, 18, 2, 8); sol(p4b, 2, 22, 10, 11)
for x in (7, 17): p4b[9][x] = '.'
put(p4b, '^', (12, 6)); put(p4b, 'v', (12, 3))
put(p4b, 'V', (3, 11), (21, 11), (2, 10), (22, 10)); put(p4b, 'B', (9, 11), (15, 11))

# 4c : « LE BRUIT ». Une sentinelle (12,3) garde la PORTE du haut et son regard tombe tout droit sur le passage (le goulet des rangées 5-6) :
#      impossible de passer en douceur. De part et d'autre de la grande salle, un POT SONORE doré (lettre U : ondes dorées qui pulsent).
#      Le briser à la lance fait un grand bruit : une onde dorée traverse la salle, la sentinelle tourne la tête vers le pot (bulle « ? »)
#      pendant `duree_bruit` secondes ; le cône clignote juste avant qu'elle se retourne. Pendant ce temps le passage est libre : il faut
#      y courir, puis contourner la sentinelle par le côté (elle ne voit jamais derrière ni à côté d'elle quand elle regarde le passage).
#      (Un pot brisé revient quand la salle recommence : repéré = retour en bas de la salle.)
p4c = vide(); plume_ouverte(p4c); sol(p4c, 2, 22, 2, 4); sol(p4c, 11, 13, 5, 6); sol(p4c, 2, 22, 7, 11)
put(p4c, 'v', (12, 3))
put(p4c, 'U', (7, 7), (17, 7))     # les pots sont CONTRE le mur du garde (rangée 7, juste sous la cloison) : on comprend qu'il les entend
put(p4c, 'B', (3, 2), (21, 2)); put(p4c, 'S', (3, 8), (21, 8))
put(p4c, 'O', (3, 11), (21, 11))   # pas d'autres pots dans cette salle : les seuls pots sont les pots sonores dorés (aucune confusion possible)

# 4d (la pointe) : SALLE SOMBRE = COMBINAISON de tout. Deux sentinelles se font face et gardent le passage vers la plume (le goulet du milieu).
#     La flamme du brasero de gauche (14 s) fixe la sentinelle de GAUCHE (la seule assez proche pour la voir) ; le pot sonore de droite,
#     une fois brisé, fait tourner la tête de la sentinelle de DROITE pendant 3 s (la seule assez proche pour l'entendre).
#     Il faut donc : allumer à gauche, longer le bas (jamais vu) jusqu'au pot, le briser, puis COURIR au passage avant que la droite se retourne.
#     Un seul des deux ne suffit pas : l'autre sentinelle garde le milieu.
p4d = vide(); sol(p4d, 2, 22, 6, 11); sol(p4d, 11, 13, 12, 13); sol(p4d, 2, 22, 2, 4); sol(p4d, 12, 12, 5, 5)
put(p4d, '>', (7, 7)); put(p4d, '<', (17, 7)); put(p4d, 'L', (3, 10)); put(p4d, 'U', (21, 10)); put(p4d, 'G', (12, 3))
put(p4d, 'V', (3, 2), (21, 2), (2, 6), (22, 6))
for x in range(10, 15): put(p4d, 'T', (x, 4))
def retour_p4(n):   # repéré = retour au bas de l'écran où l'on est (case (12,12) de l'écran 4a, 4b, 4c ou 4d)
    return 'Vector2(1800, %d)' % (-224 * n + 194)
REPOS_P4 = 'plume4'                # une fois la plume obtenue, les sentinelles ne surveillent plus

# --- PLUME 5 : « LE PIVOT ». Un soleil (R) incrusté dans le mur lance un rayon de lumière. Les miroirs (M = /, N = \\)
#     pivotent d'un coup de lance. Il faut guider le rayon jusqu'au réceptacle (Y).
def plume_grille(g):
    """Écran de plume : ouvert en bas, grille D en haut."""
    sol(g, 2, 22, 2, 11); sol(g, 11, 13, 12, 13); sol(g, 11, 13, 0, 1)
    for x in (11, 12, 13): g[0][x] = 'D'; g[1][x] = 'D'

# 5a (leçon) : 1 miroir. Le rayon part vers le haut ; un coup de lance et il descend vers le réceptacle.
p5a = vide(); plume_grille(p5a)
put(p5a, 'R', (1, 4)); put(p5a, 'M', (17, 4)); put(p5a, 'Y', (17, 9))
put(p5a, 'V', (3, 11), (21, 11), (21, 2)); put(p5a, 'S', (6, 8)); put(p5a, 'B', (3, 2))

# 5b : « LE FAUX CHEMIN ». Au départ, le rayon file tout droit vers le réceptacle (rangée 5)... et s'écrase sur un
#      pilier deux cases avant lui : très tentant, mais sans issue (retourner le dernier miroir touché renvoie le
#      rayon dans le mur). Il faut repartir du PREMIER miroir : le faire descendre, longer la rangée 8 et remonter
#      à droite. Solution (vérifiée par Outils/verifier_miroirs.py, plan trouvé par recherche automatique) :
#      retourner (10,6) et (10,8). Les miroirs (10,5) et (11,6) sont des leurres.
p5b = vide(); plume_grille(p5b)
put(p5b, 'R', (1, 6)); put(p5b, 'Y', (21, 4)); put(p5b, '#', (8, 3))
# 4 miroirs bien ESPACÉS (le chemin de la lumière dessine un grand « S ») + 1 leurre à l'écart. Solution : A (8,6) et B (8,10) en « \\ », C (15,10) et D (15,4) en « / ».
# Au départ A est en « / » : le rayon monte et s'écrase sur le pilier (8,3). Retourner A, B et D (3 coups) ; « retourner le dernier miroir touché » échoue.
put(p5b, 'M', (8, 6), (8, 10), (15, 10), (4, 4)); put(p5b, 'N', (15, 4))
put(p5b, 'V', (2, 2), (3, 2), (21, 2), (3, 11), (2, 11)); put(p5b, 'O', (20, 8))   # statue loin des miroirs (elle collait le miroir (15,10)); put(p5b, 'B', (6, 2), (18, 2))

# 5c : le bloc COUPE le rayon. Au départ, le miroir est MAL RÉGLÉ : le rayon remonte et s'écrase contre le mur du haut.
#      Un coup de lance le fait descendre... et on le voit s'arrêter net sur le bloc (la leçon : un bloc arrête la lumière).
#      Pousser le bloc jusqu'au bouton (à droite) fait d'une pierre deux coups : le rayon passe ET la grille H s'ouvre.
p5c = vide(); plume_grille(p5c)
put(p5c, 'R', (1, 4)); put(p5c, 'M', (18, 4)); put(p5c, 'X', (18, 6)); put(p5c, 'P', (21, 6))
for x in range(15, 23): p5c[9][x] = '#'
for y in (10, 11): p5c[y][15] = '#'
for x in (17, 18, 19): p5c[9][x] = 'H'
put(p5c, 'Y', (18, 11))
put(p5c, 'V', (3, 11), (3, 2), (21, 2), (16, 11)); put(p5c, 'S', (8, 8)); put(p5c, 'B', (6, 10))

# 5d : SALLE SOMBRE, « LA BOUCLE ». Au départ, le rayon passe déjà par les 6 miroirs... mais il fait le tour
#      dans le MAUVAIS SENS et s'écrase sur le mur de droite. Le réceptacle (Y) attend dans le noir, au bout de la
#      rangée du bas, à côté du soleil : il faut faire tourner la boucle dans l'autre sens (3 miroirs à retourner,
#      pas ceux où le rayon meurt). Solution unique (vérifiée par Outils/verifier_miroirs.py) :
#      retourner (10,9), (16,9) et (7,9). Retourner « le dernier miroir touché » tourne en rond.
p5d = vide(); plume_grille(p5d)
put(p5d, 'R', (1, 6)); put(p5d, 'Y', (3, 9))
put(p5d, 'N', (10, 6), (16, 9), (16, 3), (7, 9)); put(p5d, 'M', (10, 9), (7, 3))
put(p5d, 'V', (2, 2), (3, 2), (22, 2), (21, 2), (22, 11), (21, 11))
put(p5d, 'S', (20, 6)); put(p5d, 'O', (13, 7))   # statue du coq déplacée par l'éditeur F2 (2026-12-05) : (18,11) -> (13,7)

# 5e (POINTE DE L'AILE) : le coq ne chante qu'au soleil. Dégager le bloc du rayon, régler 2 miroirs pour éclairer
#      la statue : elle chante. Rejouer la mélodie sur les cloches : l'alcôve s'ouvre -> FRAGMENT de l'aile gauche (W).
p5e = vide(); sol(p5e, 2, 22, 2, 11); sol(p5e, 11, 13, 12, 13)
for x in range(2, 23): p5e[4][x] = '#'   # mur du fond remonté d'une rangée (4 au lieu de 5) : 7 rangées de jeu au lieu de 6, la salle respire
for x in (11, 12, 13): p5e[4][x] = 'D'
# (plus de tapis sous le fragment : il se confondait avec lui ; c'est un halo doré qui le met en valeur)
put(p5e, 'W', (12, 2)); put(p5e, 'B', (9, 2), (15, 2))
# Le rayon : bloc à dégager (comme en 5c), puis 6 miroirs. Au départ, le rayon fait déjà le circuit... à l'envers et rate le coq.
# Solution UNIQUE (Outils/verifier_miroirs.py) : dégager le bloc, retourner (14,10), (18,10) et (18,8) ;
# « retourner le dernier miroir touché » tourne en rond. La stèle (12,9) porte l'énigme du coq.
put(p5e, 'R', (1, 10)); put(p5e, 'X', (3, 10))
# 4 miroirs aux 4 coins d'un grand rectangle (rayon : rangée 10 -> colonne 7 -> rangée 7 -> colonne 21 -> rangée 10 -> statue) (salle épurée : ni leurre ni pots).
# Solution (Outils/verifier_miroirs.py) : dégager le bloc, A (7,10) et B (7,7) en « / », C (21,7) en « \\ », D (21,10) en « / ». Départ : B et C faux (2 coups).
put(p5e, 'M', (7, 10), (21, 7), (21, 10)); put(p5e, 'N', (7, 7)); put(p5e, 'C', (15, 10))
put(p5e, '1', (5, 6)); put(p5e, '2', (16, 6)); put(p5e, '3', (4, 9)); put(p5e, '4', (9, 8))   # cloches réparties dans les 7 rangées, hors du chemin du rayon (rangées 7 et 10, colonnes 7 et 21)
put(p5e, 'I', (12, 9))
ENIGME_5E = "12 10 ! « Je dors dans la pierre jusqu'à l'aube. Qu'un rayon de soleil touche mon cœur, et je chanterai pour toi. »"

salles = [
    ('Vestibule', (0, 1), vest, (0.92, 0.97, 1.05), {'drapeau_cristal': 'vestibule_cristal', 'drapeau_porte': 'vestibule_cristal', 'drapeau_porte2': 'fragment_gauche',
        'niches': 'false', 'chemin_runes': 'PackedStringArray(%s)' % ', '.join('"%s"' % r for r in RUNES_VEST), 'drapeau_runes': 'vestibule_cristal'}),
    ('Entree', (0, 0), ent, (1.0, 0.96, 0.88), {'emblemes_tapis': 'PackedStringArray("11 5")'}),
    ('Epine1', (1, 0), e1, (0.86, 0.90, 0.96), {'drapeau_porte': 'plume1'}),
    ('Plume1', (1, -1), p1, (0.90, 0.96, 1.08), {'drapeau_plaque': 'p1_plaque', 'drapeau_porte': 'p1_plaque', 'drapeau_gemme': 'plume1'}),
    ('Epine2', (2, 0), e2, (0.86, 0.90, 0.96), {'drapeau_porte': 'plume2'}),
    ('Plume2a', (2, -1), p2a, (1.0, 1.0, 1.0), {'sombre': 'true', 'drapeau_braseros': 'p2_braseros', 'drapeau_porte': 'p2_braseros', 'braseros_feu': 'true'}),
    ('Plume2b', (2, -2), p2b, (1.08, 0.98, 0.86), {'drapeau_braseros': 'p2_barricades', 'drapeau_porte': 'p2_barricades', 'braseros_feu': 'true', 'drapeau_gemme': 'plume2'}),
    ('Epine3', (3, 0), e3, (0.86, 0.90, 0.96), {'drapeau_porte': 'plume3'}),
    ('Plume3a', (3, -1), p3a, (0.94, 1.02, 0.94), {'melodie': '132', 'drapeau_melodie': 'p3_chant1', 'drapeau_porte': 'p3_chant1'}),
    ('Plume3b', (3, -2), p3b, (0.93, 1.0, 0.95), {'melodie': '2413', 'drapeau_melodie': 'p3_chant2', 'drapeau_porte': 'p3_chant2', 'retour': 'Vector2(1400, -254)', 'passages': 'PackedStringArray("22 9 ! Frappe la borne : les blocs reprennent leur place et le gouffre se rouvre.")'}),
    ('Plume3c', (3, -3), p3c, (0.95, 1.02, 0.95), {'pics_doux': 'true', 'periode_pics': '2.8', 'colonnes_pics_fixes': 'PackedInt32Array(6, 7, 8)', 'trou_interrupteur': '10 9', 'melodie': '31524', 'drapeau_melodie': 'p3_chant3',
        'drapeau_porte': 'p3_chant3', 'drapeau_gemme': 'plume3'}),
    ('Epine4', (4, 0), e4, (0.86, 0.90, 0.96), {'drapeau_porte': 'plume4'}),
    ('Plume4a', (4, -1), p4a, (0.95, 0.92, 1.08), {'retour': retour_p4(1), 'drapeau_repos': REPOS_P4}),
    ('Plume4b', (4, -2), p4b, (0.96, 0.91, 1.08), {'retour': retour_p4(2), 'drapeau_repos': REPOS_P4,
        'periodes_sentinelles': 'PackedFloat32Array(2, 3)'}),
    ('Plume4c', (4, -3), p4c, (0.97, 0.92, 1.07), {'retour': retour_p4(3), 'drapeau_repos': REPOS_P4, 'duree_bruit': '3.0'}),
    ('Plume4d', (4, -4), p4d, (1.0, 1.0, 1.0), {'sombre': 'true', 'retour': retour_p4(4), 'drapeau_repos': REPOS_P4,
        'drapeau_gemme': 'plume4', 'duree_braseros': '14.0', 'duree_bruit': '3.6'}),
    ('Epine5', (5, 0), e5, (0.86, 0.90, 0.96), {}),
    ('Plume5a', (5, -1), p5a, (1.05, 1.0, 0.9), {'drapeau_rayon': 'p5_rayon1', 'drapeau_porte': 'p5_rayon1'}),
    ('Plume5b', (5, -2), p5b, (1.04, 0.99, 0.92), {'drapeau_rayon': 'p5_rayon2', 'drapeau_porte': 'p5_rayon2'}),
    ('Plume5c', (5, -3), p5c, (1.03, 0.98, 0.94), {'drapeau_plaque': 'p5_bouton', 'drapeau_porte2': 'p5_bouton',
        'drapeau_rayon': 'p5_rayon3', 'drapeau_porte': 'p5_rayon3'}),
    ('Plume5d', (5, -4), p5d, (1.0, 1.0, 1.0), {'sombre': 'true', 'drapeau_rayon': 'p5_rayon4', 'drapeau_porte': 'p5_rayon4'}),
    ('Plume5e', (5, -5), p5e, (1.08, 1.0, 0.88), {'chanteur_au_soleil': 'true', 'melodie': '3142', 'drapeau_melodie': 'p5_chant',
        'drapeau_porte': 'p5_chant', 'drapeau_gemme': 'fragment_gauche', 'passages': 'PackedStringArray("%s")' % ENIGME_5E}),
]

# --- AIDE GUIDÉE (Scripts/aide_guidee.gd) : la solution de chaque énigme en étapes (le marqueur doré montre le prochain geste).
#     Vocabulaire : voir l'en-tête de aide_guidee.gd. Les salles sans plan d'aide (4b : rythme des sentinelles) gardent l'ancien anneau doré.
from aide_etapes import aide, chemin_sur
def aide_4a():
    """Passage de 4a : plus court chemin hors du regard de la sentinelle (même géométrie que le jeu, Outils/simuler_sentinelles.py)."""
    try:
        import simuler_sentinelles as sim
        g, _ = sim.lire_salles()['Plume4a']
        vues = sim.cases_vues(g, [(s, sim.angle_a(c, 0, 0)) for s, c in sim.sentinelles(g)])
        return chemin_sur(g, vues, (12, 12), (12, 1)) + ['fin -']
    except Exception as erreur:
        print("aide 4a ignorée :", erreur)
        return None
AIDES = {
    'Vestibule': aide('frapper 12 7'),
    'Plume1': aide('pousser 12 10 haut 3', 'pousser 9 10 haut 1', 'pousser 15 10 haut 1', 'aller 12 3'),
    'Plume2a': aide('allumer 15 10', 'allumer 20 10', 'allumer 4 10', 'allumer 4 3', 'allumer 12 3', 'allumer 20 3'),
    'Plume2b': aide('bruler 7 10', 'allumer 3 8', 'bruler 17 5', 'allumer 21 9', 'aller 12 2'),
    'Plume3a': aide('chant', 'melodie'),
    'Plume3b': aide('chant', 'pousser 17 8 haut 2', 'pousser 14 8 droite 3', 'pousser 17 8 haut 3', 'pousser 20 9 gauche 3', 'pousser 17 9 haut 5', 'melodie'),
    'Plume3c': aide('chant', 'pousser 10 6 bas 3', 'melodie', 'aller 12 2'),
    'Plume4c': aide('aller 16 11', 'frapper 17 7 gauche', 'aller 12 4', 'aller 11 3', 'aller 11 1', 'fin -'),
    'Plume4d': aide('frapper 3 10', 'aller 20 11', 'frapper 21 10 gauche', 'aller 12 5', 'aller 12 3'),
    'Plume5a': aide('miroir 17 4 antislash'),
    'Plume5b': aide('miroir 8 6 antislash', 'miroir 8 10 antislash', 'miroir 15 4 slash'),
    'Plume5c': aide('miroir 18 4 antislash', 'pousser 18 6 droite 3'),
    'Plume5d': aide('miroir 10 9 antislash', 'miroir 16 9 slash', 'miroir 7 9 slash'),
    'Plume5e': aide('pousser 3 10 haut 1', 'miroir 7 7 slash', 'miroir 21 7 antislash', 'melodie', 'aller 12 2'),
}
if aide_4a(): AIDES['Plume4a'] = aide(aide_4a())
for _nom, _, _, _, _ex in salles:
    if _nom in AIDES: _ex['aide_etapes'] = AIDES[_nom]

depart = (200, 224 + 180)   # le joueur commence dans le vestibule (0,1)

out = '''[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://Scripts/world.gd" id="1"]
[ext_resource type="PackedScene" path="res://Scenes/room.tscn" id="2"]
[ext_resource type="PackedScene" path="res://Scenes/player.tscn" id="3"]

; FICHIER GÉNÉRÉ par Outils/generer_monde.py : modifie les plans là-bas, pas ici.
; AILE GAUCHE (en construction) : vestibule (0,1) -> entrée (0,0) -> épine horizontale (1..5, 0) avec 5 plumes qui montent.

[node name="World" type="Node2D"]
script = ExtResource("1")
'''
for nom, (gx, gy), g, c, ex in salles:
    out += '\n[node name="%s" parent="." instance=ExtResource("2")]\n' % nom
    if (gx, gy) != (0, 0): out += 'grille = Vector2i(%d, %d)\n' % (gx, gy)
    out += 'teinte = Color(%s, %s, %s, 1)\n' % c
    for k, v in ex.items():
        # Écrit sans guillemets : booléens, Vector2, tableaux et nombres à virgule (ex. 14.0).
        # ATTENTION : une mélodie comme "132" doit rester un TEXTE (sinon Godot ne la lit pas).
        brut = v in ('true', 'false') or v.startswith(('Vector2(', 'PackedFloat32Array(', 'PackedStringArray(', 'PackedInt32Array(')) or ('.' in v and v.replace('.', '').isdigit())
        out += ('%s = %s\n' % (k, v)) if brut else ('%s = "%s"\n' % (k, v))
    m = re.match(r'PlumeD?(\d)', nom)   # plumes de pierre gravées au mur = numéro de la plume (décor repris de la façade)
    if m:
        n = int(m.group(1))
        out += 'plumes_gravees = %d\n' % n
        if not nom.startswith('PlumeD') and n != 5: out += 'sol_style = "%s"\n' % {1: 'sable', 2: 'suie', 3: 'notes', 4: 'nuit', 5: 'gris'}[n]   # sol propre à chaque plume (Outils/traiter_lot4.py)
        # les plumes gravées deviennent dorées quand la plume de la colonne est ramassée (la 5e = le fragment)
        out += 'drapeau_plumes_gravees = "%s"\n' % (('%s%d' % (PREFIXE, n)) if n < 5 else FRAGMENT)
    if nom.startswith(('Vestibule', 'Entree', 'Epine')): out += 'sol_style = "moussues"\n'   # halls et épines : sol propre à chaque aile
    if nom.startswith('Epine'): out += 'fenetres = true\n'   # épine = le rempart de la façade : fenêtres en arche
    out += 'layout = %s\n' % sortie(g)
out += '''
[node name="Player" parent="." instance=ExtResource("3")]
position = Vector2(%d, %d)

[node name="Camera2D" type="Camera2D" parent="."]
''' % depart
open(os.path.join(RACINE, 'Scenes', 'world.tscn'), 'w', encoding='utf-8').write(out)
print("world.tscn écrit :", [s[0] for s in salles])
