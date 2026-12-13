"""Outil de développement : écrit Scenes/corps.tscn (le DONJON FINAL du coq : la Forteresse, de la queue à la cour du GARDIEN).
Usage : python3 Outils/generer_corps.py
On y entre par la façade de la QUEUE (écran « Queue » du village, voir generer_village.py). 7 écrans à traverser, 10 salles en tout :

    Vestibule (0,4)  -> Choix (0,3) -> [ voie de la FORCE (gauche) : G1 (-1,3) -> G2 (-1,2) -> G3 (-1,1) ]  -> Couloir (0,1) -> Arene (0,0)
                                        [ voie de la SAGESSE (droite) : D1 (1,3) -> D2 (1,2) -> D3 (1,1) ]  ->

  - Vestibule = la queue du coq (éventail de 5 couloirs, peint) ; Choix = la salle où une voix demande « fort ou sage ? » (porte de gauche / de droite) :
    franchir la porte pose le drapeau `voie_force` ou `voie_sagesse` (le 1er choix compte) ;
  - FORCE : 3 salles de MONSTRES (squelettes, gobelins, chef gobelin ; aucun dégât : un coup te ramène au début de la salle ; tous battus = la porte s'ouvre) ;
  - SAGESSE : 3 salles d'ÉNIGMES (devinettes à 4 réponses ; une mauvaise réponse fait surgir des squelettes) ;
  - Couloir = le carrefour où les deux voies se rejoignent ; Arene = la cour : le Gardien s'avance, menaçant ; voie de la force = combat, voie de la sagesse = il félicite.
Les grilles descendent vers le bas de l'écran : monter à l'écran = aller vers y plus petit. L'arène reste en (0,0) (le Gardien y a ses coordonnées).
Lettres des plans : voir l'en-tête de Scripts/room.gd. Une salle = 25 x 14 cases ; murs du bord de 2 cases.
"""
import os
W, H = 25, 14
RACINE = os.path.join(os.path.dirname(__file__), "..")


def sortie(g): return 'PackedStringArray(' + ', '.join('"' + ''.join(r) + '"' for r in g) + ')'


# --- ARÈNE (0,0) : la COUR du château (voir Coq_forteresse.jpg) : un octogone d'herbe ceint d'un chemin de pierre, braseros, statues ; le Gardien attend au fond.
arene = [['#'] * W for _ in range(H)]
for y in range(2, 12):
    for x in range(2, 23):
        coupe = min((x - 2) + (y - 2), (22 - x) + (y - 2), (x - 2) + (11 - y), (22 - x) + (11 - y)) < 3   # coins coupés : octogone
        arene[y][x] = '#' if coupe else '.'
for y in range(4, 10):             # l'herbe de la cour
    for x in range(5, 20):
        arene[y][x] = ';'
for y in range(2, 12):             # l'herbe déborde sur le chemin de pierre de la cour : des plaques, pas un cadre régulier
    for x in range(2, 23):
        if arene[y][x] == '.' and (x * 7 + y * 13 + x * y) % 4 == 0 and not (11 <= x <= 13):
            arene[y][x] = ';'
for y in range(3, 12):             # chemin de pierre jusqu'au Gardien
    for x in range(11, 14):
        arene[y][x] = '.'
for y in range(12, 14):            # la grande porte du bas (retour au parvis)
    for x in range(11, 14):
        arene[y][x] = '.'
for (x, y) in [(6, 5), (18, 5), (6, 8), (18, 8)]:
    arene[y][x] = 'S'              # statues de chevaliers : obstacles
for (x, y) in [(4, 4), (20, 4), (3, 6), (21, 6), (4, 9), (20, 9)]:
    arene[y][x] = 'B'              # SIX braseros autour de la cour (comme sur l'image)
arene[2][8] = 'O'; arene[2][16] = 'O'   # statues d'oiseau au fond

def vide():
    g = [['#'] * W for _ in range(H)]
    return g


def sol(g, x0, x1, y0, y1, c='.'):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = c


# --- COULOIR (0,1) : le CARREFOUR où les deux voies se rejoignent (on arrive par l'ouest ou par l'est) puis on monte vers la cour par un grand tapis rouge.
couloir = [['#'] * W for _ in range(H)]
sol(couloir, 8, 16, 2, 11)           # la salle centrale
sol(couloir, 0, 7, 5, 8); sol(couloir, 17, 24, 5, 8)   # les deux branches (ouest : voie de la force, est : voie de la sagesse)
sol(couloir, 11, 13, 0, 1)           # la montée vers la cour
for y in range(0, 12):
    for x in (11, 12, 13):
        couloir[y][x] = 'T'
