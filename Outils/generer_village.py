"""Outil de développement : écrit Scenes/village.tscn (carte extérieure) à partir des plans ci-dessous.
Usage : python3 Outils/generer_village.py [apercu.png]
  - sans argument : écrit Scenes/village.tscn
  - avec un nom de fichier : écrit AUSSI un aperçu image de tous les écrans (même logique que Scripts/exterieur.gd)
Lettres des plans : voir l'en-tête de Scripts/exterieur.gd. Un écran = 25 x 14 cases.

CARTE EN FORME DE COQ DEBOUT (ailes déployées vers le haut) :
           x=1                x=2                  x=3
  y=0   Temple aile G      PARVIS (tête)       Temple aile D          <- ailes
  y=1   Verger             Grand chemin (cou)  Terrain de la Garde
  y=2   Village ouest      PLACE DU COQ        Village est (caserne)  <- corps
  y=3   Maison du héros    Rivière + pont      Ferme                  <- pattes
  y=4                      Route du Sud                               <- queue (barrée jusqu'à la fin de l'épreuve)
Intérieurs : rangée 5 de la grille (RÈGLE : aucun écran en y=4 sauf (2,4)).
Chaque plan est complété par `finaliser(g, sorties)` : les sorties sont creusées (chemin + arbres retirés) et TOUS les autres
bords sont fermés par des buissons. `Outils/verifier_carte.py` contrôle que les bords et les portes sont cohérents.
"""
import copy
import os
import sys

W, H = 25, 14
RACINE = os.path.join(os.path.dirname(__file__), "..")


def vide(): return [['.'] * W for _ in range(H)]
def put(g, c, *pts):
    for (x, y) in pts: g[y][x] = c
def maison(g, c, x, y):
    """Une maison du pack Village Top Down (N, T, R : 5x3 ; M, S, L : 8x3). On donne la même position qu'avant : la porte (colonne 2 de la maison, rangée du bas) est en (x+2, y+4)."""
    put(g, c, (x, y + 2))
def grande(g, x, y):
    """La caserne K (8x3, porte en colonne 2) : porte en (x+3, y+4) comme avant."""
    put(g, 'K', (x + 1, y + 2))
def chemin(g, x0, x1, y0, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): g[y][x] = ':'

# --- Emprises des objets (même table que Scripts/exterieur.gd::OBJETS_G) : sert à retirer/fermer proprement ---
EMPRISES = {'A': (3, 3), 'a': (3, 3), 'P': (3, 3), 'r': (1, 1), 'W': (2, 2), 'e': (2, 1), 'j': (1, 2), 'b': (1, 1), 'B': (1, 1), 'o': (1, 1),
            'x': (1, 1), 'n': (1, 1), 'u': (1, 1), 'z': (1, 1), 'C': (6, 2), 'D': (6, 2), 'V': (3, 1), 'X': (3, 1), 'E': (3, 2), 'Q': (3, 3), '~': (1, 1),
            'f': (1, 1), 'g': (1, 1), 'w': (1, 1), '6': (2, 1), '7': (2, 1), 'I': (2, 1), '%': (2, 1), '8': (1, 1), '9': (2, 1), '0': (1, 1), '#': (1, 1),
            '<': (1, 1), '>': (1, 1), '[': (2, 1), '^': (1, 1), ']': (1, 1)}
NON_BLOQUANTS = set('fgw=^]')          # fleurs et pont : on marche dessus
def emprise(c):
    if c in TAILLES_MAISONS: return TAILLES_MAISONS[c]
    return EMPRISES.get(c)
def cases_objet(g, x, y):
    t = emprise(g[y][x])
    return [(x + i, y + j) for j in range(t[1]) for i in range(t[0])] if t else []
def degager_zone(g, x0, x1, y0, y1):
    """Retire de la zone tout objet (arbre, fleur, maison...) qui la touche, même par un seul coin."""
    for y in range(H):
        for x in range(W):
            if emprise(g[y][x]) and any(x0 <= cx <= x1 and y0 <= cy <= y1 for (cx, cy) in cases_objet(g, x, y)):
                g[y][x] = '.'
def ouvrir(g, cote, prof=None):
    """Creuse une SORTIE : un chemin de 3 cases de large qui traverse le bord `cote` (N, S, E ou O) sur `prof` cases."""
    if cote == 'N':   z = (11, 13, 0, (9 if prof is None else prof) - 1)
    elif cote == 'S': z = (11, 13, 14 - (6 if prof is None else prof), 13)
    elif cote == 'E': z = (25 - (12 if prof is None else prof), 24, 6, 8)
    else:             z = (0, (12 if prof is None else prof) - 1, 6, 8)
    if cote in 'EO':   # on ne retire pas la rangée 6 (c'est là que les maisons ont leur porte), sauf au bord de l'écran
        degager_zone(g, z[0], z[1], 7, 8)
        degager_zone(g, 23 if cote == 'E' else 0, 24 if cote == 'E' else 1, 6, 6)
    else:
        degager_zone(g, *z)
    chemin(g, *z)
def fermer_bords(g, sorties, deja=()):
    """Ferme par un buisson toute case du bord de l'écran qui n'est ni une sortie ni déjà bloquée (sinon le héros sortirait de la carte)."""
    bloque = set(deja)
    for y in range(H):
        for x in range(W):
            for c in cases_objet(g, x, y):
                if g[y][x] not in NON_BLOQUANTS: bloque.add(c)
    ouvertes = set()
    if 'N' in sorties: ouvertes |= {(x, 0) for x in (11, 12, 13)}
    if 'S' in sorties: ouvertes |= {(x, H - 1) for x in (11, 12, 13)}
    if 'E' in sorties: ouvertes |= {(W - 1, y) for y in (6, 7, 8)}
    if 'O' in sorties: ouvertes |= {(0, y) for y in (6, 7, 8)}
    for y in range(H):
        for x in range(W):
            if (x in (0, W - 1) or y in (0, H - 1)) and (x, y) not in bloque and (x, y) not in ouvertes:
                g[y][x] = 'b'
def cases_relief(terrasses=(), escaliers=()):
    """(cases bloquantes, cases couvertes) des terrasses : même règle que Scripts/exterieur.gd::_poser_relief."""
    solides, couvertes = set(), set()
    for ligne in terrasses:
        x0, y0, w, h = (int(v) for v in ligne.split())
        for j in range(h):
            for i in range(w):
                couvertes.add((x0 + i, y0 + j))
                if i == 0 or i == w - 1 or j == 0 or j >= h - 2: solides.add((x0 + i, y0 + j))
    for ligne in escaliers:
        x0, y0 = (int(v) for v in ligne.split())
        for j in range(4):
            for i in range(2):
                solides.discard((x0 + i, y0 + j)); couvertes.add((x0 + i, y0 + j))
    return solides, couvertes
def nettoyer_arbres(g, couvertes=()):
    """Retire les arbres 3x3 qui gênent : sur un chemin, dans l'eau, sur une terrasse, débordant de l'écran ou chevauchant une maison/un objet plein."""
    occupe = set(couvertes)
    for y in range(H):
        for x in range(W):
            c = g[y][x]
            if emprise(c) and c not in 'AaP' and c not in NON_BLOQUANTS and c != 'b':
                occupe |= set(cases_objet(g, x, y))
    for y in range(H):
        for x in range(W):
            if g[y][x] in 'AaP':
                cases = cases_objet(g, x, y)
                if x + 3 > W or y + 3 > H or any(cx >= W or cy >= H or (cx, cy) in occupe or g[cy][cx] in ':~=' for cx, cy in cases):
                    g[y][x] = '.'
def finaliser(g, sorties, profondeurs=None, terrasses=(), escaliers=()):
    """Dernière étape d'un écran extérieur : sorties creusées, arbres gênants retirés, décors retirés sous les maisons, bords fermés (sauf sous une terrasse)."""
    solides_ter, couvertes_ter = cases_relief(terrasses, escaliers)
    for c in sorties: ouvrir(g, c, (profondeurs or {}).get(c))
    degager_maisons(g)
    nettoyer_arbres(g, couvertes_ter)
    fermer_bords(g, sorties, couvertes_ter)
    if COLLINES_NATURELLES: casser_collines(g, terrasses, escaliers)
# COLLINES NATURELLES : buissons et rochers aux coins du dessus et au pied des collines, pour briser leur silhouette de plateau rectangulaire.
# Remettre False pour revenir aux collines nues.
COLLINES_NATURELLES = True
def casser_collines(g, terrasses, escaliers):
    _, couv = cases_relief(terrasses, escaliers)
    def libre(x, y): return 0 <= x < W and 0 <= y < H and g[y][x] == '.' and (x, y) not in couv and (x, y) not in {(x + 0, y + 0)} and all(g[yy][xx] != ':' for yy in range(max(0, y - 1), min(H, y + 2)) for xx in range(max(0, x - 1), min(W, x + 2)))
    for k, ligne in enumerate(terrasses):
        x0, y0, w, h = (int(v) for v in ligne.split())
        esc = [tuple(int(v) for v in e.split()) for e in escaliers]
        loin = lambda x, y: all(abs(x - ex) > 2 or not (ey - 1 <= y <= ey + 5) for ex, ey in esc)
        # dessus : buissons aux deux coins du plateau (cases marchables, hors escalier), un rocher plus loin
        for (x, y, c) in [(x0 + 1, y0 + 1, 'b'), (x0 + w - 2, y0 + 1, '^'), (x0 + w - 2, y0 + h - 3, '<'), (x0 + 2, y0 + h - 3, ']')]:
            if 0 <= x < W and 0 <= y < H and g[y][x] == '.' and loin(x, y): g[y][x] = c
        # pied : buisson / rocher sous la falaise (rangée juste dessous), décalés pour que le bord ne soit pas une ligne droite
        for (x, y, c) in [(x0 + 1 + k % 2, y0 + h, 'b'), (x0 + w - 3, y0 + h, '<'), (x0 + w, y0 + h - 2, '>'), (x0 - 1, y0 + h - 3, 'b')]:
            if libre(x, y) and loin(x, y): g[y][x] = c
def sortie(g): return 'PackedStringArray(' + ', '.join('"' + ''.join(r) + '"' for r in g) + ')'


# --- PLACE DU COQ (2,2) : cœur du village. Statue du coq au centre, puits, marché, deux maisons.
#     Sorties : nord (grand chemin vers le temple), ouest (village ouest), est (village est, caserne).
#     Tant que les écrans voisins n'existent pas, les sorties sont fermées par des buissons (b).
place = vide()
chemin(place, 11, 13, 0, 4)                 # vers le nord
chemin(place, 0, 5, 6, 8)                   # vers l'ouest
chemin(place, 19, 24, 6, 8)                 # vers l'est
for y in range(H):                          # la place : un grand ovale de terre autour de la statue
    for x in range(W):
        if ((x - 12) / 7.6) ** 2 + ((y - 7) / 3.7) ** 2 <= 1.0: place[y][x] = ':'
chemin(place, 4, 5, 6, 6); chemin(place, 19, 20, 6, 6)   # devant les portes des maisons
# Bordure d'arbres en haut et en bas, ouverture au nord (colonnes 10-14) : faite plus bas par bordure() (définie après)
# Côtés : arbres, ouvertures ouest/est (rangées 6-8)
for (x, y) in [(0, 2), (0, 4), (0, 9), (23, 2), (23, 4), (23, 9)]:
    put(place, 'P' if y == 4 else 'A', (x, y))
put(place, 'b', (0, 11), (1, 11), (23, 11), (24, 11))
# Sortie nord provisoirement fermée (l'écran voisin n'existe pas encore) ; ouest et est sont ouvertes
# Maisons (portes en bas : colonnes 4 et 20)
maison(place, 'M', 3, 2); maison(place, 'T', 18, 2)   # maisons 7x4 : portes en (5,6) et (20,6)
# Statue du coq au centre, bannières de part et d'autre
put(place, 'Q', (11, 4))   # girouette 3x3 au centre
# Marché (en bas à gauche) et puits (en bas à droite)
# DEVANTURE DE LA BOUTIQUE (maison de gauche) : enseigne au-dessus de la porte, tonneau de pommes, caisse de légumes, panier d'oeufs
put(place, '1', (5, 4)); put(place, '4', (6, 7))   # enseigne au-dessus de la porte + caisse de légumes CONTRE le mur (le panier d'oeufs flottait au milieu du chemin : retiré)
put(place, 'W', (18, 9)); put(place, 'o', (21, 10))
# Fleurs (f tournesol, g fleur rouge, w marguerite) : par petits massifs
put(place, 'f', (8, 2), (9, 3), (16, 3), (22, 9), (10, 11))
put(place, 'g', (15, 2), (14, 11), (8, 3), (2, 6), (7, 5), (17, 4), (21, 5))
put(place, 'w', (9, 2), (16, 2), (2, 10), (3, 11), (15, 11), (11, 11), (22, 10), (2, 2), (7, 4), (22, 5))
# PLACE PAVÉE : un ovale de dalles (`;`) autour de la girouette, entouré par la terre du chemin
for _y in range(H):
    for _x in range(W):
        if place[_y][_x] == ':' and ((_x - 12) / 5.6) ** 2 + ((_y - 6.6) / 2.7) ** 2 <= 1.0: place[_y][_x] = ';'
