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


# --- Les salles PEINTES (images Gemini, Outils/traiter_forteresse.py) : choix, 3 salles de force, 3 de sagesse, carrefour.
# Leurs plans de collisions et leurs flammes viennent de Outils/forteresse_plans.json (à relancer si une image change).
import json
PEINTES = json.load(open(os.path.join(os.path.dirname(__file__), 'forteresse_plans.json'), encoding='utf-8'))


def peinte(nom, portes=()):
    """Plan de la salle peinte `nom` (fond_<nom>), avec des portes D posées sur les cases données."""
    g = [list(r) for r in PEINTES['fond_' + nom]['plan']]
    for (x, y) in portes:
        g[y][x] = 'D'
    return g


def feux(nom): return 'PackedStringArray(%s)' % ', '.join('"%s"' % f for f in PEINTES['fond_' + nom]['feux'])


def proprietes_peintes(nom):
    t = PEINTES['fond_' + nom].get('tunnels', [])
    p = {'fond_image': 'fond_' + nom, 'feux_peints': feux(nom)}
    if t:
        p['tunnels'] = 'PackedStringArray(%s)' % ', '.join('"%s"' % x for x in t)
    return p


# --- COULOIR (0,1) : le CARREFOUR en croix où les deux voies se rejoignent (on arrive par l'ouest ou par l'est), puis on monte vers la cour.
couloir = peinte('carrefour')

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
choix = peinte('choix')
PAROLES = [
    "Bienvenue, recrue. Tu as déjoué les épreuves des pavillons de gauche et de droite.",
    "Mais être un garde, ce n'est pas seulement battre des ailes.",
    "Si tu penses qu'un garde doit avant tout être FORT, prends la porte de gauche.",
    "Si tu penses qu'un garde doit avant tout être SAGE, prends la porte de droite.",
    "Choisis. Le Gardien t'attend au bout de la Forteresse, et il se souviendra de ton choix."]


# --- VOIE DE LA FORCE (gauche) : 3 salles de monstres. Entrée à l'est (G1) puis par le bas (G2, G3) ; porte du haut qui s'ouvre quand tous les monstres sont battus ;
#     G3 sort par l'EST vers le carrefour. Aucun dégât : un monstre qui te touche te ramène à l'entrée de la salle.
g1 = peinte('force_1', [(x, y) for x in (11, 12, 13) for y in (2, 3)])   # porte du haut (herse), ouverte quand tous les monstres sont battus
g2 = peinte('force_2', [(x, y) for x in (11, 12, 13) for y in (2, 3)])
g3 = peinte('force_3', [(22, 6), (22, 7)])                                 # porte de l'est, vers le carrefour
ENNEMIS_G = [
    ['squelette 6 6', 'squelette 12 5', 'slime_vert 8 8', 'slime_vert 15 8'],
    ['squelette 5 6', 'squelette 19 6', 'gobelin 9 5', 'gobeline 15 5', 'slime_bleu 8 8', 'slime_bleu 16 8'],
    ['chef_gobelin 12 6', 'gobelin 7 5', 'gobeline 17 5', 'squelette 5 8', 'squelette 19 8', 'slime_feu 9 8', 'slime_feu 15 8'],
]


# --- VOIE DE LA SAGESSE (droite) : 3 salles de devinettes. Même mécanique que la dernière plume de l'aile droite :
#     un sage (La Magicienne) pose la devinette ; on frappe, à l'épée, la tablette qui porte la bonne réponse. Une mauvaise réponse : des squelettes surgissent.
# SAGESSE 1 = LES BLOCS : trouver le chemin vers l'arche du fond en poussant les bons blocs (5 poussées, vérifié par un solveur) ;
# le geste évident (pousser le bloc du milieu vers le haut) enferme la sortie. Le couloir de sortie est en `,` : on y marche,
# mais aucun bloc ne peut y entrer (il ne boucherait jamais la sortie). Solution : (13,7) à droite et (11,7) à gauche (depuis (12,7)),
# (11,6) en haut, (13,6) en haut, puis (12,6) à droite (depuis (11,6)) -> (12,5) -> l'arche.
d1 = peinte('sagesse_1')
for y in range(0, 5):
    for x in (11, 12, 13):
        d1[y][x] = ','
BLOCS_S1 = [(9, 5), (10, 5), (14, 5), (15, 5), (10, 6), (11, 6), (12, 6), (13, 6), (14, 6), (11, 7), (13, 7)]
for (x, y) in BLOCS_S1:
    d1[y][x] = 'X'
d1[8][5] = 'j'   # la borne qui remet les blocs à leur place
BORNE_S1 = "5 9 ! Frappe la borne : les blocs reprendront leur place."
# SAGESSE 2 = LES DALLES : retourner toutes les dalles en bleu d'un seul trajet (chaque pas retourne la dalle) ;
# deux braseros au milieu du champ cassent le trajet « ligne par ligne » (244 trajets possibles, vérifiés).
d2 = peinte('sagesse_2', [(x, y) for x in (11, 12, 13) for y in (2, 3)])
for y in range(5, 10):
    for x in range(10, 15):
        d2[y][x] = 'z'
d2[6][11] = 'B'; d2[6][13] = 'B'
d2[8][6] = 'j'   # la borne qui remet les dalles à zéro
BORNE_S2 = "6 9 ! Frappe la borne : le sol redeviendra tel que tu l'as trouvé."

