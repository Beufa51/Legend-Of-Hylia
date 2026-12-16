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
vestibule = peinte('vestibule')   # image Gemini (Outils/traiter_forteresse.py) : 5 allées, 6 tours à flamme (feux peints), seule l'allée du milieu se marche
passages_vestibule = ['%d 13 @village:Queue 12 12' % x for x in (11, 12, 13)]

GARDIEN = (12 * 16 + 8, 5 * 16 + 11)     # devant la herse de la tour du fond, pieds sur la case (12,5)
JOUEUR = (12 * 16 + 8, 4 * 224 + 11 * 16 + 3)   # case (12,11) du vestibule (seulement si on lance la scène directement)


def pos(gx, gy, cx, cy):   # position dans le monde (point d'entrée d'une salle, quand on est pris par un monstre)
    return 'Vector2(%d, %d)' % (gx * 400 + cx * 16 + 8, gy * 224 + cy * 16 + 3)


# --- CHOIX (0,3) : la salle où une voix demande « fort ou sage ? ». Entrée par le bas (la queue), porte de GAUCHE = la force, porte de DROITE = la sagesse.
choix = peinte('choix')
PAROLES = [
    "Bienvenue, recrue. Tu as déjoué les épreuves de l'aile gauche et de l'aile droite.",
    "Mais être un garde, ce n'est pas seulement battre des ailes.",
    "Si tu penses qu'un garde doit avant tout être FORT, prends la porte de gauche.",
    "Si tu penses qu'un garde doit avant tout être SAGE, prends la porte de droite.",
    "Choisis. Le Gardien t'attend. Un garde est jugé sur ce qu'il protège, pas sur ce qu'il abat."]


# --- VOIE DE LA FORCE (gauche) : 3 salles de monstres. Entrée à l'est (G1) puis par le bas (G2, G3) ; porte du haut qui s'ouvre quand tous les monstres sont battus ;
#     G3 sort par l'EST vers le carrefour. Aucun dégât : un monstre qui te touche te ramène à l'entrée de la salle.
g1 = peinte('force_1', [(x, y) for x in (11, 12, 13) for y in (2, 3)])   # porte du haut (herse), ouverte quand tous les monstres sont battus
g2 = peinte('force_2', [(x, y) for x in (11, 12, 13) for y in (2, 3)])
g3 = peinte('force_3', [(22, 6), (22, 7)])                                 # porte de l'est, vers le carrefour
# Chaque ligne : "type x y vague". Les monstres d'une vague apparaissent quand la précédente est battue (cri + secousse).
#  Force 1 : 2 vagues (les slimes d'abord, puis les squelettes sortent de l'ombre)
#  Force 2 : 3 vagues (les créatures, puis l'EMBUSCADE par les bords, puis les gobelins)
#  Force 3 : 3 vagues (la garde du chef, ses lieutenants, puis le CHEF seul, plus coriace)
ENNEMIS_G = [
    ['slime_vert 8 8 0', 'slime_vert 15 8 0', 'slime_vert 12 5 0',
     'squelette 5 6 1', 'squelette 19 6 1', 'squelette 12 9 1'],
    ['slime_bleu 8 8 0', 'slime_bleu 16 8 0', 'squelette 12 5 0',
     'squelette 4 6 1', 'squelette 20 6 1', 'squelette 12 10 1', 'slime_bleu 12 7 1',
     'gobelin 9 5 2', 'gobeline 15 5 2', 'squelette 5 9 2', 'squelette 19 9 2'],
    ['slime_feu 9 8 0', 'slime_feu 15 8 0', 'squelette 12 5 0',
     'gobelin 7 5 1', 'gobeline 17 5 1', 'squelette 5 8 1', 'squelette 19 8 1',
     'chef_gobelin 12 6 2'],
]


# --- VOIE DE LA SAGESSE (droite) : 3 salles de devinettes. Même mécanique que la dernière plume de l'aile droite :
#     un sage (La Magicienne) pose la devinette ; on frappe, à l'épée, la tablette qui porte la bonne réponse. Une mauvaise réponse : des squelettes surgissent.
d1 = peinte('sagesse_1', [(x, y) for x in (11, 12, 13) for y in (1, 2, 3)])   # l'arche peinte descend jusqu'au sol : herse de 3 rangées (48x48)
d2 = peinte('sagesse_2', [(x, y) for x in (11, 12, 13) for y in (2, 3)])
d3 = peinte('sagesse_3', [(x, y) for x in (1, 2) for y in (6, 7, 8)])   # tunnel de l'ouest, vers le carrefour : herse peinte par Gemini dans l'arche (herse_peinte_32x48)
# Les quatre STÈLES sont peintes au fond de chaque salle : position de chacune (en cases, fractions permises) ; le mot s'écrit au-dessus.
STELES = {
    'sagesse_1': ((7.9, 9.5, 14.35, 15.95), 3.875),
    'sagesse_2': ((7.75, 9.45, 14.4, 16.1), 4.125),
    'sagesse_3': ((9.45, 11.1, 12.75, 14.4), 3.875),
}
SAGE = {'sagesse_1': (12, 6), 'sagesse_2': (12, 7), 'sagesse_3': (12, 7)}   # la Magicienne, au milieu de l'estrade ronde
# TROIS FORMATS : 1 = devinette poétique (savoir), 2 = suite logique (nombres), 3 = devinette de la confiance.
# Chaque entrée : (réponses, index de la bonne, énoncé, phrase d'introduction de la Magicienne).
DEVINETTES = [
    (["L'or", 'Le pain', 'Le savoir', 'Le gâteau'], 2, "Plus je suis partagé, plus je grandis. Qui suis-je ?", "Écoute ma devinette, jeune garde."),
    (['24', '30', '32', '20'], 2, "Regarde cette suite : 2, 4, 8, 16. Quel nombre vient ensuite ?", "Un garde sait compter : lis la suite que je te donne."),
    (['La force', 'La confiance', 'La richesse', 'La peur'], 1, "Je mets des années à naître et une seconde à mourir. Un garde me donne et me reçoit : sans moi, aucun serment ne tient. Qui suis-je ?", "Écoute ma devinette, jeune garde."),
]
def tablettes(nom, mots):
    xs, y = STELES[nom]
    return 'PackedStringArray(%s)' % ', '.join('"%s %s %s"' % (x, y, m) for x, m in zip(xs, mots))