# Animaux : 3 poules (c blanche, h rousse) qui picorent sur la place, un chat qui dort devant la maison, un chien
animaux_place = ['c 9 9', 'c 15 10', 'h 14 4', 'k 6 7', 'd 17 8']

TAILLES_MAISONS = {'M': (8, 3), 'N': (5, 3), 'T': (5, 3), 'R': (5, 3), 'S': (8, 3), 'L': (6, 3), 'K': (8, 3), 'U': (7, 3), 'F': (25, 12), 'G': (25, 12), 'J': (25, 12), 'H': (25, 12)}   # F G J H = façades des entrées du donjon (25x12 cases, images Gemini, collées en haut de l'écran)

def parcelle(g, x0, y0, x1, y1, porte=(), cote='S'):
    """Une PARCELLE clôturée par une haie de buissons (comme les jardins de Kakariko) : rectangle x0..x1 / y0..y1, avec une OUVERTURE (`porte` = colonnes ou rangées laissées vides)."""
    degager_zone(g, x0, x1, y0, y1)
    for x in range(x0, x1 + 1):
        for y in (y0, y1):
            if not (cote in 'SN' and y == (y1 if cote == 'S' else y0) and x in porte): g[y][x] = 'b'
    for y in range(y0, y1 + 1):
        for x in (x0, x1): g[y][x] = 'b'

def degager_maisons(g):
    """Retire du plan tout décor (fleurs, tonneaux...) posé SOUS une maison."""
    for y in range(H):
        for x in range(W):
            if g[y][x] in TAILLES_MAISONS:
                w, h = TAILLES_MAISONS[g[y][x]]
                for dy in range(h):
                    for dx in range(w):
                        if (dx, dy) != (0, 0) and x + dx < W and y + dy < H and g[y + dy][x + dx] not in ':1':
                            g[y + dy][x + dx] = '.'

def bordure(g, haut=True, bas=True, trou=None):
    """Forêt en haut et en bas : une rangée d'arbres ronds 3x3 (vert, roux, fleuri). Les sorties sont creusées ensuite par ouvrir() (`trou` n'est plus utilisé)."""
    for k, x in enumerate(range(0, 22, 3)):
        if haut: put(g, 'AaPa'[k % 4], (x, 0))
        if bas: put(g, 'aPAa'[k % 4], (x, 11))
    put(g, 'b', (24, 12), (24, 13), (24, 0), (24, 1), (24, 2))


bordure(place)   # (la place est construite plus haut ; sa forêt est posée ici ; les sorties N/O/E/S sont creusées par finaliser)

# --- VILLAGE OUEST (1,2) : deux maisons au nord, un coin potager/marché au sud.
#     Entrée par l'est (la place). L'ouest mène à la ferme (pas encore construite) : fermé par des buissons.
ouest = vide()
chemin(ouest, 3, 24, 6, 8)                                  # (l'ouest est fermé : pas de chemin jusqu'au bord)
chemin(ouest, 4, 5, 6, 6); chemin(ouest, 16, 17, 6, 6)       # devant les portes
bordure(ouest)
maison(ouest, 'M', 3, 2); maison(ouest, 'R', 15, 2)   # portes en (5,6) et (17,6) ; le couloir nord/sud (colonnes 11-13) reste libre
for (x, y) in [(0, 2), (0, 4), (21, 2), (23, 4), (0, 10), (22, 10)]:
    put(ouest, 'A' if x % 2 == 0 else 'a', (x, y))
put(ouest, 'P', (8, 2), (18, 3))
put(ouest, 'j', (9, 5), (21, 5))
put(ouest, 'f', (2, 6 - 1), (7, 4), (19, 5), (3, 11)); put(ouest, 'g', (8, 5), (10, 3), (20, 4), (6, 11), (5, 10))
put(ouest, 'w', (2, 5), (11, 4), (18, 5), (4, 10), (21, 12))
# PARCELLES : un jardinet à côté de la maison rouge (fleurs + bac) et un POTAGER RANGÉ au sud-est (rangées de fleurs-légumes)
parcelle(ouest, 20, 2, 23, 5, porte=(21, 22), cote='S')
put(ouest, 'f', (21, 3)); put(ouest, 'g', (22, 3)); put(ouest, '7', (21, 4))
parcelle(ouest, 15, 9, 22, 12, porte=(18, 19), cote='N')
for _x in range(16, 22):
    ouest[10][_x] = 'f' if _x % 2 == 0 else 'g'
    ouest[11][_x] = 'w' if _x % 2 == 0 else 'f'
pnjs_ouest = [
    "Woman 10 9 haut | Colette | [q_pommes_pris&!q_pommes_rendu] Ce n'est pas moi qui ai pris les pommes, je te le jure ! ## [q_panier_rendu] Merci encore pour mon panier ! Tu es aussi serviable que ton père. ## [q_panier_trouve] Mon panier de linge ! Et pas une chaussette de perdue ! // Tiens, tu l'as bien mérité : des rubis, et un insigne de ma collection. >> q_panier_rendu,rubis:60,insigne_q_colette ## [q_panier_pris] Mon panier de linge a disparu ! Va voir Tom : il traîne toujours avec les gamins du village, il a dû en voir passer un avec du linge. ## Oh, tu es la nouvelle recrue ! Tout le village parle de ton épreuve. // Dis-moi... mon panier de linge a disparu de la corde, et je n'y crois pas : ce n'est pas le vent, il y a trop de chaussettes en moins ! // Va voir Tom, le petit : il traîne toujours avec les gamins du village. >> q_panier_pris",
    "OldMan 9 7 droite | Vieux Gaspard | [serment_fait] Alors, petit garde ? Le masque de Keaton te protégeait déjà quand tu étais haut comme trois pommes. ## [q_pommes_pris&!q_pommes_rendu] Les pommes d'Anselme ? C'est Bastien, j'en mettrais ma main au feu ! ## [fragment_gauche] Une aile entière... Ton père a failli abandonner devant la quatrième plume, tu sais. // Lui, il garde le royaume à Cocorico, maintenant. Il serait fier de toi. Moi aussi, petit. ## [plume3] Tu as réveillé le chant du coq, alors ? // Les cloches ne mentent jamais : écoute bien avant de frapper. ## Le coq chante chaque aube depuis mille ans. // S'il se taisait un jour, le royaume tremblerait. // J'ai bien connu ton père avant qu'il parte garder le mont du Péril à Cocorico. // Ça me rappelle le masque de Keaton qu'il t'avait offert, quand tu étais haut comme ça. Tu ne le quittais plus, c'était la mode à l'époque !",
    "Boy 20 8 gauche | Tom | [serment_fait] Tu portes de l'or ! Quand je serai grand, je serai garde aussi ! // Mais d'abord, je dois grandir. ## [q_pot_rendu] Mon pot de fleurs trône sur ma fenêtre, grâce à toi ! // Quand je serai grand, je serai garde aussi ! Mais d'abord, je dois grandir. // Un conseil : n'embête pas les poules. Elles se vengent. ## [q_pot_trouve] Mon pot de fleurs ! Maman ne me grondera pas ! // Quoi, il y avait aussi des bouts de linge qui menaient vers l'est ? Alors le panier de Colette est là-bas ! // Tiens, pour toi : des rubis, et un insigne que j'avais trouvé. >> q_pot_rendu,rubis:30,insigne_q_tom ## [q_pot_pris] Cherche les morceaux de linge qu'ils ont semés dans l'allée de la Forteresse, ils ont filé vers l'ouest ! Ils auront caché mon pot dans le bois, derrière les ronces. Tu as ton épée : les ronces, ça se coupe ! ## [q_panier_pris] Le panier de Colette ? C'est la bande à Léo ! Ils jouaient aux fantômes avec son linge... // Et ils ont caché le pot de fleurs de Maman, par la même occasion ! // Suis les morceaux de linge qu'ils ont semés dans l'allée de la Forteresse : ils sont partis vers l'ouest, derrière les ronces. >> q_pot_pris ## Chut ! Je joue aux fantômes. // Si tu cherches une aventure, va voir Colette : elle a l'air bien embêtée.",
    # ODETTE : plus de légumes (le jardin ne sert qu aux fleurs)
    "Villager 14 9 bas | Cuisinière Odette | [q_plat_rendu] Le gratin de la caserne était parfait, grâce à toi ! ## [q_plat_pris] Vite ! Le gratin refroidit : porte-le au soldat Gilles, à la caserne, à l'est de la place ! ## Ah, petit ! Le gratin de la caserne vient de sortir du four : il doit être mangé chaud ! // Porte-le au soldat Gilles. Mais cours : dans une minute et demie, il sera froid ! >> q_plat_pris,livraison",
]
animaux_ouest = ['c 6 10', 'h 20 7', 'c 16 8']

# --- LA PROPRIÉTÉ (-1,4) : au bout d'un SENTIER de 2 écrans (Sentier1 (1,4) puis Sentier2 (0,4)) au sud de chez Maman : un coin isolé dans les bois. Un écran avec une grande maison (vide, à décorer) et un GRAND JARDIN à cultiver
#     (façon Stardew Valley). Le terrain est infesté de GOBELINS : le vendeur (sur la place, devant la boutique) demande 4000 rubis, mais une fois les monstres battus
#     (drapeau « terrain_nettoye ») le prix tombe à 200 (Scripts/achat_maison.gd). La porte de la maison est fermée tant qu'elle n'est pas achetée.
prop = vide()
chemin(prop, 4, 24, 7, 8)                       # chemin d'entrée (est) jusqu'au petit jardin de fleurs (ouest)
chemin(prop, 10, 12, 6, 6)                      # devant la porte de la maison
bordure(prop)
maison(prop, 'M', 9, 2)                         # la maison, AU MILIEU : porte en (11,6)
# petit JARDIN DE FLEURS clôturé (lettre # = clôture raccordée) : 5 x 2 parcelles ; entrée par le bas (colonnes 4 à 6)
for x in range(2, 9): put(prop, '#', (x, 3))
for x in (2, 3, 7, 8): put(prop, '#', (x, 6))
for y in (4, 5): put(prop, '#', (2, y), (8, y))
# BACS À FLEURS de chaque côté de la porte et un PARTERRE de fleurs à l'est de la maison
put(prop, 'I', (9, 7), (13, 7)); put(prop, '7', (18, 3), (21, 3)); put(prop, '6', (14, 3))   # 'I' = bacs à fleurs VIDES de chaque côté de la porte : on y plante ses fleurs (export bacs)
for _y, _l in ((4, 'f'), (5, 'g'), (6, 'w')):
    for _x in range(18, 23): put(prop, 'fgw'[(_x + _y) % 3] if _l else _l, (_x, _y))
put(prop, 'W', (15, 10)); put(prop, 'o', (19, 9), (21, 9)); put(prop, 'x', (22, 10))
put(prop, 'n', (9, 9))                                       # panneau du jardin
put(prop, 'f', (4, 9), (13, 9), (6, 10)); put(prop, 'g', (7, 9), (11, 10)); put(prop, 'w', (3, 10), (17, 9))
put(prop, 'A', (22, 11)); put(prop, 'P', (0, 4)); put(prop, 'a', (0, 8))
# TERRAIN REMIS EN ÉTAT (drapeau « terrain_nettoye », appliqué au chargement de l'écran) : brouette neuve, boîte aux lettres, banc, bois, arrosoir.
prop_revele = copy.deepcopy(prop)
put(prop_revele, 'm', (23, 7)); put(prop_revele, 'l', (11, 9)); put(prop_revele, 'k', (9, 3)); put(prop_revele, 'i', (17, 5))
# TERRAIN ENVAHI (avant) : ronces, mauvaises herbes, vieille brouette, panneau penché.
put(prop, 'y', (4, 11), (7, 11)); put(prop, 'c', (1, 4), (1, 9), (12, 11), (23, 9), (1, 12))
put(prop, 't', (0, 6), (14, 11), (19, 11), (16, 12)); put(prop, 'p', (9, 9))
jardin_prop = ["3 4 5 2"]                                    # 5 x 2 = 10 parcelles : on n'y plante que des FLEURS (bouquets pour la maison)
ennemis_prop = ["gobelin 5 9", "gobeline 9 9", "gobelin 15 9", "gobeline 21 8", "gobelin 3 8", "chef_gobelin 18 8"]   # que des gobelins (les plantes carnivores sont retirées)
pnjs_prop = []
pnjs_place = ["Vendeur 8 7 bas | Le vendeur | [maison_achetee] Alors, ça te plaît, ta maison ? Prends soin du jardin ! ## [terrain_nettoye] Tu as chassé tous les gobelins ?! Je ne m'y attendais pas... // Je n'aurais jamais pu la vendre sans toi, je te fais un prix d'ami : je te la laisse à 200 ! >> vendeur_calme ## Psst ! Je vends ma maison, au bout du sentier, au sud de chez Maman : 4000 rubis ! // Mais personne n'en veut : une bande de gobelins campe devant la porte. // Si quelqu'un les chassait, je lui ferais un prix d'ami. | maison"]
animaux_prop = []