for x in range(8, 17):
    if couloir[6][x] == '.': couloir[6][x] = 'T'
    if couloir[7][x] == '.': couloir[7][x] = 'T'
for (x, y) in [(8, 3), (16, 3), (8, 10), (16, 10)]:
    couloir[y][x] = 'B'              # flammes aux angles
for (x, y) in [(9, 4), (15, 4), (9, 9), (15, 9)]:
    couloir[y][x] = 'S'              # statues de gardes

# --- VESTIBULE (0,2) : la QUEUE du coq (voir Coq_forteresse.jpg) : CINQ COULOIRS DE TERRE qui se rejoignent à la porte d'entrée (en bas) et s'écartent
# en éventail vers le donjon rond ; une flamme brûle au bout de chacun ; seul le couloir du milieu continue vers le corps.
# L'éventail est PEINT (Outils/fabriquer_vestibule.py) : le plan ne sert qu'aux collisions ; tapis rouge sur le couloir du milieu, flammes au bout des 4 couloirs extérieurs.
import sys
sys.path.insert(0, os.path.dirname(__file__))
import fabriquer_vestibule
fabriquer_vestibule.fabriquer()
vestibule = [list(r) for r in fabriquer_vestibule.plan()]
for y in range(H):
    for x in (11, 12, 13):
        if vestibule[y][x] == '.':
            vestibule[y][x] = 'T'
for (x, y) in [(3, 10), (6, 10), (18, 10), (21, 10), (10, 10), (14, 10)]:
    vestibule[y][x] = 'B'                      # flammes des 6 tours du bas, comme sur l'image
passages_vestibule = ['%d 13 @village:Queue 12 12' % x for x in (11, 12, 13)]

GARDIEN = (12 * 16 + 8, 3 * 16 + 11)     # au fond de la salle, pieds sur la case (12,3)
JOUEUR = (12 * 16 + 8, 4 * 224 + 11 * 16 + 3)   # case (12,11) du vestibule (seulement si on lance la scène directement)


def pos(gx, gy, cx, cy):   # position dans le monde (point d'entrée d'une salle, quand on est pris par un monstre)
    return 'Vector2(%d, %d)' % (gx * 400 + cx * 16 + 8, gy * 224 + cy * 16 + 3)


# --- CHOIX (0,3) : la salle où une voix demande « fort ou sage ? ». Entrée par le bas (la queue), porte de GAUCHE = la force, porte de DROITE = la sagesse.
choix = [['#'] * W for _ in range(H)]
sol(choix, 2, 22, 2, 11); sol(choix, 11, 13, 12, 13)
sol(choix, 0, 1, 5, 8); sol(choix, 23, 24, 5, 8)      # les deux sorties : ouest (force), est (sagesse)
for y in range(6, 8):
    for x in range(2, 23): choix[y][x] = 'T'              # tapis qui va d'une porte à l'autre
for y in range(8, 12):
    for x in (11, 12, 13): choix[y][x] = 'T'              # et qui descend vers l'entrée
for (x, y) in [(3, 4), (3, 9)]: choix[y][x] = 'S'         # côté force : chevaliers en armes
for (x, y) in [(21, 4), (21, 9)]: choix[y][x] = 'O'       # côté sagesse : coqs de pierre
for (x, y) in [(5, 3), (19, 3), (5, 10), (19, 10), (8, 3), (16, 3)]: choix[y][x] = 'B'
PAROLES = [
    "Bienvenue, recrue. Tu as déjoué les épreuves des pavillons de gauche et de droite.",
    "Mais être un garde, ce n'est pas seulement battre des ailes.",
    "Si tu penses qu'un garde doit avant tout être FORT, prends la porte de gauche.",
    "Si tu penses qu'un garde doit avant tout être SAGE, prends la porte de droite.",
    "Choisis. Le Gardien t'attend au bout de la Forteresse, et il se souviendra de ton choix."]


# --- VOIE DE LA FORCE (gauche) : 3 salles de monstres. Entrée à l'est (G1) puis par le bas (G2, G3) ; porte du haut qui s'ouvre quand tous les monstres sont battus ;
#     G3 sort par l'EST vers le carrefour. Aucun dégât : un monstre qui te touche te ramène à l'entrée de la salle.
def salle_combat(entree='bas', sortie='haut', obstacles=()):
    g = [['#'] * W for _ in range(H)]
    sol(g, 2, 22, 2, 11)
    if entree == 'bas': sol(g, 11, 13, 12, 13)
    if entree == 'est': sol(g, 23, 24, 5, 8)
    if sortie == 'haut':
        sol(g, 11, 13, 0, 1)
        for x in (11, 12, 13): g[0][x] = 'D'; g[1][x] = 'D'
    if sortie == 'est':
        sol(g, 23, 24, 5, 8)
        for y in range(5, 9): g[y][23] = 'D'
    for (c, x, y) in obstacles: g[y][x] = c
    return g