d3 = peinte('sagesse_3', [(1, 6), (1, 7)])                          # porte de l'ouest, vers le carrefour
# Les quatre STÈLES sont peintes au fond de chaque salle : position de chacune (en cases, fractions permises) ; le mot s'écrit au-dessus.
STELES = {
    'sagesse_1': ((7.9, 9.5, 14.35, 15.95), 3.875),
    'sagesse_2': ((7.75, 9.45, 14.4, 16.1), 4.125),
    'sagesse_3': ((9.45, 11.1, 12.75, 14.4), 3.875),
}
SAGE = {'sagesse_1': (12, 6), 'sagesse_2': (12, 7), 'sagesse_3': (12, 7)}   # la Magicienne, au milieu de l'estrade ronde
DEVINETTES = [
    (["L'or", 'Le pain', 'Le savoir', 'Le gâteau'], 2, "Plus je suis partagé, plus je grandis. Qui suis-je ?"),
    (['Le bouclier', 'La promesse', 'Le courage', 'Le silence'], 1, "Je suis plus forte que l'épée, mais je ne pèse rien. On me fait, on me tient ; si je suis brisée, rien ne me répare. Qui suis-je ?"),
    (['Le coq', "L'homme", 'Le chien', 'Le cheval'], 1, "Quel être marche à quatre pattes le matin, sur deux à midi, et sur trois le soir ?"),
]
def tablettes(nom, mots):
    xs, y = STELES[nom]
    return 'PackedStringArray(%s)' % ', '.join('"%s %s %s"' % (x, y, m) for x, m in zip(xs, mots))
def sage(nom, texte, drapeau):
    dit = ' // '.join(t.strip() for t in texte.replace('? ', '?. ').split('. ') if t.strip())
    ligne = "Sage %d %d bas! | La Magicienne | [%s] Bien répondu, jeune garde. La porte t'est ouverte. ## Écoute ma devinette, jeune garde. // %s // Frappe la stèle qui porte la bonne réponse." % (SAGE[nom][0], SAGE[nom][1], drapeau, dit)
    return 'PackedStringArray("%s")' % ligne.replace('"', "'")


def paquet(lignes): return 'PackedStringArray(%s)' % ', '.join('"%s"' % l.replace('"', "'") for l in lignes)

# (nom, grille, plan, teinte, propriétés supplémentaires)
salles = [
    ('Arene', (0, 0), arene, (0.9, 0.95, 1.1), {'ciel_ouvert': 'true', 'ciel_etoile': 'true'}),
    ('Couloir', (0, 1), couloir, (1.0, 1.0, 1.0), proprietes_peintes('carrefour')),
    ('Choix', (0, 3), choix, (1.0, 1.0, 1.0), {**proprietes_peintes('choix'), 'discours': paquet(PAROLES), 'nom_discours': 'La voix de la Forteresse'}),
    ('Vestibule', (0, 4), vestibule, (0.92, 0.95, 1.1), {'ciel_ouvert': 'true', 'fond_image': 'fond_vestibule', 'passages': 'PackedStringArray(%s)' % ', '.join('"%s"' % p for p in passages_vestibule)}),
    # voie de la FORCE (colonne x = -1) : la même arène d'entraînement, de plus en plus menaçante (trophées de crânes dans la 3e)
    ('Force1', (-1, 3), g1, (1.0, 1.0, 1.0), {**proprietes_peintes('force_1'), 'voie_si_entree': 'force', 'ennemis': paquet(ENNEMIS_G[0]), 'drapeau_ennemis': 'force_1', 'monstres_blessent': 'true', 'drapeau_porte': 'force_1', 'retour': pos(-1, 3, 22, 6)}),
    ('Force2', (-1, 2), g2, (1.04, 0.97, 0.95), {**proprietes_peintes('force_2'), 'ennemis': paquet(ENNEMIS_G[1]), 'drapeau_ennemis': 'force_2', 'monstres_blessent': 'true', 'drapeau_porte': 'force_2', 'retour': pos(-1, 2, 12, 11)}),
    ('Force3', (-1, 1), g3, (1.08, 0.94, 0.9), {**proprietes_peintes('force_3'), 'ennemis': paquet(ENNEMIS_G[2]), 'drapeau_ennemis': 'force_3', 'monstres_blessent': 'true', 'drapeau_porte': 'force_3', 'retour': pos(-1, 1, 12, 11)}),
    # voie de la SAGESSE (colonne x = 1) : salles de marbre, la Magicienne sur l'estrade, quatre stèles au fond
    ('Sagesse1', (1, 3), d1, (1.0, 1.0, 1.0), {**proprietes_peintes('sagesse_1'), 'voie_si_entree': 'sagesse', 'retour': pos(1, 3, 2, 6),
        'passages': 'PackedStringArray("%s")' % BORNE_S1}),
    ('Sagesse2', (1, 2), d2, (1.0, 1.0, 1.0), {**proprietes_peintes('sagesse_2'), 'drapeau_fragile': 'sagesse_2', 'drapeau_porte': 'sagesse_2', 'retour': pos(1, 2, 12, 11),
        'passages': 'PackedStringArray("%s")' % BORNE_S2}),
    ('Sagesse3', (1, 1), d3, (1.0, 1.0, 1.0), {**proprietes_peintes('sagesse_3'), 'drapeau_porte': 'sagesse_3', 'reponses': tablettes('sagesse_3', DEVINETTES[1][0]), 'reponses_peintes': 'true', 'bonne_reponse': str(DEVINETTES[1][1]), 'retour': pos(1, 1, 12, 11), 'pnjs': sage('sagesse_3', DEVINETTES[1][2], 'sagesse_3')}),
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