# --- LE SENTIER (1,4) puis (0,4) : deux écrans de sous-bois qui mènent à la propriété (isolée, à l'ouest de chez Maman). Entrée par le nord de Sentier1.
sentier1 = vide()
chemin(sentier1, 11, 13, 0, 5); chemin(sentier1, 0, 13, 6, 8)
bordure(sentier1)
for k, x in enumerate((0, 3, 6)): put(sentier1, 'AaP'[k], (x, 2))
for k, x in enumerate((15, 18, 21)): put(sentier1, 'aPA'[k], (x, 1 + (k % 2) * 3))
put(sentier1, 'n', (9, 5)); put(sentier1, 'u', (3, 9), (16, 9)); put(sentier1, 'r', (7, 10), (14, 10), (20, 7))
put(sentier1, 'b', (1, 10), (10, 10), (18, 9), (23, 9), (9, 2), (13, 10)); put(sentier1, 'B', (5, 9), (21, 6))
put(sentier1, 'g', (8, 9), (15, 5), (4, 5)); put(sentier1, 'w', (11, 9), (2, 10), (19, 10), (17, 5)); put(sentier1, 'f', (22, 8), (6, 10))
sentier2 = vide()
chemin(sentier2, 0, 24, 6, 8)
bordure(sentier2)
for k, x in enumerate((3, 6, 9)): put(sentier2, 'PaA'[k], (x, 2))
for k, x in enumerate((15, 18, 21)): put(sentier2, 'APa'[k], (x, 1 + (k % 2) * 3))
put(sentier2, 'u', (12, 4), (5, 9)); put(sentier2, 'r', (13, 10), (21, 9))
put(sentier2, 'b', (1, 9), (8, 10), (11, 9), (17, 9), (23, 5), (0, 4), (4, 10)); put(sentier2, 'B', (14, 5), (6, 9))
put(sentier2, 'w', (4, 5), (10, 5), (16, 10), (22, 10)); put(sentier2, 'g', (12, 9), (19, 5), (2, 9)); put(sentier2, 'f', (7, 5), (20, 9))
passages_sentier1 = ["9 6 ! Un vieux panneau : « Terrain à vendre. Voir le vendeur. Bien isolé. »"]
animaux_sentier = ['c 6 7']
pnjs_sentier2 = ["Ermite 12 5 bas | L'ermite | [secret_insigne_er1] Alors, ce petit trésor ? Les ronces gardent bien leurs secrets. // Je t'offrirais bien un champignon... mais ils sont tous à moi. Hi hi ! ## [terrain_nettoye] Plus un monstre au bout du sentier, merci ! // Pour te remercier, un secret : regarde au nord-ouest du sentier, tout contre les buissons, là où brillent de petites paillettes dorées. // Une touffe de ronces épaisses y cache un trésor. Coupe-les à l'épée ! ## Hé hé ! Un visiteur dans mon sous-bois ! // Les gens vont à la propriété sans me dire bonjour. // Un conseil, petit garde : regarde au nord-ouest du sentier, tout contre les buissons. // Une touffe de ronces épaisses y cache un trésor. Coupe-les à l'épée ! // Et méfie-toi des gobelins : ils sont plus gentils qu'ils en ont l'air... un peu."]

# --- VILLAGE EST (3,2) : la CASERNE de la garde royale (bâtiment beige au nord, bannières rouges).
#     Entrée par l'ouest (la place). L'est mène à la maison du héros (pas encore construite) : fermé.
est = vide()
chemin(est, 0, 21, 6, 8)                                      # (l'est est fermé)
chemin(est, 17, 19, 6, 6)                                     # devant la porte de la caserne
bordure(est)
grande(est, 15, 2); put(est, 'j', (8, 3), (14, 3))        # caserne 7x4 : porte en (18,6) ; le couloir nord/sud (colonnes 11-13) reste libre
put(est, 'o', (6, 3), (6, 4), (18, 3), (19, 4))
for (x, y) in [(0, 2), (0, 4), (2, 9), (22, 2), (22, 9), (20, 11)]:
    put(est, 'A' if y % 4 == 0 else 'a', (x, y))
put(est, 'P', (3, 2), (21, 5))
put(est, 'g', (9, 5), (16, 5), (13, 10), (2, 6)); put(est, 'f', (7, 5), (17, 4), (12, 11))
put(est, 'w', (8, 4), (15, 4), (14, 10), (23, 10), (1, 7))
# PARCELLE de la caserne : bûcher et réserve rangés (bûches, jarres, bacs, échelle), ouverte vers la route
parcelle(est, 15, 9, 22, 12, porte=(18, 19), cote='N')
put(est, '6', (16, 10), (18, 10)); put(est, '8', (20, 10), (21, 10))
put(est, '7', (16, 11), (18, 11)); put(est, '9', (20, 11))
pnjs_est = [
    "KnightGold 16 7 gauche | Capitaine Aubrac | [serment_fait] Garde du royaume ! Tu portes l'armure du roi, et le village entier est fier de toi. // Ton père saura bientôt ce que tu as accompli. La route du sud t'attend, le jour où tu voudras partir. ## [fin_paix&voie_sagesse] Recrue ! Le Gardien de la Forteresse m'a parlé de toi. // Tu as déjoué ses énigmes sans lever ton épée : il faut plus de courage pour comprendre que pour frapper. // Suis-moi dans la caserne : un garde se fait adouber devant le bouclier royal. >> serment ## [fin_paix] Recrue ! Le Gardien de la Forteresse m'a parlé de toi. // Tu as baissé ton épée devant lui... Il faut plus de courage pour cela que pour frapper. // Suis-moi dans la caserne : un garde se fait adouber devant le bouclier royal. >> serment ## [fin_combat] Recrue ! Le Gardien de la Forteresse m'a parlé de toi. // Tu l'as vaincu en l'observant, sans colère. C'est ainsi que se bat un garde. // Suis-moi dans la caserne : un garde se fait adouber devant le bouclier royal. >> serment ## [fragment_gauche] Une aile complète ! Je n'y croyais plus. // Mais ce n'est que la moitié du blason : l'aile droite t'attend, et au centre, l'épreuve finale. // Repose-toi, recrue. Tu l'as mérité. ## [capitaine_vu] Alors, cette épreuve ? La Forteresse est au nord du village. // Souviens-toi : observer, réfléchir, et frapper seulement ce qui doit l'être. ## Te voilà enfin, recrue ! L'épreuve d'adoubement t'attend à la Forteresse, au nord du village. // Deux ailes et un corps : voilà la forme de la Forteresse. Observe, réfléchis. // Un garde ne se bat pas pour rien : il comprend d'abord. Ton père a quitté cette caserne pour Cocorico. Il disait : « Un garde, ça commence par un serment. » // Va, et reviens avec l'honneur. >> capitaine_vu",
    "Villager3 7 7 droite | Soldat Merle | [plume4] La quatrième plume ? Des sentinelles qui tournent la tête ? Brr. Reste dans l'ombre, c'est le conseil d'un vétéran. ## Dix ans de garde, et la plus grande menace que j'aie vue, c'est une poule. // Les plumes de l'aile gauche sont de plus en plus longues, dit-on. Mystère !",
]
animaux_est = ['d 20 7', 'c 12 11']
passages_est = ["19 6 InterieurCaserne 12 11"]   # porte de la caserne (maison beige en (10,2)) ; l'intérieur est en bas de la carte

# --- FERME (3,3) : pattes du coq, au sud-est. Entrée par l'ouest (la rivière), sortie nord vers le village est.
#     Enclos à poules à DROITE (clôtures `e`/`z`, cases `k` = intérieur, entrée au sud en (17..18, 8)),
#     grange fermée à gauche, la fermière lance la CHASSE AUX POULES (cases `s` = où apparaissent les poules).
ferme = vide()
chemin(ferme, 0, 13, 6, 8)
chemin(ferme, 17, 18, 9, 11)                                   # petit chemin vers l'entrée de l'enclos
bordure(ferme)
for x in (15, 17, 19, 21): put(ferme, 'e', (x, 3))             # clôture du haut (cases 15 à 22)
put(ferme, 'e', (15, 8), (19, 8)); put(ferme, 'z', (21, 8), (22, 8))   # bas : entrée aux cases 17 et 18
for y in range(4, 8): put(ferme, 'z', (15, y), (22, y))         # côtés
for y in range(4, 8):
    for x in range(16, 22): put(ferme, '+', (x, y))       # '+' = intérieur de l'enclos (ancienne chasse aux poules)
put(ferme, 'n', (16, 9))                                       # panneau de l'enclos
maison(ferme, 'L', 3, 2)                                       # grange : porte en (5,6)
put(ferme, '*', (12, 3), (8, 9), (10, 10), (6, 10), (3, 10), (1, 7))   # '*' = départs des poules
for (x, y) in [(0, 2), (0, 10), (8, 11), (23, 10), (12, 11)]:
    put(ferme, 'A' if (x + y) % 4 == 0 else 'a', (x, y))
put(ferme, 'x', (11, 5)); put(ferme, 'o', (11, 4))              # caisse et tonneau CONTRE le mur de la grange
put(ferme, 'f', (8, 4), (13, 9), (20, 10), (8, 10)); put(ferme, 'g', (8, 3), (14, 10), (2, 7)); put(ferme, 'w', (10, 9), (2, 3), (19, 10), (22, 10))
pnjs_ferme = ["Villager5 12 5 bas | Fermière Jeanne | Mes poules pondent comme jamais ! // Mais les œufs se cassent vite sur l'herbe... // Ramasse-les avant qu'ils éclatent ! // Une poule dorée pond un œuf doré, qui vaut trois points. // Mais une poule VERTE pond un œuf pourri : ne le touche pas ! // Et enchaîne les œufs vite : une belle série rapporte des points en plus. 40 secondes. Prêt ? | oeufs"]
passages_ferme = ["5 6 ! La grange est fermée."]
animaux_ferme = ['c 7 9', 'h 12 9']

# --- MAISON DU HÉROS (1,3) : pattes du coq, au sud-ouest. Entrée par le nord (village ouest) et l'est (la rivière).
#     Le jeu commence DANS la maison.
heros = vide()
chemin(heros, 5, 24, 6, 8)
bordure(heros)
maison(heros, 'N', 4, 2)                                      # la maison bleue : porte en (6,6)
put(heros, 'j', (10, 4), (2, 4))
for (x, y) in [(0, 2), (0, 10), (22, 3), (22, 9), (19, 11), (3, 11)]:
    put(heros, 'A' if (x + y) % 4 == 0 else 'a', (x, y))
put(heros, 'P', (18, 2), (20, 5), (21, 10))
put(heros, 'o', (14, 4), (16, 9))
put(heros, 'f', (8, 3), (15, 5), (10, 10), (18, 9)); put(heros, 'g', (9, 5), (14, 5), (6, 10), (20, 9))
put(heros, 'w', (13, 3), (8, 11), (17, 6), (4, 9), (21, 7))
# le jardin de Maman : parcelle clôturée de haies, massifs de fleurs en rangées, 2 bacs, une porte face au chemin
parcelle(heros, 14, 1, 22, 5, porte=(17, 18))
for k, x in enumerate(range(15, 22)):
    put(heros, 'fgw'[k % 3], (x, 2)); put(heros, 'wfg'[k % 3], (x, 4))
put(heros, '7', (15, 3), (19, 3))
animaux_heros = ['c 15 7', 'k 10 6']
passages_heros = ["6 6 InterieurHeros 12 11"]

# --- LE GRAND CHAMP (0,3) : à l'ouest de la maison du héros. Un champ d'herbe haute clôturé (cases 2-15 x 3-11) ;
#     le paysan Léon lance le MINI-JEU « champ » (Scripts/mini_champ.gd) : 40 s pour couper un max d'herbe et garder les rubis.
champ = vide()
chemin(champ, 15, 24, 6, 8)                                    # le chemin arrive de l'est et entre dans le champ
for x in (1, 3, 5, 7, 9, 11, 13): put(champ, 'e', (x, 2), (x, 12))   # clôture du haut et du bas (cases 1 à 14)
put(champ, 'z', (15, 2), (15, 12))
for y in range(3, 12):
    put(champ, 'z', (1, y))                                    # côté ouest
    if y not in (6, 7, 8): put(champ, 'z', (16, y))            # côté est, entrée rangées 6-8