def sage(nom, texte, drapeau, intro):
    dit = ' // '.join(t.strip() for t in texte.replace('? ', '?. ').split('. ') if t.strip())
    ligne = "Sage %d %d bas! | La Magicienne | [%s] Bien répondu, jeune garde. La porte t'est ouverte. ## %s // %s // Frappe la stèle qui porte la bonne réponse." % (SAGE[nom][0], SAGE[nom][1], drapeau, intro, dit)
    return 'PackedStringArray("%s")' % ligne.replace('"', "'")


def paquet(lignes): return 'PackedStringArray(%s)' % ', '.join('"%s"' % l.replace('"', "'") for l in lignes)

# (nom, grille, plan, teinte, propriétés supplémentaires)
salles = [
    ('Arene', (0, 0), peinte('arene'), (1.0, 1.0, 1.0), {**proprietes_peintes('arene'), 'ciel_ouvert': 'true'}),   # cour peinte (image Gemini) ; nuages / oiseau / feuilles par-dessus
    ('Couloir', (0, 1), couloir, (1.0, 1.0, 1.0), proprietes_peintes('carrefour')),
    ('Choix', (0, 3), choix, (1.0, 1.0, 1.0), {**proprietes_peintes('choix'), 'discours': paquet(PAROLES), 'nom_discours': 'La voix de la Forteresse'}),
    ('Vestibule', (0, 4), vestibule, (1.0, 1.0, 1.0), {**proprietes_peintes('vestibule'), 'passages': 'PackedStringArray(%s)' % ', '.join('"%s"' % p for p in passages_vestibule)}),
    # voie de la FORCE (colonne x = -1) : la même arène d'entraînement, de plus en plus menaçante (trophées de crânes dans la 3e)
    ('Force1', (-1, 3), g1, (1.0, 1.0, 1.0), {**proprietes_peintes('force_1'), 'voie_si_entree': 'force', 'ennemis': paquet(ENNEMIS_G[0]), 'drapeau_ennemis': 'force_1', 'monstres_blessent': 'true', 'drapeau_porte': 'force_1', 'retour': pos(-1, 3, 22, 6)}),
    ('Force2', (-1, 2), g2, (1.04, 0.97, 0.95), {**proprietes_peintes('force_2'), 'ennemis': paquet(ENNEMIS_G[1]), 'drapeau_ennemis': 'force_2', 'monstres_blessent': 'true', 'drapeau_porte': 'force_2', 'retour': pos(-1, 2, 12, 11)}),
    ('Force3', (-1, 1), g3, (1.08, 0.94, 0.9), {**proprietes_peintes('force_3'), 'ennemis': paquet(ENNEMIS_G[2]), 'drapeau_ennemis': 'force_3', 'monstres_blessent': 'true', 'drapeau_porte': 'force_3', 'retour': pos(-1, 1, 12, 11)}),
    # voie de la SAGESSE (colonne x = 1) : salles de marbre, la Magicienne sur l'estrade, quatre stèles au fond
    ('Sagesse1', (1, 3), d1, (1.0, 1.0, 1.0), {**proprietes_peintes('sagesse_1'), 'voie_si_entree': 'sagesse', 'drapeau_porte': 'sagesse_1', 'reponses': tablettes('sagesse_1', DEVINETTES[0][0]), 'reponses_peintes': 'true', 'bonne_reponse': str(DEVINETTES[0][1]), 'retour': pos(1, 3, 2, 6), 'pnjs': sage('sagesse_1', DEVINETTES[0][2], 'sagesse_1', DEVINETTES[0][3])}),
    ('Sagesse2', (1, 2), d2, (1.0, 1.0, 1.0), {**proprietes_peintes('sagesse_2'), 'drapeau_porte': 'sagesse_2', 'reponses': tablettes('sagesse_2', DEVINETTES[1][0]), 'reponses_peintes': 'true', 'bonne_reponse': str(DEVINETTES[1][1]), 'retour': pos(1, 2, 12, 11), 'pnjs': sage('sagesse_2', DEVINETTES[1][2], 'sagesse_2', DEVINETTES[1][3])}),
    ('Sagesse3', (1, 1), d3, (1.0, 1.0, 1.0), {**proprietes_peintes('sagesse_3'), 'drapeau_porte': 'sagesse_3', 'reponses': tablettes('sagesse_3', DEVINETTES[2][0]), 'reponses_peintes': 'true', 'bonne_reponse': str(DEVINETTES[2][1]), 'retour': pos(1, 1, 12, 11), 'pnjs': sage('sagesse_3', DEVINETTES[2][2], 'sagesse_3', DEVINETTES[2][3])}),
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