g1 = salle_combat('est', 'haut', [('S', 8, 5), ('S', 8, 8), ('S', 16, 5), ('S', 16, 8), ('B', 4, 3), ('B', 20, 3), ('B', 4, 10), ('B', 20, 10)])
g2 = salle_combat('bas', 'haut', [('S', 7, 4), ('S', 17, 4), ('S', 7, 9), ('S', 17, 9), ('B', 3, 6), ('B', 21, 6), ('V', 2, 2), ('V', 22, 2)])
g3 = salle_combat('bas', 'est', [('S', 6, 5), ('S', 6, 8), ('S', 18, 3), ('S', 18, 10), ('B', 3, 3), ('B', 3, 10), ('B', 12, 3), ('V', 2, 11), ('V', 22, 11)])
ENNEMIS_G = [
    ['squelette 5 4', 'squelette 5 9', 'squelette 11 3'],
    ['squelette 4 3', 'squelette 20 10', 'gobelin 10 6', 'gobeline 14 6'],
    ['chef_gobelin 10 5', 'gobelin 6 3', 'gobeline 16 10', 'squelette 4 10', 'squelette 20 3'],
]


# --- VOIE DE LA SAGESSE (droite) : 3 salles de devinettes. Même mécanique que la dernière plume de l'aile droite :
#     un sage (La Magicienne) pose la devinette ; on frappe, à l'épée, la tablette qui porte la bonne réponse. Une mauvaise réponse : des squelettes surgissent.
def salle_devinette(entree='bas', sortie='haut'):
    g = [['#'] * W for _ in range(H)]
    sol(g, 2, 22, 2, 11)
    if entree == 'bas': sol(g, 11, 13, 12, 13)
    if entree == 'ouest': sol(g, 0, 1, 5, 8)
    if sortie == 'haut':
        sol(g, 11, 13, 0, 1)
        for x in (11, 12, 13): g[0][x] = 'D'; g[1][x] = 'D'
    if sortie == 'ouest':
        sol(g, 0, 1, 5, 8)
        for y in range(5, 9): g[y][1] = 'D'
    for (x, y) in [(2, 7), (22, 7)]: g[y][x] = 'B'
    for (x, y) in [(2, 11), (22, 11), (2, 2), (22, 2)]: g[y][x] = 'V'
    return g

d1 = salle_devinette('ouest', 'haut'); d2 = salle_devinette('bas', 'haut'); d3 = salle_devinette('bas', 'ouest')
REP_X = (5, 9, 15, 19)
DEVINETTES = [
    (["L'or", 'Le pain', 'Le savoir', 'Le gâteau'], 2, "Plus je suis partagé, plus je grandis. Qui suis-je ?"),
    (['Le bouclier', 'Le serment', 'Le courage', 'Le silence'], 1, "Je suis plus fort que l'épée, mais je ne pèse rien. On me donne, on me promet ; si je suis brisé, rien ne me répare. Qui suis-je ?"),
    (['Le coq', "L'homme", 'Le chien', 'Le cheval'], 1, "Quel être marche à quatre pattes le matin, sur deux à midi, et sur trois le soir ?"),
]
def tablettes(mots):
    return 'PackedStringArray(%s)' % ', '.join('"%d 4 %s"' % (x, m) for x, m in zip(REP_X, mots))
def sage(texte, drapeau):
    dit = ' // '.join(t.strip() for t in texte.replace('? ', '?. ').split('. ') if t.strip())
    ligne = "Sage 12 9 bas! | La Magicienne | [%s] Bien répondu, jeune garde. La porte t'est ouverte. ## Écoute ma devinette, jeune garde. // %s // Frappe la tablette qui porte la bonne réponse." % (drapeau, dit)
    return 'PackedStringArray("%s")' % ligne.replace('"', "'")


def paquet(lignes): return 'PackedStringArray(%s)' % ', '.join('"%s"' % l.replace('"', "'") for l in lignes)