put(champ, 'n', (17, 5))                                       # panneau du champ
put(champ, 'x', (18, 3), (19, 3)); put(champ, 'o', (21, 3))
put(champ, 'A', (19, 9)); put(champ, 'a', (22, 0))
put(champ, 'f', (17, 10), (23, 6)); put(champ, 'g', (18, 9), (22, 5)); put(champ, 'w', (17, 4), (23, 9), (20, 5))
pnjs_champ = ["Villager2 18 7 gauche | Paysan Léon | [ruban_champ_or] La terreur des herbes folles ! Tu en redemandes ? C'est parti ! ## Mon champ pousse plus vite que je ne le fauche ! // Coupe tout ce que tu peux en 40 secondes : chaque rubis trouvé est à toi. // Mais méfie-toi : des guêpes ont fait leur nid dans six touffes. Si tu vois des points noirs tourner au-dessus, n'y touche pas ! // Et si tu coupes quatre touffes d'affilée sans t'arrêter, un rubis de plus ! Prêt ? | champ"]
animaux_champ = ['h 20 7']

# --- RIVIÈRE (2,3) : pattes du coq, au centre-sud. Une rivière (rangées 3-4) coupe la carte d'ouest en est ;
#     un pont (colonnes 11-13) relie la place au sud. Les chemins ouest/est (maison du héros, ferme) sont sous la rivière.
riviere = vide()
# la rivière serpente : rangées de l'eau selon la colonne (le pont, colonnes 11-13, reste en rangées 2-4)
def rangees_eau(x):
    return (3, 4, 5) if x <= 3 else (2, 3, 4) if x <= 20 else (1, 2, 3)
for x in range(W):
    for y in rangees_eau(x): put(riviere, '~', (x, y))
for x in (11, 12, 13):
    put(riviere, '=', (x, 2), (x, 3), (x, 4))
bordure(riviere, haut=False, bas=False)
chemin(riviere, 11, 13, 0, 1); chemin(riviere, 11, 13, 5, 13); chemin(riviere, 0, 24, 6, 8)
for (x, y) in [(0, 10), (2, 12), (21, 11), (22, 9), (3, 0), (19, 0)]:
    put(riviere, 'A' if (x + y) % 4 == 0 else 'a', (x, y))
put(riviere, 'r', (7, 10), (17, 10)); put(riviere, 'u', (8, 5), (16, 5)); put(riviere, 'n', (10, 5))
put(riviere, 'f', (6, 2), (18, 2), (9, 11), (15, 9)); put(riviere, 'g', (7, 9), (4, 5), (19, 5)); put(riviere, 'w', (9, 2), (15, 1), (5, 11), (20, 9), (2, 5))
for x in range(W):                      # (l'eau passe avant les décors : on retire ce qui est tombé dedans)
    for y in rangees_eau(x):
        if riviere[y][x] != '=': riviere[y][x] = '~'
animaux_riviere = ['c 6 9', 'd 19 6']
pnjs_riviere = ["Villager4 6 5 haut | Pêcheur Bastien | [serment_fait] Garde du royaume ! Même les poissons font silence. ## [q_pommes_rendu] Bon, d'accord, c'est moi... Elles étaient tellement bonnes ! Dis à Anselme que je lui apporte un panier. ## [q_pommes_pris&!q_pommes_rendu] Moi, croquer les pommes d'Anselme ? Jamais ! C'est Colette, j'en suis sûr ! ## [q_jarre_rendu] Les poissons mordent comme jamais ! Merci, petit. ## [q_jarre_trouve] Ma jarre d'appâts ! Les vers sont tous là. // Et les traces de pattes, elles menaient où ? Au bord de l'eau ? Ce chien-là enterre tout ce qu'il vole... // Tiens, ta part ! >> q_jarre_rendu,rubis:40,insigne_q_jarre ## [q_jarre_pris] Ma jarre d'appâts est du côté de la ferme, à l'est de la rivière : le chien l'a renversée en passant. Suis l'odeur, tu la trouveras ! ## [q_seau_pris] Le seau d'Anselme ? Ah ! C'est le chien du village : je l'ai vu filer avec, en renversant ma jarre d'appâts près de la ferme. // Va voir la jarre : il a dû laisser des traces. Rapporte-la-moi, et suis sa piste ! >> q_jarre_pris ## Chut ! Tu fais fuir les poissons. // Cette rivière coupe le pays en deux. Le pont est tout ce qu'il y a de plus sûr... enfin, je crois. // Au sud, c'est la route du royaume. Mais la garde en interdit l'accès aux recrues."]

# --- ROUTE DU SUD (2,4) : la queue du coq. La route du royaume est BARRÉE (clôture + garde) jusqu'à la fin de l'épreuve.
route = vide()
chemin(route, 11, 13, 0, 10)
bordure(route, haut=False)
for x in (9, 11, 13, 15): put(route, 'e', (x, 11))             # la barrière
put(route, 'z', (8, 11), (17, 11))
# RELIEF : la route passe dans un petit canyon, deux terrasses de chaque côté (escaliers pour y monter)
terrasses_route = ["0 2 8 8", "17 2 8 8"]
escaliers_route = ["3 7", "20 7"]
put(route, 'f', (9, 4), (15, 6), (2, 3), (21, 3)); put(route, 'g', (9, 8), (15, 3), (5, 4), (19, 5)); put(route, 'w', (10, 6), (14, 8), (9, 1), (3, 5), (22, 4))
put(route, 'n', (10, 10)); put(route, 'u', (6, 3), (18, 3))
animaux_route = ['c 9 6']
pnjs_route = ["Villager3 12 9 bas | Garde de la route | [serment_fait] Garde du royaume ! La route est à toi. // Demain, peut-être. Aujourd'hui, ta mère a préparé un festin. ## [epreuve_reussie] Garde du royaume ! La route est ouverte pour toi... mais pas encore aujourd'hui : le capitaine veut te voir. ## Halte ! Cette route est fermée. // En même temps, ça fait tellement longtemps qu'elle est en travaux que je ne l'ai jamais vue ouverte."]

# --- VERGER (1,1) : l'aile gauche du coq, entre le temple (nord) et le village ouest (sud).
verger = vide()
chemin(verger, 11, 13, 0, 13)
bordure(verger)
for y in (3, 7):                                       # le verger : arbres ronds à gauche, en quinconce
    for k, x in enumerate((0, 3, 6)):
        put(verger, 'a' if (k + y) % 2 else 'A', (x, y + (k % 2)))
for k, x in enumerate((15, 18, 21)):                   # et sous la terrasse, à droite
    put(verger, 'P' if k == 1 else 'A', (x, 8 + (k % 2)))
put(verger, 'B', (14, 8))
# LE VERGER EN RANGÉES : 2 rangées de 3 pommiers alignés sur une grille (allées de 1 case entre les arbres), massifs de fleurs dans les allées
degager_zone(verger, 0, 10, 3, 10)
for yy in (3, 7):
    for k, xx in enumerate((0, 4, 8)):
        put(verger, 'A' if (k + yy) % 2 else 'a', (xx, yy))
for xx, lettres in ((3, 'wg'), (7, 'gw')):
    for k, yy in enumerate((4, 5, 8, 9)): put(verger, lettres[k % 2], (xx, yy))

put(verger, 'u', (14, 10))
put(verger, 'f', (14, 2), (17, 2), (21, 3)); put(verger, 'g', (14, 9), (19, 2), (20, 4)); put(verger, 'w', (14, 5), (14, 12), (18, 3), (21, 2))
# RELIEF : une terrasse (verger en hauteur) à droite, avec son escalier
terrasses_verger = ["16 1 7 6"]
escaliers_verger = ["18 4"]
animaux_verger = ['c 8 6', 'h 15 6']
pnjs_verger = ["OldMan 10 6 droite | Jardinier Anselme | [serment_fait] Mes pommiers t'ont vu grandir. Ils sont... un peu émus. ## [q_pommes_rendu] Bastien m'a apporté un panier de pommes, et un grand sourire gêné. Tu as un flair de garde ! ## [q_pommes_pris&!q_pommes_rendu] Alors, petit, qui a croqué mes pommes ? Réfléchis bien : un seul des trois ment. >> enquete ## [q_seau_rendu&!q_pommes_pris] Mes pommiers te remercient, et mon dos aussi ! // Mais voilà : quelqu'un a croqué mes pommes ! Trois suspects : Gaspard, Bastien et Colette. // Ils m'ont chacun dit quelque chose, mais un seul des trois ment. Va les interroger, puis reviens me dire qui est le coupable. >> q_pommes_pris ## [q_seau_rendu] Mes pommiers te remercient, et mon dos aussi ! // Ceux qui montent à la Forteresse par l'aile gauche passent toujours par ici. Prends ton temps : l'épreuve ne se gagne pas en courant. ## [q_seau_trouve] Mon seau ! Tu l'as retrouvé ! // Tiens, pour ta peine : des rubis et des graines de fleurs. Fais-les pousser dans ton jardin ! >> q_seau_rendu,rubis:25,graine:marguerite:2,insigne_q_seau ## [q_seau_pris] Mon seau a disparu en revenant de la rivière, au sud de la place. Demande au pêcheur Bastien : il voit tout passer ! ## Mes arbres ont vu passer bien des recrues. // Dis-moi, petit : mon seau a disparu en revenant de la rivière, au sud de la place. // Va demander au pêcheur Bastien, il voit tout passer. Il doit savoir qui l'a pris ! >> q_seau_pris"]

# --- TERRAIN DE LA GARDE (3,1) : l'aile droite du coq, entre le temple (nord) et la caserne (sud).
terrain = vide()
chemin(terrain, 11, 13, 0, 13)
bordure(terrain)
# RELIEF : l'estrade d'entraînement de la garde, à gauche, avec son escalier
terrasses_terrain = ["1 2 8 7"]
escaliers_terrain = ["4 6"]
put(terrain, 'o', (2, 3), (7, 3), (7, 5)); put(terrain, 'x', (2, 5), (6, 3))     # tonneaux et caisses sur l'estrade
put(terrain, 'j', (15, 6), (21, 6))
for k, (x, y) in enumerate([(15, 8), (18, 9), (21, 7), (16, 2), (20, 2)]):
    put(terrain, 'A' if k % 2 else 'a', (x, y))
put(terrain, 'f', (10, 10), (14, 3), (3, 5)); put(terrain, 'g', (10, 2), (14, 11), (6, 6)); put(terrain, 'w', (14, 8), (10, 6), (5, 4))
pnjs_terrain = ["Villager3 3 4 droite | Soldat Hugues | Un, deux ! Un, deux ! Le matin, la garde s'entraîne ici. // Les recrues ne sont pas obligées de venir. Mais les meilleures le font."]
animaux_terrain = ['d 14 7']


def interieur(porte, meubles, haut, gauche=6, droite=17, bas=10):
    """Une pièce rectangulaire : mur du haut = 2 rangées (pans de 2 cases : lettres de `haut`), côtés et bas = murs pleins."""
    g = [[' '] * W for _ in range(H)]
    for y in range(3, bas + 1):
        for x in range(gauche, droite + 1):
            mur = y < 5 or y == bas or x in (gauche, droite)
            g[y][x] = '#' if mur else '.'
    for i, lettre in enumerate(haut): g[3][gauche + 1 + 2 * i] = lettre
    g[bas][porte] = 'm'
    for (c, x, y) in meubles: g[y][x] = c
    return g

# MAISON DU HÉROS : la maison de Maman, simple (tous les meubles sont fixes). La décoration se fait dans la MAISON ACHETÉE du village ouest
# (InterieurMaisonOuest, 200 rubis, voir Scripts/achat_maison.gd et decors.gd).
MEUBLES_HEROS = [('k', 8, 9)]   # le coffre de Maman (les autres meubles sont des décors du pack : voir DECORS_HEROS)
# TOUS les intérieurs du village (sauf la maison à acheter, qui est décorable) utilisent la pièce « cosy » (voir interieur_cosy plus bas) : papier peint,
# lambris, murs de côté en perspective, lumière chaude, + des décors du catalogue posés d'office (`decors_fixes` : "id x y").
DECORS_HEROS = ["fenetre_rideaux_creme 9 2", "fenetre_rideaux_creme 19 2", "tableau_colline 13 2", "pk_lit 3 5", "pk_chevet 5 5", "pk_horloge 8 5", "pk_cuisiniere 10 5", "pk_frigo 12 5",
    "pk_bibliotheque_pleine 16 5", "pk_plante 21 5", "pk_tapis_grand 11 7", "pk_table_longue 17 8", "pk_chaise_bois 16 9", "pk_chaise_bois 20 9", "pk_commode 3 10", "pk_plante 21 10", "pk_tapis_runner 11 11", "p16_tapis_vert 5 7", "p16_tabouret_bas 14 9", "p16_plante 14 5", "p16_tapis_ovale_beige 7 11"]

# MAISON ACHETÉE (la propriété, au sud de chez Maman, 200 rubis une fois les monstres chassés) : GRANDE (18 x 7 cases), VIDE au départ, avec la MALLE (Z) :
# un coup d'épée sur la malle ouvre le menu déco (meubles, peinture des murs, sol).
# Pièce « COSY » (style cosy, voir interieur.gd) : mur du haut sur 3 rangées (papier peint + lambris : rangées 2 à 4), murs de côté colonnes 1 et 23,
# sol colonnes 2 à 22 et rangées 5 à 11 (21 x 7 cases), mur du bas rangée 12 (la porte en (12, 12)). Tout est dessiné par interieur.gd : le plan ne sert qu'aux cases.
def interieur_cosy(porte, meubles):
    g = [[' '] * W for _ in range(H)]
    for y in range(2, 13):
        for x in range(1, 24):
            mur = y < 5 or y == 12 or x in (1, 23)
            g[y][x] = '#' if mur else '.'
    g[12][porte] = 'm'
    for (c, x, y) in meubles: g[y][x] = c
    return g

int_heros = interieur_cosy(12, MEUBLES_HEROS)
MEUBLES_MAISON = [('Z', 21, 9)]
int_maison = interieur_cosy(12, MEUBLES_MAISON)
VITALES_MAISON = ["12 11", "20 9", "20 10"]   # porte (en 1er), accès à la malle

# LA BOUTIQUE DE ROMANE ET VALENTINE (intérieur visitable, dans la maison de gauche de la place) : étagères, tables, tonneaux ; les soeurs Romane et Valentine au centre.
MEUBLES_BOUTIQUE = [('a', 5, 5), ('b', 9, 5), ('b', 14, 5), ('a', 17, 5), ('s', 4, 6), ('s', 21, 6), ('d', 5, 8), ('f', 4, 10), ('i', 8, 9), ('j', 8, 10), ('c', 15, 8), ('h', 16, 10), ('g', 19, 10), ('e', 6, 10), ('r', 10, 9), ('n', 19, 7)]
int_boutique = interieur_cosy(12, MEUBLES_BOUTIQUE)
DECORS_BOUTIQUE = ["fenetre_volets 4 2", "fenetre_volets 19 2", "enseigne 11 2", "lanterne_murale 8 2", "lanterne_murale 15 2", "p16_tapis_or 11 11", "p16_plante 2 5", "p16_plante 22 5", "p16_tabouret 13 9"]
pnjs_int_boutique = [
    "Romane 10 7 bas | Romane | [!maison_achetee] Bienvenue Chez Romane et Valentine ! Meubles, tapis, graines pour le jardin... // Mais il te faut une maison d'abord : le vendeur, sur la place, en a une au bout du sentier. Elle est gardée par des gobelins... ## [rosine_vue] Te revoilà ! Un meuble, des graines pour ton jardin ? ## Bienvenue Chez Romane et Valentine : décorations pour la maison ! // Meubles, tapis, graines, tout se paie en rubis. Coupe les herbes hautes, casse les pots : tu en trouveras partout. // Les meubles arrivent dans la malle de ta maison. >> rosine_vue | boutique",
    "Valentine 14 7 bas | Valentine | [!maison_achetee] Coucou ! Ici, c'est la boutique de ma soeur Romane et moi. // Reviens quand tu auras une maison à décorer : on a de quoi la rendre douillette ! ## Oh, un client ! Regarde nos tapis et nos fenêtres : de quoi rendre ta maison douillette ! // Et nos graines de fleurs, bien sûr. | boutique"]
pnjs_int_heros = ["Woman 12 7 bas | Maman | [serment_fait] Garde du royaume... Ton père sera si fier de son preux chevalier, comme il t'appelait. Il en parlera au roi, j'en suis sûre. // Mange, tu as l'air épuisé. ## [epreuve_reussie] Garde du royaume ! Mon fils, garde du royaume ! // Ton père va être si fier de toi. Je lui écris tout de suite ! Viens, le repas de fête est prêt ! ## [fragment_gauche] Mon fils, la moitié du blason ! Je vais préparer un grand repas. // Ton père a failli tout lâcher à la quatrième plume. Il a tenu bon. Toi aussi, je le sais. // Mais d'abord, va te reposer. ## [capitaine_vu] Le capitaine t'a parlé ? Alors file à la Forteresse, et fais attention à toi ! ## Bien dormi, mon petit chevalier ? Aujourd'hui, c'est ton grand jour ! // Le capitaine Aubrac t'attend à la caserne, à l'est de la place du village. // Ton père a commencé comme ça, lui aussi. // Il écrit à chaque lune. Je lui raconterai tout."]
int_caserne = interieur_cosy(12, [('G', 5, 5), ('G', 8, 5), ('G', 11, 5), ('H', 15, 5), ('J', 16, 7), ('F', 5, 9), ('M', 8, 9), ('D', 20, 8), ('K', 19, 10)])
DECORS_CASERNE = ["fenetre_nue 4 2", "fenetre_nue 10 2", "fenetre_nue 20 2", "banniere 7 2", "banniere 13 2", "banniere 17 2", "pk_armoire_brune 3 5", "pk_colonne 21 5", "pk_banc_pouf 13 10", "pk_chaise_bois 11 10", "p16_tabouret 7 10", "p16_tabouret_bas 15 10", "p16_tapis_ovale_gris 18 10"]
pnjs_int_caserne = ["Villager3 15 9 gauche | Soldat Gilles | [serment_fait] Depuis le serment, le bouclier royal a une mine superbe. Je jure qu'il ronronne. ## [q_plat_rendu] Le meilleur gratin que j'aie jamais mangé ! Dis merci à Odette. ## [q_plat_pris] Un gratin tout chaud ! Quel bonheur ! // Tiens, pour la peine : des rubis, un insigne de la Garde et une graine de rose. >> q_plat_rendu,rubis:60,graine:rose:1,insigne_q_plat ## Ici dorment les recrues de la garde royale. // Le bouclier royal est rangé à l'abri : on ne le sort que le jour du serment. // Ne touche pas aux lits, on dit qu'ils sont habités... par des puces."]

FERMEE = "La porte est fermée."
ferme_place = ["5 6 InterieurBoutique 12 11", "20 6 ! " + FERMEE]   # la maison de gauche est la BOUTIQUE de Romane et Valentine
ferme_ouest = ["5 6 ! " + FERMEE, "17 6 InterieurStand 12 11"]   # la maison rouge est le STAND DE TIR

# STAND DE TIR (maison rouge du village ouest) : les pots du jeu apparaissent sur les cases `&` (rangée du fond)
int_stand = interieur_cosy(12, [])
DECORS_STAND = ["fenetre_volets 3 2", "fenetre_volets 19 2", "epees_croisees 7 2", "bouclier_coq 11 2", "epees_croisees 15 2", "pk_table_longue 5 9", "pk_chaise_bois 8 10", "pk_banc_pouf 15 10",
    "pk_lampadaire_allume 3 10", "pk_plante 21 9", "pk_tapis_ovale 11 8", "pk_commode 19 5", "pk_buffet 3 5", "p16_tabouret 11 10", "p16_tapis_ovale_beige 17 10"]
for x in (7, 9, 11, 13, 15, 17): int_stand[5][x] = '&'   # '&' = emplacement d'un pot (marqueur invisible ; 'c' = comptoir de la boutique !)
pnjs_int_stand = ["Villager4 16 8 gauche | Maître Tirard | Approchez, approchez ! Le grand jeu du stand de la Garde ! // Des pots vont apparaître sur l'étagère du fond. Casse-les à coups d'épée avant qu'ils ne disparaissent ! // Mais attention : toutes les 10 secondes, je change la couleur à viser, bleu puis ocre ! // Casse un pot de l'autre couleur et tu perds des points. Les pots dorés, eux, comptent toujours. 30 secondes. Prêt ? | tir"]