# (nom, grille, plan, teinte, propriétés supplémentaires)
salles = [
    ('Arene', (0, 0), arene, (0.9, 0.95, 1.1), {'ciel_ouvert': 'true', 'ciel_etoile': 'true'}),
    ('Couloir', (0, 1), couloir, (1.0, 0.93, 0.85), {'sol_style': 'notes'}),
    ('Choix', (0, 3), choix, (1.0, 0.95, 0.88), {'discours': paquet(PAROLES), 'nom_discours': 'La voix de la Forteresse'}),
    ('Vestibule', (0, 4), vestibule, (0.92, 0.95, 1.1), {'ciel_ouvert': 'true', 'fond_image': 'fond_vestibule', 'passages': 'PackedStringArray(%s)' % ', '.join('"%s"' % p for p in passages_vestibule)}),
    # voie de la FORCE (colonne x = -1)
    ('Force1', (-1, 3), g1, (1.1, 0.93, 0.88), {'voie_si_entree': 'force', 'ennemis': paquet(ENNEMIS_G[0]), 'drapeau_ennemis': 'force_1', 'drapeau_porte': 'force_1', 'retour': pos(-1, 3, 22, 6), 'sol_style': 'suie'}),
    ('Force2', (-1, 2), g2, (1.12, 0.92, 0.86), {'ennemis': paquet(ENNEMIS_G[1]), 'drapeau_ennemis': 'force_2', 'drapeau_porte': 'force_2', 'retour': pos(-1, 2, 12, 11), 'sol_style': 'suie'}),
    ('Force3', (-1, 1), g3, (1.15, 0.9, 0.84), {'ennemis': paquet(ENNEMIS_G[2]), 'drapeau_ennemis': 'force_3', 'drapeau_porte': 'force_3', 'retour': pos(-1, 1, 12, 11), 'sol_style': 'suie'}),
    # voie de la SAGESSE (colonne x = 1)
    ('Sagesse1', (1, 3), d1, (0.92, 0.97, 1.1), {'voie_si_entree': 'sagesse', 'drapeau_porte': 'sagesse_1', 'reponses': tablettes(DEVINETTES[0][0]), 'bonne_reponse': str(DEVINETTES[0][1]), 'retour': pos(1, 3, 2, 6), 'pnjs': sage(DEVINETTES[0][2], 'sagesse_1'), 'sol_style': 'marbre_clair'}),
    ('Sagesse2', (1, 2), d2, (0.9, 0.95, 1.12), {'drapeau_porte': 'sagesse_2', 'reponses': tablettes(DEVINETTES[1][0]), 'bonne_reponse': str(DEVINETTES[1][1]), 'retour': pos(1, 2, 12, 11), 'pnjs': sage(DEVINETTES[1][2], 'sagesse_2'), 'sol_style': 'marbre_clair'}),
    ('Sagesse3', (1, 1), d3, (0.88, 0.94, 1.15), {'drapeau_porte': 'sagesse_3', 'reponses': tablettes(DEVINETTES[2][0]), 'bonne_reponse': str(DEVINETTES[2][1]), 'retour': pos(1, 1, 12, 11), 'pnjs': sage(DEVINETTES[2][2], 'sagesse_3'), 'sol_style': 'marbre_clair'}),
]

out = '''[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://Scripts/world.gd" id="1"]
[ext_resource type="PackedScene" path="res://Scenes/room.tscn" id="2"]
[ext_resource type="PackedScene" path="res://Scenes/player.tscn" id="3"]
[ext_resource type="Script" path="res://Scripts/gardien.gd" id="4"]

; FICHIER GÉNÉRÉ par Outils/generer_corps.py : modifie le plan là-bas, pas ici.

[node name="World" type="Node2D"]
script = ExtResource("1")
musique = "res://Assets/Ninja_adventure/Audio/Musics/24 - Final Area.ogg"
cote = "corps"
'''
for nom, (gx, gy), g, c, ex in salles:
    out += '\n[node name="%s" parent="." instance=ExtResource("2")]\n' % nom
    if (gx, gy) != (0, 0): out += 'grille = Vector2i(%d, %d)\n' % (gx, gy)
    out += 'teinte = Color(%s, %s, %s, 1)\n' % c
    for k, v in ex.items():
        brut = v in ('true', 'false') or v.startswith(('Vector2(', 'PackedStringArray(')) or k == 'bonne_reponse'
        out += ('%s = %s\n' % (k, v)) if brut else ('%s = "%s"\n' % (k, v.replace('"', '\\"')))
    out += 'layout = %s\n' % sortie(g)
out += '''
[node name="Gardien" type="CharacterBody2D" parent="."]
position = Vector2(%d, %d)
script = ExtResource("4")

[node name="Player" parent="." instance=ExtResource("3")]
position = Vector2(%d, %d)

[node name="Camera2D" type="Camera2D" parent="."]
''' % (GARDIEN[0], GARDIEN[1], JOUEUR[0], JOUEUR[1])
open(os.path.join(RACINE, 'Scenes', 'corps.tscn'), 'w', encoding='utf-8').write(out)
print("corps.tscn écrit :", [s[0] for s in salles])