# --- LE CHEMIN DU TEMPLE : GRAND CHEMIN (2,1) -> PARVIS (2,0) -> TEMPLE DE L'AILE GAUCHE (1,0)
def foret_cotes(g, x0, x1):
    """Remplit de forêt les colonnes en dehors du passage x0..x1 (chemin qui traverse tout l'écran)."""
    for y in range(0, 13, 2):
        for x in range(0, 24, 2):
            if x + 1 < x0 or x > x1:
                put(g, 'A' if (x // 2 + y // 2) % 2 == 0 else 'a', (x, y if (x // 2) % 2 == 0 else min(y + 1, 12)))
    put(g, 'b', (24, 0), (24, 1), (24, 12), (24, 13))

grand = vide()
chemin(grand, 11, 13, 0, 13)
bordure(grand)                                                 # (les côtés sont tenus par les deux collines : voir terrasses_grand)
put(grand, 'A', (0, 9)); put(grand, 'a', (21, 9))   # un arbre au pied de chaque colline
put(grand, 'f', (9, 4), (15, 8)); put(grand, 'g', (9, 9), (15, 3)); put(grand, 'w', (9, 6), (15, 10), (9, 12))
put(grand, 'n', (10, 7))                                       # panneau (décor)
animaux_grand = ['c 10 4']

def parvis_commun():
    """Le parvis, commun aux deux versions : chemins, forêt du bord, bannières, fleurs."""
    g = vide()
    chemin(g, 11, 13, 6, 13)                                  # vient du sud
    chemin(g, 0, 24, 6, 8)                                    # vers l'ouest et l'est : les ALLÉES qui montent vers les temples des deux ailes
    bordure(g)
    for (x, y) in [(0, 2), (0, 4), (0, 10), (22, 2), (22, 4), (22, 9), (20, 11)]:
        put(g, 'A' if (x + y) % 4 == 0 else 'a', (x, y))
    put(g, 'f', (8, 9), (16, 9)); put(g, 'w', (6, 10), (19, 10)); put(g, 'g', (14, 6))
    return g

# AVANT : la forêt (rangée d'arbres du haut + un arbre au milieu) cache le chemin du nord. Les DEUX STÈLES sont des PIERRES à fenêtre (V : aile gauche, X : aile droite ; 3x1). Les griffes ne sont PAS au Parvis : elles sont rattachées au château (façade de la Queue + cinématique).
#         On monte vers une pierre (rangée 6) avec le symbole de l'aile correspondante : il se dépose dans sa fenêtre.
parvis = parvis_commun()
put(parvis, 'A', (11, 2))                          # l'arbre qui bouche le chemin du milieu (avec ceux de la rangée du haut) ; il s'écarte à la fin
put(parvis, 'V', (7, 5)); put(parvis, 'X', (15, 5))
passages_parvis = ["%d 6 $stele_g" % x for x in (7, 8, 9)] + ["%d 6 $stele_d" % x for x in (15, 16, 17)]

# APRÈS (drapeau corps_revele) : les arbres du milieu se sont écartés (ouvrir() N retire ceux qui barrent les colonnes 11-13) : un chemin de 3 cases monte vers le nord (écran « Queue ») ;
#         les pierres brillent.
parvis_revele = parvis_commun()
put(parvis_revele, 'V', (7, 5)); put(parvis_revele, 'X', (15, 5))
passages_parvis_revele = list(passages_parvis)


def facade_ecran(lettre, est=True):
    """Un écran d'entrée de donjon : la FAÇADE (F G J H, image Gemini 400x192) occupe les rangées 0-11 ; la porte = les 3 cases (11..13, rangée 11) ; en dessous, 2 rangées de sol et le chemin qui vient du sud."""
    g = vide()
    put(g, lettre, (0, 0))
    chemin(g, 11, 13, 12, 13)
    put(g, 'b', *[(x, 13) for x in range(25) if not 11 <= x <= 13])    # la haie du bas (la sortie sud est creusée ensuite)
    return g


# --- LES ALLÉES (1,0) et (3,0) : le chemin qui monte vers chaque temple (on n'arrive plus d'un coup devant la façade). Entrées : sud (verger / terrain de la garde), côté parvis ; sortie nord = le temple.
def allee(cote):
    """Avenue bordée de forêt dense et de bannières : le chemin vient du parvis (côté `cote`), tourne et monte vers la façade du temple."""
    g = vide()
    chemin(g, 11, 13, 0, 13)
    if cote == 'gauche': chemin(g, 11, 24, 6, 8)      # vient de l'est (le parvis)
    else:                chemin(g, 0, 13, 6, 8)       # vient de l'ouest (le parvis)
    for y in (0, 3, 6, 9):
        for x in (0, 3, 6):  put(g, 'AaPa'[(x // 3 + y // 3) % 4], (x, y))
        for x in (16, 19, 22): put(g, 'aPAa'[(x // 3 + y // 3) % 4], (x, y))
    put(g, 'j', (9, 1), (15, 1), (9, 10), (15, 10))
    put(g, 'f', (9, 4), (15, 4), (9, 12), (15, 12)); put(g, 'w', (10, 12), (14, 12))
    return g
allee_g = allee('gauche')
allee_d = allee('droite')
chemin(allee_g, 8, 10, 6, 8)      # SECRET : un chemin part vers l'ouest dans la forêt, barré par des ronces (voir « passage_bois » dans COFFRES)
chemin(allee_d, 14, 16, 6, 8)     # SECRET : idem vers l'est (« passage_source »)

# --- ENTRÉE DE L'AILE GAUCHE (1,0) : 5 plumes de pierre de plus en plus hautes vers la droite ; porte au centre ; on y arrive par le sud (verger)
temple_g = facade_ecran('F')
put(temple_g, 'f', (5, 12), (19, 12)); put(temple_g, 'w', (7, 13), (17, 13))
TXT_G = "La grande porte de la Forteresse se referme derrière toi... Il faudra finir l'aile pour ressortir."
passages_temple_g = ["%d 11 @donjon:Vestibule 12 11 %s" % (x, TXT_G) for x in (11, 12, 13)]

# --- ENTRÉE DE L'AILE DROITE (3,0) : le miroir de la gauche (plumes de plus en plus hautes vers la GAUCHE).
#     FERMÉE (herse baissée, façade G) tant que l'aile gauche n'est pas réussie : un GARDE se tient devant. Une fois `fragment_gauche` levé (le village est rechargé
#     après le donjon), le plan « révélé » s'applique : façade J (herse levée), porte ouverte, plus de garde.
def temple_droit(lettre):
    g = facade_ecran(lettre)
    put(g, 'f', (5, 12), (19, 12)); put(g, 'w', (7, 13), (17, 13))
    return g
temple_d = temple_droit('G')
temple_d_ouvert = temple_droit('J')
TXT_D = "La grande porte se referme derrière toi... L'aile droite : ici, tout est inversé."
passages_temple_d_ouvert = ["%d 11 @aile_droite:Vestibule 12 11 %s" % (x, TXT_D) for x in (11, 12, 13)]
pnjs_temple_d = ["Villager3 12 12 haut! | Garde de la Forteresse | Halte, recrue ! Cette aile ne s'ouvre qu'à celui qui a réussi l'aile gauche. // Va d'abord l'affronter. Reviens quand tu en rapporteras le symbole. // Ton père a choisi la gauche en premier lui aussi. Tout le monde le fait."]

# --- QUEUE (2,-1) : au nord du parvis, une fois la forêt écartée. L'entrée du donjon final : un éventail de tours aux flammes (la queue du coq).
queue = facade_ecran('H')
put(queue, 'f', (5, 12), (19, 12)); put(queue, 'w', (7, 13), (17, 13))
TXT_Q = "Tu pénètres dans la queue du coq. Au bout, quelqu'un t'attend..."
passages_queue = ["%d 11 @corps:Vestibule 12 11 %s" % (x, TXT_Q) for x in (11, 12, 13)]

terrasses_grand, escaliers_grand = ["0 1 8 8", "17 1 8 8"], ["3 6", "20 6"]          # le cou du coq : deux collines de chaque côté du grand chemin
terrasses_parvis, escaliers_parvis = ["0 0 6 6", "19 0 6 6"], ["3 3", "21 3"]            # la tête : deux petites terrasses qui encadrent le parvis
terrasses_est, escaliers_est = ["0 0 9 6"], ["3 3"]                                       # le village est : une colline au nord-ouest, la caserne en bas à droite
# décor SUR les terrasses (fleurs, souches, cailloux : rien de plus gros, les arbres sont retirés des terrasses)
put(grand, 'f', (2, 3), (6, 5), (19, 4), (23, 6)); put(grand, 'g', (4, 2), (5, 6), (21, 3), (18, 6)); put(grand, 'w', (3, 4), (6, 3), (22, 4), (19, 2))
put(grand, 'u', (2, 6), (23, 2)); put(grand, 'r', (6, 6), (18, 3))
for _g in (parvis, parvis_revele):
    put(_g, 'f', (2, 1), (22, 1)); put(_g, 'w', (3, 1), (21, 3)); put(_g, 'g', (4, 2), (20, 1)); put(_g, 'u', (1, 3), (20, 3))
put(est, 'f', (2, 2), (6, 3)); put(est, 'g', (4, 1), (7, 3)); put(est, 'w', (1, 2), (5, 3)); put(est, 'u', (7, 2), (2, 3)); put(est, 'r', (6, 1))

# COFFRES et SECRETS sur les terrasses : ("x y drapeau | texte") et ("sx sy cx cy drapeau | texte" : rocher fissuré en (sx,sy), coffre caché en (cx,cy)). Chaque coffre donne un INSIGNE de la Garde (10 en tout, voir Etat.TOTAL_INSIGNES).
INS = "Un insigne de la Garde ! (%d / 18)"
# --- LES DEUX ÉCRANS SECRETS (au-delà des allées de la Forteresse, derrière des ronces à couper à l'épée) ---
def foret_dense(g):
    """Remplit l'écran d'arbres 3x3 en quinconce ; les chemins et la clairière en retirent ensuite (finaliser -> nettoyer_arbres)."""
    for yy in (0, 3, 6, 9):
        for k, xx in enumerate(range(0, 22, 3)):
            put(g, 'AaPaA'[(k + yy // 3) % 5], (xx, yy))

def clairiere(g, x0, x1, y0, y1):
    """Une clairière d'herbe : on la marque d'abord comme chemin (pour que les arbres s'effacent), puis on rend l'herbe (voir CLAIRIERES)."""
    chemin(g, x0, x1, y0, y1)

CLAIRIERES = {}
# BOIS SECRET (0,0) : entrée par l'est (l'allée de gauche), clairière au nord avec un coffre.
bois = vide()
foret_dense(bois)
chemin(bois, 13, 24, 6, 8); chemin(bois, 11, 13, 5, 8)
clairiere(bois, 8, 16, 1, 4)
CLAIRIERES['BoisSecret'] = (bois, 8, 16, 1, 4)
# SOURCE CACHÉE (4,0) : entrée par l'ouest (l'allée de droite), clairière avec une mare au nord.
source = vide()
foret_dense(source)
chemin(source, 0, 11, 6, 8); chemin(source, 11, 13, 5, 8)
clairiere(source, 8, 16, 1, 4)
CLAIRIERES['SourceSecrete'] = (source, 8, 16, 1, 4)
trouvailles_secretes = {
    'BoisSecret': ["9 3 v_pot_fleurs q_pot_pris q_pot_trouve | Le pot de fleurs de Tom ! Un bout de linge dépasse du buisson : les gamins ont filé vers l'est..."],
    'SourceSecrete': ["10 4 v_panier_linge q_pot_trouve q_panier_trouve | Le panier de linge de Colette, caché par les gamins !"],
}

COFFRES = {
    'BoisSecret': (["12 2 insigne_bs1 | " + INS], []),
    'SourceSecrete': (["16 2 insigne_sc1 | " + INS], []),
    'AlleeGauche': ([], ["8 7 -1 -1 passage_bois | Un passage secret s'ouvre dans le bois !"]),
    'AlleeDroite': ([], ["16 7 -1 -1 passage_source | Un passage secret s'ouvre dans le bois !"]),
    'GrandChemin': (["4 3 insigne_gc1 | " + INS], ["20 3 22 5 insigne_gc2 | " + INS]),
    'Parvis': (["2 2 insigne_pa1 | " + INS], ["21 2 23 2 insigne_pa2 | " + INS]),
    'VillageEst': (["5 2 insigne_ve1 | " + INS], []),
    'Verger': (["21 3 insigne_vg1 | " + INS], []),
    'Sentier2': ([], ["1 4 1 3 insigne_er1 | " + INS]),
    'TerrainGarde': (["5 4 insigne_tg1 | " + INS], []),
    'RouteSud': (["2 4 insigne_rs1 | " + INS], ["19 4 22 5 insigne_rs2 | " + INS]),
}
ecrans = [
    # --- ailes : temples (y=-1), allées qui y montent (y=0), parvis au centre
    ('AlleeGauche', (1, 0), allee_g, {'trouvailles': ["12 10 v_linge q_pot_pris ind_g1 | Une chaussette de Colette ! Les gamins sont passés par ici...", "9 7 v_linge q_pot_pris ind_g2 | Encore du linge, devant les ronces : ils ont dû passer par là !"], 'musique_ecran': 'res://Assets/Musique/13_magic_temple.ogg'}),
    ('AlleeDroite', (3, 0), allee_d, {'trouvailles': ["12 10 v_linge q_pot_trouve ind_d1 | Un autre bout de linge ! Les gamins sont partis vers l'est...", "15 7 v_linge q_pot_trouve ind_d2 | Du linge accroché aux ronces : le panier ne doit pas être loin !"], 'musique_ecran': 'res://Assets/Musique/13_magic_temple.ogg'}),
    ('TempleGauche', (1, -1), temple_g, {'passages': passages_temple_g, 'musique_ecran': 'res://Assets/Musique/13_magic_temple.ogg'}),
    ('Parvis', (2, 0), parvis, {'terrasses': terrasses_parvis, 'escaliers': escaliers_parvis, 'passages': passages_parvis, 'musique_ecran': 'res://Assets/Musique/13_magic_temple.ogg',
        'drapeau_revele': 'corps_revele', 'teinte_revele': (0.5, 0.56, 0.85, 1.0), 'layout_revele': parvis_revele, 'passages_revele': passages_parvis_revele}),
    ('TempleDroit', (3, -1), temple_d, {'passages': [], 'pnjs': pnjs_temple_d, 'musique_ecran': 'res://Assets/Musique/13_magic_temple.ogg',
        'drapeau_revele': 'fragment_gauche', 'layout_revele': temple_d_ouvert, 'passages_revele': passages_temple_d_ouvert, 'pnjs_revele': []}),
    # --- la QUEUE du coq (y=-1) : au nord du parvis (accessible une fois la forêt écartée)
    ('Queue', (2, -1), queue, {'teinte': (0.82, 0.86, 1.0, 1.0), 'passages': passages_queue, 'musique_ecran': 'res://Assets/Musique/13_magic_temple.ogg'}),
    # --- ÉCRANS SECRETS (y=0, aux deux extrémités)
    ('BoisSecret', (0, 0), bois, {'teinte': (0.8, 0.92, 0.82, 1.0), 'trouvailles': trouvailles_secretes['BoisSecret'], 'musique_ecran': 'res://Assets/Musique/13_magic_temple.ogg'}),
    ('SourceSecrete', (4, 0), source, {'teinte': (0.84, 0.94, 1.0, 1.0), 'trouvailles': trouvailles_secretes['SourceSecrete'], 'musique_ecran': 'res://Assets/Musique/13_magic_temple.ogg'}),
    # --- cou et ailes basses (y=1)
    ('Verger', (1, 1), verger, {'animaux': animaux_verger, 'pnjs': pnjs_verger, 'terrasses': terrasses_verger, 'escaliers': escaliers_verger}),
    ('GrandChemin', (2, 1), grand, {'texte_panneau': 'Au nord : la Forteresse du Coq. Bonne chance, recrue !', 'animaux': animaux_grand, 'terrasses': terrasses_grand, 'escaliers': escaliers_grand}),
    ('TerrainGarde', (3, 1), terrain, {'animaux': animaux_terrain, 'pnjs': pnjs_terrain, 'terrasses': terrasses_terrain, 'escaliers': escaliers_terrain}),
    # --- corps (y=2)
    ('Propriete', (-1, 4), prop, {'texte_panneau': "Jardin à fleurs. Frappe la terre à l'épée pour la labourer.", 'passages': ["11 6 ?maison_achetee InterieurMaisonOuest 12 11"], 'jardin': jardin_prop, 'bacs': ["9 7", "13 7"], 'ennemis': ennemis_prop, 'drapeau_ennemis': 'terrain_nettoye', 'pnjs': pnjs_prop, 'decors_jardin': True,
        'drapeau_revele': 'terrain_nettoye', 'layout_revele': prop_revele, 'passages_revele': ["11 6 ?maison_achetee InterieurMaisonOuest 12 11"], 'pnjs_revele': pnjs_prop}),
    ('VillageOuest', (1, 2), ouest, {'animaux': animaux_ouest, 'pnjs': pnjs_ouest, 'passages': ferme_ouest}),
    ('PlaceDuCoq', (2, 2), place, {'animaux': animaux_place, 'pnjs': pnjs_place, 'passages': ferme_place}),
    ('VillageEst', (3, 2), est, {'animaux': animaux_est, 'pnjs': pnjs_est, 'passages': passages_est, 'terrasses': terrasses_est, 'escaliers': escaliers_est}),
    # --- pattes (y=3)
    ('MaisonHeros', (1, 3), heros, {'animaux': animaux_heros, 'passages': passages_heros}),
    ('Riviere', (2, 3), riviere, {'animaux': animaux_riviere, 'pnjs': pnjs_riviere, 'chiens_quete': ["15 9 q_jarre_trouve q_seau_trouve"], 'trouvailles': ["13 10 v_traces q_jarre_trouve ind_r1 | Des traces de pattes, toutes fraîches, au bord de l'eau...", "11 10 v_traces q_jarre_trouve ind_r2 | La terre est remuée juste devant : le chien a creusé ici !", "9 10 v_seau q_jarre_trouve q_seau_trouve | Le seau d'Anselme, enterré au bord de l'eau par le chien !"]}),
    ('Champ', (0, 3), champ, {'texte_panneau': "Le grand champ de Léon : de l'herbe à couper, des rubis à trouver !", 'pnjs': pnjs_champ, 'animaux': animaux_champ, 'minijeu': 'champ'}),
    ('Ferme', (3, 3), ferme, {'texte_panneau': "La ferme. Jeanne organise un concours d'œufs : va lui parler !", 'chiens_quete': ["12 7 q_jarre_pris q_jarre_trouve"], 'trouvailles': ["8 8 v_traces q_jarre_pris ind_f1 | Des traces de pattes sur le chemin...", "5 8 v_traces q_jarre_pris ind_f2 | Les traces tournent vers la jarre renversée !", "2 8 v_traces q_jarre_trouve ind_f3 | Les traces repartent vers la rivière, à l'ouest.", "4 9 v_jarres q_jarre_pris q_jarre_trouve | La jarre de Bastien ! Des traces de pattes mènent vers la rivière..."], 'pnjs': pnjs_ferme, 'animaux': animaux_ferme, 'passages': passages_ferme, 'minijeu': 'oeufs'}),
    # --- le sentier du sous-bois vers la propriété (y=4)
    ('Sentier1', (1, 4), sentier1, {'passages': passages_sentier1, 'teinte': (0.88, 0.96, 0.9, 1.0)}),
    ('Sentier2', (0, 4), sentier2, {'animaux': animaux_sentier, 'pnjs': pnjs_sentier2, 'teinte': (0.88, 0.96, 0.9, 1.0)}),
    # --- queue (y=4)
    ('RouteSud', (2, 4), route, {'texte_panneau': "Route du sud : en travaux. Passage interdit pour l'instant.", 'animaux': animaux_route, 'pnjs': pnjs_route, 'terrasses': terrasses_route, 'escaliers': escaliers_route}),
]
# HERBES À COUPER ("x y largeur hauteur", les obstacles sont sautés par le jeu) et POTS À RUBIS ("x y") : des rubis et des cœurs à chaque coin du village
HERBES = {
    'Verger': ["14 1 2 12", "16 7 7 2"],
    'GrandChemin': ["14 8 6 3", "1 9 6 3"],
    'TerrainGarde': ["16 3 8 8", "1 9 9 2"],
    'VillageOuest': ["3 10 7 3", "3 3 7 1"],
    'PlaceDuCoq': ["16 3 8 1", "7 9 4 2", "15 9 3 2"],
    'VillageEst': ["1 9 9 4"],
    'MaisonHeros': ["1 3 7 1", "4 9 12 2"],
    'Riviere': ["1 9 8 3", "14 9 9 3"],
    'RouteSud': ["1 5 9 5", "14 5 9 5"],
    'Champ': ["2 3 14 9"],
    'Sentier1': ["1 9 8 2", "14 9 8 2", "14 3 8 2"],
    'Sentier2': ["2 9 7 2", "14 9 9 2", "2 3 7 2"],
}
# HERBES EN MASSIFS : chaque rectangle devient des TOUFFES GROUPÉES (taches organiques) au lieu d'une grille pleine (effet « moquette »).
# Remettre False pour revenir aux rectangles pleins. Le Champ (mini-jeu) reste plein.
HERBES_ORGANIQUES = True
def _massifs(lignes, graine):
    import math
    out = []
    for lg in lignes:
        x0, y0, w, h = [int(v) for v in lg.split()]
        for y in range(y0, y0 + h):
            for x in range(x0, x0 + w):
                v = (math.sin(x * 0.85 + graine) + math.sin(y * 1.05 + graine * 1.7)
                     + math.sin((x + y) * 0.55 + graine * 0.6) + math.sin((x - y) * 0.7 + graine * 2.3))
                if v > -0.9 + 0.35 * ((x * 7 + y * 13 + graine) % 3):   # lisière irrégulière
                    out.append("%d %d 1 1" % (x, y))
    return out
if HERBES_ORGANIQUES:
    for _i, _k in enumerate(list(HERBES)):
        if _k != 'Champ':
            HERBES[_k] = _massifs(HERBES[_k], _i + 1)
POTS = {
    'PlaceDuCoq': ["3 3", "5 3", "18 3", "21 3"],
    'VillageOuest': ["3 12", "5 12"],
    'VillageEst': ["3 12", "5 12", "12 12"],
    'MaisonHeros': ["2 3", "6 3", "10 10", "15 3"],
    'TerrainGarde': ["2 1", "5 1", "22 9"],
    'Verger': ["10 3", "10 9"],
    'Sentier1': ["2 7"],
    'Sentier2': ["20 7"],
}
for _n, _gr, _g, _p in ecrans:
    if _n in HERBES:
        _p['herbes'] = HERBES[_n]
    if _n in POTS:
        _p['pots_village'] = POTS[_n]
    if _n in COFFRES:
        _p['coffres'], _p['secrets'] = COFFRES[_n]

# Intérieurs : en bas de la carte (rangée 5), dans une scène à part (Scenes/interieur.tscn)
interieurs = [
    ('InterieurHeros', (4, 5), int_heros, {'pnjs': pnjs_int_heros, 'passages': ["12 12 MaisonHeros 6 7", "16 6 $records"], 'style': 'cosy', 'papier_fixe': 10, 'sol_fixe': 'planches', 'decors_fixes': DECORS_HEROS, 'teinte': (1.0, 0.97, 0.92, 1.0),
        'indice': "Tu te réveilles chez toi. Aujourd'hui, c'est ton adoubement ! Parle à Maman, puis rejoins le capitaine à la caserne (à l'est de la place du village)."}),
    ('InterieurMaisonOuest', (2, 5), int_maison, {'passages': ["12 12 Propriete 11 7"], 'decorable': True, 'style': 'cosy', 'papier_fixe': 10, 'sol_fixe': 'planches', 'teinte': (1.0, 0.97, 0.92, 1.0), 'cases_vitales': VITALES_MAISON,
        'indice': "Ta maison ! Elle est encore bien nue... Un petit cadeau t'attend dans la malle : frappe-la avec ton épée pour décorer, changer le papier peint et le sol. Romane et Valentine vendent de quoi la rendre douillette !"}),
    ('InterieurBoutique', (0, 5), int_boutique, {'musique_ecran': 'res://Assets/Musique/the_shopkeeper_s_welcome.mp3', 'pnjs': pnjs_int_boutique, 'passages': ["12 12 PlaceDuCoq 5 7"], 'style': 'cosy', 'papier_fixe': 10, 'sol_fixe': 'planches', 'decors_fixes': DECORS_BOUTIQUE, 'teinte': (1.0, 0.97, 0.92, 1.0)}),
    ('InterieurStand', (1, 5), int_stand, {'musique_ecran': 'res://Assets/Musique/the_shopkeeper_s_welcome.mp3', 'pnjs': pnjs_int_stand, 'passages': ["12 12 VillageOuest 17 7"], 'minijeu': 'tir', 'style': 'cosy', 'papier_fixe': 10, 'sol_fixe': 'planches', 'decors_fixes': DECORS_STAND, 'teinte': (1.0, 0.97, 0.92, 1.0)}),
    ('InterieurCaserne', (3, 5), int_caserne, {'pnjs': pnjs_int_caserne, 'passages': ["12 12 VillageEst 19 7"], 'style': 'cosy', 'papier_fixe': 10, 'sol_pierre': True, 'decors_fixes': DECORS_CASERNE, 'teinte': (0.95, 0.98, 1.0, 1.0)}),
]
depart = (4 * 400 + 7 * 16 + 8, 5 * 224 + 6 * 16 + 3)   # nouvelle partie : dans la maison du héros, à côté du lit


# Sorties de chaque écran (N, S, E, O) ; `profondeurs` = longueur du chemin creusé quand ce n'est pas la valeur par défaut (voir ouvrir())
SORTIES = {
    'TempleGauche': ('S', temple_g), 'AlleeGauche': ('NSEO', allee_g), 'AlleeDroite': ('NSOE', allee_d), 'Parvis': ('SOE', parvis), 'TempleDroit': ('S', temple_d), 'Queue': ('S', queue),
    'BoisSecret': ('E', bois), 'SourceSecrete': ('O', source),
    'Verger': ('NS', verger), 'GrandChemin': ('NS', grand), 'TerrainGarde': ('NS', terrain),
    'VillageOuest': ('NES', ouest), 'Propriete': ('E', prop), 'Sentier1': ('NO', sentier1), 'Sentier2': ('EO', sentier2), 'PlaceDuCoq': ('NOES', place), 'VillageEst': ('NOS', est),
    'MaisonHeros': ('NOES', heros), 'Champ': ('E', champ), 'Riviere': ('NOES', riviere), 'Ferme': ('NO', ferme), 'RouteSud': ('N', route),
}
PROFONDEURS = {'AlleeGauche': {'O': 8}, 'AlleeDroite': {'E': 8}, 'BoisSecret': {'E': 12}, 'SourceSecrete': {'O': 12}, 'Propriete': {'E': 6}, 'PlaceDuCoq': {'N': 4, 'S': 4, 'E': 6, 'O': 6}, 'Riviere': {'N': 2}, 'Parvis': {'S': 6, 'O': 12, 'E': 12}, 'TempleGauche': {'S': 2}, 'TempleDroit': {'S': 2}, 'Queue': {'S': 2}}
RELIEF = {'GrandChemin': (terrasses_grand, escaliers_grand), 'Parvis': (terrasses_parvis, escaliers_parvis), 'VillageEst': (terrasses_est, escaliers_est), 'Verger': (terrasses_verger, escaliers_verger), 'TerrainGarde': (terrasses_terrain, escaliers_terrain), 'RouteSud': (terrasses_route, escaliers_route)}
for _nom, (_s, _g) in SORTIES.items():
    finaliser(_g, _s, PROFONDEURS.get(_nom), *RELIEF.get(_nom, ((), ())))
put(allee_g, 'b', (8, 6), (8, 8))      # les buissons qui flanquent les ronces (8,7)
put(allee_d, 'b', (16, 6), (16, 8))    # idem (16,7)
for _nom, (_g, _x0, _x1, _y0, _y1) in CLAIRIERES.items():
    for _y in range(_y0, _y1 + 1):
        for _x in range(_x0, _x1 + 1):
            _g[_y][_x] = '.'
# décor des clairières
put(bois, 'u', (15, 3)); put(bois, 'B', (8, 1), (16, 1), (8, 4)); put(bois, 'r', (14, 3))
for _c, _pts in (('f', [(9, 1), (10, 2), (13, 1), (15, 2)]), ('g', [(11, 3), (14, 1), (9, 4)]), ('w', [(10, 1), (12, 4), (16, 3), (8, 3)])):
    put(bois, _c, *_pts)
put(source, 'r', (8, 3), (15, 4)); put(source, 'B', (8, 1), (16, 1), (16, 4)); put(source, 'u', (9, 4))
for _x in range(10, 15):
    for _y in (1, 2): source[_y][_x] = '~'
for _c, _pts in (('f', [(9, 1), (15, 1), (15, 2), (11, 4)]), ('g', [(16, 3), (13, 4)]), ('w', [(8, 2), (14, 4), (12, 3)])):
    put(source, _c, *_pts)


# --- COHÉRENCE DU DÉCOR : un tonneau, une caisse ou un pot ne traîne jamais seul au milieu d'un pré ---
# Règle : ils vivent CONTRE un bâtiment (mur d'une maison), un étal, un puits ou la girouette.
# Les orphelins sont retirés ; chaque maison reçoit ensuite, sur ses côtés, un petit tas logique (tonneau + caisse à droite, pots à gauche).
ANCRES = set(TAILLES_MAISONS) - set('FGJH') | set('EWQ')
def _voisin(g, x, y, lettres):
    """Vrai si la case (x, y) touche (8 voisins) une case d'un objet dont la lettre est dans `lettres`."""
    for yy in range(H):
        for xx in range(W):
            if g[yy][xx] in lettres:
                for (cx, cy) in cases_objet(g, xx, yy):
                    if max(abs(cx - x), abs(cy - y)) <= 1 and (cx, cy) != (x, y): return True
    return False
def _libre(g, x, y):
    return 1 <= x < W - 1 and 2 <= y < H - 2 and g[y][x] == '.'
EXEMPTES = {'TerrainGarde', 'Ferme', 'Champ'}   # estrade d'entraînement, ferme et champ : leur logique est propre
ANCRES_BANNIERE = ANCRES | set('FGJHUVXCDQK')
RAPPORT = {'bannieres': 0, 'orphelins': 0, 'fleurs': 0, 'pots': 0, 'ajoutes': 0}
for _nom, _gr, _g, _p in ecrans:
    if _nom in EXEMPTES: continue
    for y in range(H):
        for x in range(W):
            c = _g[y][x]
            if c in 'ox' and not _voisin(_g, x, y, ANCRES | set('%')): _g[y][x] = '.'; RAPPORT['orphelins'] += 1       # 1) tonneaux / caisses orphelins
            elif c == 'j' and not _voisin(_g, x, y, ANCRES_BANNIERE): _g[y][x] = '.'; RAPPORT['bannieres'] += 1         # 2) drapeaux qui flottent sur rien
            elif c in 'fgw':                                                                                          # 3) fleur seule au milieu d'un pré
                if not _voisin(_g, x, y, ANCRES) and not any(_g[yy][xx] in 'fgw' for yy in range(max(0, y - 2), min(H, y + 3)) for xx in range(max(0, x - 2), min(W, x + 3)) if (xx, yy) != (x, y)):
                    _g[y][x] = '.'; RAPPORT['fleurs'] += 1
    for y in range(H):   # 4bis) la place est un vrai lieu de vie : deux bancs face à la girouette
        for x in range(W):
            if _g[y][x] == 'Q': _g[y + 4][x - 2] = '%'; _g[y + 4][x + 3] = '%'; RAPPORT['ajoutes'] += 2
    maisons_ici = [(x, y, _g[y][x]) for y in range(H) for x in range(W) if _g[y][x] in ANCRES - set('EWQ')]
    pots = [tuple(map(int, q.split())) for q in _p.get('pots_village', [])]
    n0 = len(pots)
    pots = [q for q in pots if _voisin(_g, q[0], q[1], ANCRES | set('ox6'))]   # 4) pots orphelins retirés
    RAPPORT['pots'] += n0 - len(pots)
    for k, (x, y, c) in enumerate(maisons_ici):   # 5) décor logique de chaque maison : bac à fleurs à gauche, bûches (ou tonneau) à droite
        w, h = TAILLES_MAISONS[c]
        bas = y + h - 1
        if _libre(_g, x - 2, bas) and _libre(_g, x - 1, bas): _g[bas][x - 2] = '7'; RAPPORT['ajoutes'] += 1
        elif _libre(_g, x - 1, bas): _g[bas][x - 1] = '8' if k % 2 else '0'; RAPPORT['ajoutes'] += 1
        if _libre(_g, x + w, bas) and _libre(_g, x + w + 1, bas): _g[bas][x + w] = '6'; RAPPORT['ajoutes'] += 1
        elif _libre(_g, x + w, bas): _g[bas][x + w] = 'o'; RAPPORT['ajoutes'] += 1
    if pots: _p['pots_village'] = ["%d %d" % q for q in pots]
    elif 'pots_village' in _p: del _p['pots_village']
print('[cohérence] retirés :', RAPPORT)
for _x in range(W):   # Queue : sous la façade, la bande de sol de l'image (haies sur les bords)
    for _y in (12, 13):
        queue[_y][_x] = ':' if _x in (11, 12, 13) else '.'
for _y in (12, 13):
    queue[_y][0] = 'b'; queue[_y][W - 1] = 'b'
for _x in range(W):
    if _x not in (11, 12, 13): queue[13][_x] = 'b'
queue[12][1] = 'q'
finaliser(prop_revele, 'E', PROFONDEURS['Propriete'])
finaliser(parvis_revele, 'NSOE', PROFONDEURS['Parvis'], terrasses_parvis, escaliers_parvis)
finaliser(temple_d_ouvert, 'S', {'S': 2})


def ecrire_scene():
    out = '''[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://Scripts/world.gd" id="1"]
[ext_resource type="PackedScene" path="res://Scenes/exterieur.tscn" id="2"]
[ext_resource type="PackedScene" path="res://Scenes/player.tscn" id="3"]
[ext_resource type="PackedScene" path="res://Scenes/interieur.tscn" id="4"]

; FICHIER GÉNÉRÉ par Outils/generer_village.py : modifie les plans là-bas, pas ici.

[node name="World" type="Node2D"]
script = ExtResource("1")
musique = "res://Assets/Musique/First Light in the Village.mp3"
donjon = false

'''
    for nom, (gx, gy), g, props in ecrans + interieurs:
        out += '[node name="%s" parent="." instance=ExtResource("%s")]\n' % (nom, "4" if nom.startswith("Interieur") else "2")
        out += 'grille = Vector2i(%d, %d)\n' % (gx, gy)
        for k, v in props.items():
            if isinstance(v, bool):
                out += '%s = %s\n' % (k, 'true' if v else 'false')
                continue
            if isinstance(v, int):
                out += '%s = %d\n' % (k, v)
                continue
            if v and isinstance(v[0], list):   # un plan (liste de rangées-listes) : on le transforme en texte seulement ICI, une fois finalisé
                v = [''.join(r) for r in v]
            if isinstance(v, tuple):   # une couleur (r, g, b, a)
                out += '%s = Color(%s)\n' % (k, ', '.join(str(c) for c in v))
            elif isinstance(v, list):   # liste de textes -> PackedStringArray
                out += '%s = PackedStringArray(%s)\n' % (k, ', '.join('"%s"' % e for e in v))
            else:
                out += '%s = "%s"\n' % (k, v)
        out += 'layout = %s\n\n' % sortie(g)
    out += '''[node name="Player" parent="." instance=ExtResource("3")]
position = Vector2(%d, %d)

[node name="Camera2D" type="Camera2D" parent="."]
''' % depart
    with open(os.path.join(RACINE, "Scenes/village.tscn"), "w", encoding="utf-8") as f:
        f.write(out)
    print("village.tscn écrit :", [e[0] for e in ecrans + interieurs])


# --- Aperçu (même logique que Scripts/exterieur.gd) ---------------------------------------
def touffe(g, x, y, gx, couvertes):
    if (x * 37 + y * 91 + gx * 13) % 6 != 0 or g[y][x] != '.' or (x, y) in couvertes:
        return False
    est = lambda xx, yy: g[min(max(yy, 0), H - 1)][min(max(xx, 0), W - 1)] == ':'
    return not any(est(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))


def apercu(fichier):
    from PIL import Image
    pack = os.path.join(RACINE, "Assets/Ninja_adventure/Backgrounds/Tilesets/")
    planches = {"SOL": Image.open(pack + "TilesetFloor.png").convert("RGBA"),
                "NATURE": Image.open(pack + "TilesetNature.png").convert("RGBA"),
                "MAISONS": Image.open(pack + "TilesetHouse.png").convert("RGBA")}
    tuiles = os.path.join(RACINE, "Assets/Gemini/tuiles/")
    # Objets Gemini : lettre -> (image, emprise en cases) (même table que Scripts/exterieur.gd::OBJETS_G)
    gem = {"A": ("v_arbre_a", 2, 2), "a": ("v_arbre_b", 2, 2), "P": ("v_sapin", 2, 2), "b": ("v_buisson", 1, 1), "B": ("v_buisson_baies", 1, 1),
           "f": ("v_tournesol", 1, 1), "g": ("v_fleur_rouge", 1, 1), "w": ("v_marguerite", 1, 1), "o": ("v_tonneau", 1, 1),
           "x": ("v_caisse", 1, 1), "n": ("v_panneau", 1, 1), "u": ("v_souche", 1, 1), "r": ("v_roche", 2, 2), "j": ("v_banniere", 1, 2),
           "W": ("v_puits", 2, 2), "e": ("v_cloture", 2, 1), "z": ("v_poteau", 1, 1), "M": ("v_maison_orange", 5, 4), "N": ("v_maison_bleue", 5, 4), "T": ("v_maison_chaume", 5, 4),
           "R": ("v_maison_rouge", 5, 4), "S": ("v_maison_pierre", 5, 4), "K": ("v_maison_caserne", 7, 4), "L": ("v_maison_bois", 5, 4)}
    objets = {"Q": ("tuile:girouette_mat", None)}
    xs = [e[1][0] for e in ecrans]; ys = [e[1][1] for e in ecrans]
    mx, my = min(xs), min(ys)
    img = Image.new("RGBA", ((max(xs) - mx + 1) * 400, (max(ys) - my + 1) * 224), (0, 0, 0, 255))

    def region(planche, r, dest):
        x, y, w, h = r
        img.alpha_composite(planches[planche].crop((x * 16, y * 16, (x + w) * 16, (y + h) * 16)), dest)

    for nom, (gx, gy), g, props in ecrans:
        ox, oy = (gx - mx) * 400, (gy - my) * 224
        est = lambda x, y: g[min(max(y, 0), H - 1)][min(max(x, 0), W - 1)] == ':'
        for y in range(H):
            for x in range(W):
                d = (ox + x * 16, oy + y * 16)
                if est(x, y):
                    bits = (1 if est(x, y - 1) else 0) | (2 if est(x, y + 1) else 0) | (4 if est(x - 1, y) else 0) | (8 if est(x + 1, y) else 0)
                    if bits == 15:
                        nom_t = "v_chemin_f%d" % ((1 if not est(x + 1, y - 1) else 0) | (2 if not est(x - 1, y - 1) else 0) | (4 if not est(x + 1, y + 1) else 0) | (8 if not est(x - 1, y + 1) else 0))
                    else:
                        nom_t = "v_chemin_%d" % bits
                else:
                    h = (x * 73 + y * 151 + gx * 31 + gy * 17) % 13
                    nom_t = "v_herbe_sol_%d" % (h + 1) if h < 2 else "v_herbe_sol"
                img.alpha_composite(Image.open(tuiles + nom_t + ".png").convert("RGBA"), d)
        for y in range(H):
            for x in range(W):
                c = g[y][x]; d = (ox + x * 16, oy + y * 16)
                if c in gem:
                    nom_g, ew, eh = gem[c]
                    im_g = Image.open(tuiles + nom_g + ".png").convert("RGBA")
                    img.alpha_composite(im_g, (round(ox + (x + ew / 2) * 16 - im_g.width / 2), round(oy + (y + eh) * 16 - im_g.height)))
                elif c in objets:
                    planche, r = objets[c]
                    if planche.startswith("tuile:"):
                        img.alpha_composite(Image.open(tuiles + planche[6:] + ".png").convert("RGBA"), d)
                    else:
                        region(planche, r, d)
                elif c == "E":
                    region("MAISONS", (16, 16, 3, 1), (d[0], d[1] + 16))
                    region("MAISONS", (16, 13, 3, 1), d)
        couvertes = set()
        for y in range(H):
            for x in range(W):
                c = g[y][x]
                taille = {"E": (3, 2), "Q": (3, 4)}.get(c) or ((gem[c][1], gem[c][2]) if c in gem else None)
                if taille:
                    couvertes |= {(x + i, y + j) for i in range(taille[0]) for j in range(taille[1])}
        for y in range(H):   # le coq de la girouette, au sommet du mât
            for x in range(W):
                if g[y][x] == "Q":
                    coq = Image.open(tuiles + "girouette_coq.png").convert("RGBA")
                    img.alpha_composite(coq, (ox + x * 16 + 24 - coq.width // 2, oy + y * 16 + 17 - coq.height))
        for y in range(H):
            for x in range(W):
                if touffe(g, x, y, gx, couvertes):
                    gh = Image.open(tuiles + ["v_herbe_1", "v_herbe_2"][(x * 7 + y * 3) % 2] + ".png").convert("RGBA")
                    img.alpha_composite(gh, (ox + x * 16 + (16 - gh.width) // 2, oy + y * 16 + 16 - gh.height))
        for ligne in props.get('pnjs', []):
            tete = ligne.split('|')[0].split()
            sheet = Image.open(os.path.join(RACINE, "Assets/Ninja_adventure/Actor/Character/%s/SeparateAnim/Idle.png" % tete[0])).convert("RGBA")
            f = ["bas", "haut", "gauche", "droite"].index(tete[3])
            img.alpha_composite(sheet.crop((f * 16, 0, f * 16 + 16, 16)), (ox + int(tete[1]) * 16, oy + int(tete[2]) * 16 - 3))
        for ligne in props.get('animaux', []):
            c, x, y = ligne.split()
            fich = {"c": "Chicken/SpriteSheetWhite", "h": "Chicken/SpriteSheetBrown", "k": "Cat/SpriteSheet", "d": "Dog/SpriteSheet"}[c]
            a = Image.open(os.path.join(RACINE, "Assets/Ninja_adventure/Actor/Animal/%s.png" % fich)).convert("RGBA").crop((0, 0, 16, 16))
            img.alpha_composite(a, (ox + int(x) * 16, oy + int(y) * 16 - 3))
    img.resize((img.width * 2, img.height * 2), Image.NEAREST).save(fichier)
    print("aperçu écrit :", fichier)


if __name__ == "__main__":
    ecrire_scene()
    if len(sys.argv) > 1:
        apercu(sys.argv[1])
