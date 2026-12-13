extends Ecran
class_name Exterieur
# Un écran EXTÉRIEUR (village, chemins, forêt...). Même principe qu'une salle du donjon
# (plan texte `layout` de 25 x 14 cases, position `grille`, glissement de caméra), mais sans murs :
# ce sont les arbres, maisons, buissons... qui bloquent le joueur.
# Lettres du plan :
#   .  = herbe            :  = chemin de terre (les bords s'arrondissent tout seuls)
#   A  = arbre rond (2x2)  a = autre arbre rond (2x2)   P = sapin (2x2)   r = roche (2x2)
#   b  = buisson (1x1)  B = buisson à baies   u = souche   n = panneau   x = caisse
#   e  = clôture (2 cases)   z = poteau   k = case de l'enclos (marqueur)   s = point de départ d'une poule (marqueur)
#   f  = tournesol   g = fleur rouge   w = marguerite (fleurs : décor, ne bloquent pas)
#   MAISONS du pack Village Top Down (Outils/traiter_village_jadson.py) : M orange 8x3, N bleue 5x3, T verte 5x3, R rouge 5x3, S ardoise 8x3, L grange 8x3, K caserne 8x3, U temple 8x3 (église) ; la porte est sur la dernière rangée (colonne 2, temple colonne 3)
#   E  = étal du marché (3x2)  o = tonneau   j = bannière rouge (1x2)
#   Q  = girouette du coq (3x3)   W = puits (2x2)
#   ~  = eau de la rivière (bloque)   = = pont de bois (on marche dessus, au-dessus de l'eau)
#   #  = clôture de bois RACCORDÉE (planche Gemini des clôtures) : chaque morceau choisit son image selon ses voisins, comme les clôtures posées par le joueur
# ANIMAUX : pas dans le plan, mais dans la liste `animaux` : "lettre x y", par ex. "c 9 9"
#   c  = poule blanche   h = poule rousse   k = chat   d = chien
# PASSAGES (portes de maison) : liste `passages` (voir ecran.gd). La case de la porte est en bas de la maison, 2e colonne.
# HABITANTS : dans la liste `pnjs`, une ligne par habitant : "Perso x y direction | Nom | phrase // phrase // ..."
#   (Perso = dossier du pack Actor/Character, ex. OldMan, Villager2, Woman ; direction = bas, haut, gauche, droite)
# VIE : les plantes, arbres et bannières se balancent au vent (force donnée par Ambiance.force_vent),
# des touffes d'herbe sont semées toutes seules dans l'herbe libre.
# Une lettre d'objet se met sur la cellule du COIN HAUT-GAUCHE de l'objet ; les autres cases de l'objet
# restent en herbe ou en chemin dans le plan (le sol est dessiné dessous).

const PACK := "res://Assets/Ninja_adventure/Backgrounds/Tilesets/"
const SOL := PACK + "TilesetFloor.png"
const NATURE := PACK + "TilesetNature.png"
const MAISONS := PACK + "TilesetHouse.png"

# Herbe et chemin (TilesetFloor, en cases de 16 px)
const HERBE := Vector2i(11, 12)
const HERBE_DETAILS := [Vector2i(12, 12), Vector2i(13, 12), Vector2i(14, 12), Vector2i(15, 12)]
const CHEMIN_COIN := Vector2i(11, 7)   # coin haut-gauche du bloc 3x3 des bords du chemin (le centre est (12, 8))
# Coins intérieurs du chemin (quand seule une cellule en diagonale est de l'herbe)
const CHEMIN_INTERIEUR := {"se": Vector2i(16, 8), "so": Vector2i(17, 8), "ne": Vector2i(16, 9), "no": Vector2i(17, 9)}

# Objets Gemini : lettre -> [image (Assets/Gemini/tuiles), emprise en cases (largeur, hauteur), bloque ?, balancement au vent (0 = immobile)]
# L'image est posée CENTRÉE sur l'emprise et ALIGNÉE EN BAS : un arbre ou une maison peut dépasser vers le haut.
const OBJETS_G := {
	"A": ["v_arbre_a", Vector2i(3, 3), true, 0.03],
	"a": ["v_arbre_b", Vector2i(3, 3), true, 0.03],
	"P": ["v_sapin", Vector2i(3, 3), true, 0.025],
	"b": ["v_buisson", Vector2i(1, 1), true, 0.07],
	"B": ["v_buisson_baies", Vector2i(1, 1), true, 0.07],
	"f": ["v_tournesol", Vector2i(1, 1), false, 0.22],
	"g": ["v_fleur_rouge", Vector2i(1, 1), false, 0.22],
	"w": ["v_marguerite", Vector2i(1, 1), false, 0.22],
	"o": ["v_tonneau", Vector2i(1, 1), true, 0.0],
	"x": ["v_caisse", Vector2i(1, 1), true, 0.0],
	"n": ["v_panneau", Vector2i(1, 1), true, 0.0],
	"u": ["v_souche", Vector2i(1, 1), true, 0.0],
	"r": ["v_roche", Vector2i(1, 1), true, 0.0],
	# NATURE ISOLÉE (planche Gemini, Outils/traiter_nature_isolee.py) : décor des lisières de collines et des sous-bois
	"<": ["v_nat_rochers", Vector2i(1, 1), true, 0.0],
	">": ["v_nat_souche", Vector2i(1, 1), true, 0.0],
	"[": ["v_nat_tronc", Vector2i(2, 1), true, 0.0],
	"^": ["v_nat_fougeres", Vector2i(1, 1), false, 0.06],
	"]": ["v_nat_champignons", Vector2i(1, 1), false, 0.0],
	"j": ["v_banniere", Vector2i(1, 2), true, 0.1],
	"W": ["v_puits", Vector2i(2, 2), true, 0.0],
	"E": ["v_etal", Vector2i(3, 2), true, 0.0],   # étal de marché Gemini (table ronde + auvent rayé)
	"e": ["v_cloture", Vector2i(2, 1), true, 0.0],   # clôture (2 cases de large)
	"!": ["v_cloture_v", Vector2i(1, 2), true, 0.0], # clôture VERTICALE (la même, pivotée : touche R de l'éditeur F2)
	"z": ["v_poteau", Vector2i(1, 1), true, 0.0],    # poteau de clôture
	# DEVANTURE DE LA BOUTIQUE (place du village) : enseigne, tonneau de pommes, caisse de légumes, panier d'oeufs (images : Outils/traiter_hd2.py)
	"1": ["v_enseigne_boutique", Vector2i(2, 1), false, 0.04],
	"2": ["v_etal_fruits", Vector2i(3, 2), true, 0.0],
	"3": ["v_tonneau_pommes", Vector2i(1, 2), true, 0.0],
	"4": ["v_caisse_legumes", Vector2i(2, 1), true, 0.0],
	"5": ["v_panier_oeufs", Vector2i(1, 1), true, 0.0],
	# Décor de façade (planche Gemini, Outils/traiter_decor_facade.py) : toujours posé CONTRE un bâtiment ou autour d'une place
	"6": ["v_buches", Vector2i(2, 1), true, 0.0],
	"7": ["v_bac_fleurs", Vector2i(2, 1), true, 0.0],
	"I": ["v_bac_vide", Vector2i(2, 1), true, 0.0],   # bac à fleurs VIDE : on y plante ses fleurs (export `bacs`, Outils/fabriquer_bac_vide.py)
	"%": ["v_banc_place", Vector2i(2, 1), true, 0.0],
	"8": ["v_jarres", Vector2i(1, 1), true, 0.0],
	"9": ["v_echelle", Vector2i(2, 1), true, 0.0],
	"0": ["v_panier_linge", Vector2i(1, 1), true, 0.0],
	# LA PROPRIÉTÉ : terrain envahi (ronces, mauvaises herbes, vieille brouette, panneau penché) puis remis en état (épouvantail, brouette neuve, boîte aux lettres...). Images : Outils/traiter_hd2.py
	"c": ["v_ronces_m", Vector2i(1, 1), true, 0.04],
	"y": ["v_ronces_g", Vector2i(2, 2), true, 0.03],
	"t": ["v_mauvaises_herbes", Vector2i(2, 1), false, 0.12],
	"v": ["v_vieille_brouette", Vector2i(2, 1), true, 0.0],
	"p": ["v_panneau_penche", Vector2i(1, 2), true, 0.0],
	"s": ["v_epouvantail", Vector2i(1, 2), true, 0.05],
	"h": ["v_brouette_neuve", Vector2i(2, 1), true, 0.0],
	"m": ["v_boite_lettres", Vector2i(1, 2), true, 0.0],
	"l": ["v_banc_jardin", Vector2i(2, 1), true, 0.0],
	"i": ["v_tas_bois", Vector2i(1, 1), true, 0.0],
	"k": ["v_arrosoir", Vector2i(1, 1), true, 0.0],
	"d": ["v_foin_rond", Vector2i(1, 1), true, 0.0],
	# Maisons du pack « Village Top Down » : emprise = les murs (le toit dépasse vers le haut) ; la porte est sur la dernière rangée (colonne dans PORTES_MAISONS)
	"M": ["v_maison_orange", Vector2i(8, 3), true, 0.0],
	"N": ["v_maison_bleue", Vector2i(5, 3), true, 0.0],
	"T": ["v_maison_chaume", Vector2i(5, 3), true, 0.0],
	"R": ["v_maison_rouge", Vector2i(5, 3), true, 0.0],
	"S": ["v_maison_pierre", Vector2i(8, 3), true, 0.0],
	"K": ["v_maison_caserne", Vector2i(8, 3), true, 0.0],   # la caserne
	"L": ["v_maison_bois", Vector2i(6, 3), true, 0.0],      # la grange
	"U": ["v_temple_entree", Vector2i(7, 3), true, 0.0],    # ENTRÉE DE DONJON : façade de pierre à créneaux, pilastres, bannières, torches et grande arche sombre (porte en colonne 3)
	# FAÇADES des trois entrées du donjon du coq (400x96 = 25x6 cases, collées en haut de l'écran : le bâtiment CONTINUE sur l'écran du dessus, sans arbres derrière).
	# Elles sont solides ; les cases de la porte (rangée 5, colonnes 11-13) sont des `passages` (donc libres). Voir Outils/fabriquer_facade.py.
	"F": ["v_facade_aile_g", Vector2i(25, 12), true, 0.0],          # entrée de l'aile GAUCHE : 5 tours de plus en plus hautes vers la droite
	"G": ["v_facade_aile_d_fermee", Vector2i(25, 12), true, 0.0],   # entrée de l'aile DROITE, herse baissée (le garde barre la route)
	"J": ["v_facade_aile_d", Vector2i(25, 12), true, 0.0],          # entrée de l'aile DROITE, herse levée
	"q": ["v_facade_queue_sol", Vector2i(24, 2), false, 0.0],       # bande de sol sous la façade de la queue (même image que la cinématique), colonnes 1-24
	"H": ["v_facade_queue", Vector2i(25, 12), true, 0.0],           # entrée du donjon final : la QUEUE du coq (éventail de tours aux pointes en flammes)
	# LES DEUX STÈLES DU PARVIS : une GRIFFE de pierre (le pied du coq de l'image du coq-forteresse, jambe qui monte et disparaît dans la forêt) + une PIERRE posée DEVANT elle,
	# où l'on dépose le symbole d'une aile (fenêtre ornée d'ailes). Images : Outils/traiter_griffes.py et Outils/traiter_pierres.py ; logique : STELES, world.gd::_ceremonie_stele.
	"C": ["v_griffe_g", Vector2i(6, 2), true, 0.0],                # griffe GAUCHE (décor : le pied de l'aile gauche)
	"D": ["v_griffe_d", Vector2i(6, 2), true, 0.0],                # griffe DROITE
	"V": ["v_pierre_g_vide", Vector2i(3, 1), true, 0.0],           # pierre de l'aile gauche (devant la griffe gauche)
	"X": ["v_pierre_d_vide", Vector2i(3, 1), true, 0.0],           # pierre de l'aile droite
}
# Colonne de la porte de chaque maison (0 à 3, depuis la gauche) : sert à placer les `passages` (voir generer_village.py)
const PORTES_MAISONS := {"M": 2, "N": 2, "T": 2, "R": 2, "S": 3, "K": 3, "L": 2, "U": 3}
# Centre de la fenêtre d'une pierre-stèle, depuis le coin haut-gauche de son emprise 3x1 (en pixels) : là où vole le symbole
const NICHE_STELE := Vector2(24, 0)
# Stèles : lettre -> [côté, image une fois le symbole déposé]
const STELES := {"V": ["gauche", "v_pierre_g_pleine"], "X": ["droite", "v_pierre_d_pleine"]}
# Touffes d'herbe semées automatiquement (images Gemini)
const TOUFFES_G := ["v_herbe_1", "v_herbe_2"]
# Animaux : lettre -> [planche, vitesse (px/s), peureux ?, son quand on le frappe]
const ANIMAUX := {
	"c": ["res://Assets/Ninja_adventure/Actor/Animal/Chicken/SpriteSheetWhite.png", 22.0, true, "poule"],
	"h": ["res://Assets/Ninja_adventure/Actor/Animal/Chicken/SpriteSheetBrown.png", 22.0, true, "poule"],
	"k": ["res://Assets/Ninja_adventure/Actor/Animal/Cat/SpriteSheet.png", 0.0, false, "chat"],
	"d": ["res://Assets/Ninja_adventure/Actor/Animal/Dog/SpriteSheet.png", 14.0, false, "chien"],
}

# Animaux de l'écran : "lettre x y" (voir ANIMAUX)
@export var animaux: PackedStringArray
# CHIEN DE QUÊTE : "x y drapeau_requis drapeau_fini" = un chien qui n'apparaît que pendant la quête et file quand on s'approche (voir animal.gd)
@export var chiens_quete: PackedStringArray
# RELIEF : terrasses (plateaux d'herbe surélevés avec une falaise au sud), "x y largeur hauteur" en cases (largeur >= 3, hauteur >= 4 : rangée du haut, milieu, bord de falaise, falaise).
# On marche sur le dessus ; le bord et la falaise bloquent. Les escaliers ("x y" = case du coin haut-gauche, ils font 2 cases de large et 4 de haut) percent la falaise : c'est le seul accès.
# COFFRES : "x y drapeau | texte" (un coup de lance l'ouvre ; texte avec %d = nombre d'insignes). SECRETS : "sx sy cx cy drapeau | texte" = un rocher fissuré en (sx,sy) ; le briser à la lance fait apparaître un coffre en (cx,cy).
@export var coffres: PackedStringArray
@export var secrets: PackedStringArray
@export var terrasses: PackedStringArray
@export var escaliers: PackedStringArray
# HERBES À COUPER : "x y largeur hauteur" = un champ rectangulaire de touffes (1 case sur 1, sauf obstacles). POTS : "x y" = un pot cassable à rubis.
@export var herbes: PackedStringArray
@export var pots_village: PackedStringArray
@export var ennemis: PackedStringArray    # "type x y" (voir ennemi.gd) : des monstres optionnels dans l'écran
@export var drapeau_ennemis := ""         # drapeau levé quand ils sont TOUS battus (ils ne reviennent plus ensuite)
@export var bacs: PackedStringArray       # "x y" : coin gauche d'un bac à fleurs `I` (2 cases) où l'on plante ses fleurs (comme le jardin)
@export var jardin: PackedStringArray     # "x y largeur hauteur" : zone de parcelles à labourer et cultiver (jardin.gd)
@export var trouvailles: PackedStringArray   # QUÊTES : "x y image drapeau_requis drapeau_pris | message" = un objet perdu à ramasser (trouvaille.gd)

var _solides := {}   # cases bloquées par un objet
var _couvertes := {} # cases recouvertes par un objet (bloquant ou non) : pas de touffe d'herbe dessus
var _objets := {}          # { case du coin haut-gauche : Sprite2D } des grands objets (pour la forêt qui s'écarte)
var _hauts: Array = []     # [sprite, ligne de base (y local)] : arbres, maisons... le héros passe DERRIÈRE quand il est plus haut qu'eux
var _plantes: Array = []   # [sprite, amplitude, phase] : ce qui se balance au vent
var _temps := 0.0
var _eaux: Array = []      # [sprite, nom de l'image, ...] de chaque case d'eau : 2 images alternées = l'eau qui scintille
var _image_eau := -1       # laquelle des 2 images est affichée
var _coq: Sprite2D   # le coq de la girouette
var _cases_portes: Array[Vector2i] = []   # cases des passages (portes de maison), lues dans `passages`


func _ready() -> void:
	_appliquer_revelation()
	position = Vector2(grille * TAILLE_SALLE)
	modulate = teinte
	_creer_decor()
	_creer_collisions()
	_poser_animaux()
	_poser_chiens_quete()
	_poser_pnjs()
	_poser_passages()
	_poser_minijeu()
	_poser_coffres()
	_poser_trouvailles()
	_poser_herbes_et_pots()
	_poser_ennemis_et_jardin()
	_poser_jardin_deco()
	lisser_hd(self)   # images HD (Assets/HD/) : lissées


# Monstres optionnels (la propriété à vendre en est pleine) et jardin cultivable.
var _ennemis_vivants := 0


func _poser_ennemis_et_jardin() -> void:
	if drapeau_ennemis == "" or not Etat.est(drapeau_ennemis):
		for ligne in ennemis:
			var m := ligne.split(" ", false)
			if m.size() >= 3:
				var e := Ennemi.creer(self, m[0], Vector2(int(m[1]), int(m[2])) * TUILE + Vector2(8, 8))
				_ennemis_vivants += 1
				e.vaincu.connect(_ennemi_vaincu)
	for ligne in jardin:
		var m := ligne.split(" ", false)
		if m.size() >= 4:
			_zones_jardin.append(Rect2i(int(m[0]), int(m[1]), int(m[2]), int(m[3])))
			Jardin.creer(self, _zones_jardin[-1])
	for ligne in bacs:
		var m := ligne.split(" ", false)
		if m.size() >= 2:
			_zones_jardin.append(Rect2i(int(m[0]), int(m[1]), 2, 1))
			Jardin.creer(self, _zones_jardin[-1], true)


func _ennemi_vaincu() -> void:
	_ennemis_vivants -= 1
	if _ennemis_vivants <= 0 and drapeau_ennemis != "":
		Etat.poser(drapeau_ennemis)
		Etat.annoncer("Plus un monstre ! Le vendeur va sûrement baisser son prix...")


# Le vent : les petites plantes se décalent d'un pixel selon une vague qui traverse l'écran.
var _vent_actif := true


# TEST du flou (développement seulement) : F3 coupe / remet le balancement des plantes.
func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_vent_actif = not _vent_actif
		for p in _plantes:
			p[0].position.x = p[3]
		if grille == Etat.salle_courante:
			Etat.annoncer("Plantes au vent : " + ("ON" if _vent_actif else "OFF"))


func _process(delta: float) -> void:
	if grille != Etat.salle_courante:
		_vu = false
		return   # inutile d'animer un écran qu'on ne voit pas
	if not _vu:   # on vient d'entrer dans l'écran : l'herbe coupée a repoussé (comme dans Zelda)
		_vu = true
		repousser_herbes()
	# Les grands objets passent DEVANT le héros quand il est derrière eux (plus haut à l'écran), sinon derrière lui
	var acteurs: Array = get_tree().get_nodes_in_group("joueur") + get_tree().get_nodes_in_group("animaux") + get_tree().get_nodes_in_group("pnj")
	for a in acteurs:
		var acteur := a as Node2D
		if acteur == null or (acteur is Animal and acteur.portee):
			continue   # une poule portée reste toujours devant
		if not acteur.is_in_group("joueur") and not is_ancestor_of(acteur):
			continue   # un acteur d'un autre écran
		var local := acteur.global_position - global_position
		var derriere := false
		var pres_porte := false   # devant une porte, le héros reste DEVANT la maison (sinon il paraît passer en dessous quand il entre)
		for c in _cases_portes:
			if absf(local.x - (c.x * TUILE + 8)) < 20.0 and local.y > c.y * TUILE - 12.0 and local.y < c.y * TUILE + 28.0:
				pres_porte = true
		for h in _hauts:
			if pres_porte:
				break
			# derrière = pieds plus hauts que la base de l'objet ET le perso chevauche vraiment l'image (pas un arbre tout en bas de l'écran)
			var image := h[0] as Sprite2D
			var haut_image: float = h[1] - (image.texture.get_height() if image and image.texture else 32.0)
			if local.x > h[2].x and local.x < h[2].y and local.y + 6.0 < h[1] - TUILE and local.y > haut_image:
				derriere = true
				break
		acteur.z_index = 0 if derriere else 2
	_animer_portillons()
	if not _eaux.is_empty():
		var image := int(Time.get_ticks_msec() / 700) % 2
		if image != _image_eau:
			_image_eau = image
			for e in _eaux:
				e[0].texture = _image("%s_%d" % [e[1], image + 1])
	if not _vent_actif:
		return
	_temps += delta
	var force := Ambiance.force_vent
	for p in _plantes:
		# Décalage d'un pixel ENTIER (pas de déformation : le skew faisait un effet de flou). Seules les petites plantes bougent, surtout pendant les rafales.
		var sprite: Sprite2D = p[0]
		sprite.position.x = p[3] + roundf(p[1] * 6.0 * force * sin(_temps * 2.3 - p[2]))
	if _coq:   # le coq se retourne quand le vent change de sens (son pivot : le bas du mât)
		_coq.scale.x = clampf(sin(_temps * 0.45) * 5.0, -1.0, 1.0)
		_coq.rotation = sin(_temps * 3.1) * 0.05 * force


func _creer_decor() -> void:
	_poser_sol()
	_poser_relief()
	for y in layout.size():
		for x in layout[y].length():
			var c := layout[y][x]
			if OBJETS_G.has(c):
				_poser_objet_g(OBJETS_G[c], Vector2i(x, y))
			elif c == "Q":   # girouette : mât + coq qui tourne au vent (3x3)
				_poser_objet(["tuile:girouette_mat", Rect2i(0, 0, 3, 3), true, 0.0], Vector2i(x, y))
				for dx in 3:   # seul le socle (rangée du bas) est solide : on peut passer derrière le mât, sinon il barre tout le chemin venant du nord
					_solides.erase(Vector2i(x + dx, y))
					_solides.erase(Vector2i(x + dx, y + 1))
			elif c == "#":   # clôture raccordée : dessinée par poser_decors (avec les clôtures du joueur, auxquelles elle se raccorde)
				_fixes[Vector2i(x, y)] = "cloture"
				_solides[Vector2i(x, y)] = true
				_couvertes[Vector2i(x, y)] = true
			elif c == "E":   # étal du marché : paniers sur une table
				_poser_region(MAISONS, Rect2i(16, 16, 3, 1), Vector2i(x, y + 1))
				_poser_region(MAISONS, Rect2i(16, 13, 3, 1), Vector2i(x, y))
				for dx in 3:
					for dy in 2:
						_solides[Vector2i(x + dx, y + dy)] = true
						_couvertes[Vector2i(x + dx, y + dy)] = true
	# Les GRIFFES du parvis sont dessinées SOUS les arbres (leur jambe monte et disparaît dans la forêt : les arbres en cachent le haut)
	var premier := get_child_count()
	for c in _objets:
		premier = mini(premier, _objets[c].get_index())
	for c in _objets:
		if layout[c.y][c.x] == "C" or layout[c.y][c.x] == "D":
			move_child(_objets[c], premier)
	# Touffes d'herbe, une fois les objets posés (jamais sous un objet)
	var interdites := _cases_des_champs()
	for y in layout.size():
		for x in layout[y].length():
			if _touffe_ici(x, y):
				_poser_sprite(TOUFFES_G[(x * 7 + y * 3) % TOUFFES_G.size()], Vector2i(x, y), Vector2i.ONE, 0.2)
			else:
				var deco := _deco_ici(x, y, interdites)
				if deco != "":
					_poser_sprite(deco, Vector2i(x, y), Vector2i.ONE)


# Le sol : herbe (couleurs joyeuses, images Gemini/code) avec quelques touffes, et chemin de terre là où il y a « : ».
func _poser_sol() -> void:
	for y in layout.size():
		for x in layout[y].length():
			var pos := Vector2(x * TUILE, y * TUILE)
			if _est_eau(x, y):
				# RIVIÈRE : `~` = eau (bloque), `=` = pont (on marche dessus). L'eau a une rive claire côté herbe.
				var base := _nom_eau(x, y)
				var sprite := _poser(base + "_1", pos)
				_eaux.append([sprite, base])
				if layout[y][x] == "=":
					var cote := "g" if layout[y][maxi(x - 1, 0)] != "=" else ("d" if layout[y][mini(x + 1, layout[y].length() - 1)] != "=" else "m")
					_poser("v_pont_" + cote, pos).z_index = 0
				else:
					_solides[Vector2i(x, y)] = true
					_couvertes[Vector2i(x, y)] = true
			elif _sol(x, y) == ";":
				_poser("v_pave_%d" % (1 + (x * 7 + y * 3) % 3), pos)   # PLACE PAVÉE : dalles de pierre (voir Outils/fabriquer_pave.py)
			elif _est_chemin(x, y):
				var nom_c := _nom_chemin(x, y)
				var hc := (x * 37 + y * 101 + grille.x * 13 + grille.y * 7) % 7   # variantes de terre (mouchetures différentes) : 4 cases sur 7
				if hc < 4 and Ecran.existe(DOSSIER_HD + nom_c + "_v%d.png" % (hc % 2 + 1)):
					nom_c += "_v%d" % (hc % 2 + 1)
				_poser(nom_c, pos)
			else:
				var h := (x * 73 + y * 151 + grille.x * 31 + grille.y * 17) % 24   # « hasard » fixe : environ 1 case sur 2 porte un détail (fleurs, touffe, cailloux du pack)
				_poser("v_herbe_sol_%d" % (h + 1) if h < 12 else "v_herbe_sol", pos)


# Une porte de maison s'OUVRE (rectangle sombre qui s'ouvre sur la porte, puis se referme) : appelée par world.gd quand le héros entre ou sort.
func ouvrir_porte(case: Vector2i, duree := 1.4) -> void:
	var lettre := ""
	for l in PORTES_MAISONS:
		var x: int = case.x - PORTES_MAISONS[l]
		var y := case.y - 2
		if x >= 0 and y >= 0 and y < layout.size() and x < layout[y].length() and layout[y][x] == l:
			lettre = l
	if lettre == "" or lettre == "U":
		return   # (l'entrée de donjon est déjà une arche ouverte et sombre)
	if lettre != "Z":
		return   # maisons : plus de rectangle noir plaqué sur la porte (laid) ; le héros s'efface dans l'encadrement (voir world.gd::_passer_porte)
	var taille := Vector2(24, 24) if lettre == "Z" else Vector2(12, 19)
	var ouverture := ColorRect.new()
	ouverture.color = Color(0.04, 0.025, 0.03)
	ouverture.size = taille
	ouverture.pivot_offset = taille / 2.0
	ouverture.position = Vector2(case.x * TUILE + 8 - taille.x / 2.0, case.y * TUILE + 6 - taille.y)
	ouverture.scale = Vector2(0.1, 1.0)
	ouverture.z_index = 1
	add_child(ouverture)
	var t := create_tween()
	t.tween_property(ouverture, "scale:x", 1.0, 0.22)
	t.tween_interval(duree)
	t.tween_property(ouverture, "modulate:a", 0.0, 0.3)
	t.tween_callback(ouverture.queue_free)


# HERBE QUI REPOUSSE : chaque case d'herbe garde son image ; une touffe coupée repousse quand on revient dans l'écran
# (ou quand un mini-jeu le demande, voir mini_champ.gd), jamais sous les pieds du joueur.
var _places_herbes := {}   # case -> image
var _touffes := {}         # case -> Herbe (ou objet libéré si coupée)
var _vu := false
var _chaumes := {}         # case -> brins qui restent d'une touffe coupée (retirés quand elle repousse)


func ajouter_chaume(c: Vector2i, noeud: Node2D) -> void:
	_chaumes[c] = noeud


func _planter(c: Vector2i) -> Herbe:
	var vieux = _chaumes.get(c)
	if vieux != null and is_instance_valid(vieux):
		vieux.queue_free()
	_chaumes.erase(c)
	var h := Herbe.new()
	h.position = Vector2(c * TUILE)
	add_child(h)
	h.initialiser(_places_herbes[c])
	_touffes[c] = h
	return h


func repousser_herbes() -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	for c in _places_herbes:
		var h = _touffes.get(c)
		if h != null and is_instance_valid(h) and not h.is_queued_for_deletion():
			continue
		if joueur != null and joueur.global_position.distance_to(global_position + Vector2(c * TUILE) + Vector2(8, 8)) < 14.0:
			continue
		if _cases_deco.has(c):
			continue   # une clôture ou une haie du joueur est posée là
		_planter(c)


# --- Édition des herbes (éditeur F2) ---
func _image_herbe(c: Vector2i) -> Texture2D:
	return _image(Herbe.VARIANTES[(c.x * 3 + c.y * 5) % Herbe.VARIANTES.size()])


# Une touffe peut-elle pousser ici ? (herbe nue : ni objet, ni chemin, ni pavé, ni eau, ni porte, ni clôture du joueur)
func peut_herbe(c: Vector2i) -> bool:
	if c.y < 0 or c.y >= layout.size() or c.x < 0 or c.x >= layout[c.y].length():
		return false
	if _solides.has(c) or _couvertes.has(c) or _cases_portes.has(c) or _cases_deco.has(c) or _est_eau(c.x, c.y):
		return false
	return layout[c.y][c.x] == "." and not sol_dessous.has(c)


func a_herbe(c: Vector2i) -> bool:
	var h = _touffes.get(c)
	return _places_herbes.has(c) and h != null and is_instance_valid(h) and not h.is_queued_for_deletion()


func ajouter_herbe(c: Vector2i) -> bool:
	if not peut_herbe(c) or _places_herbes.has(c):
		return false
	herbes_moins.erase(c)
	herbes_plus[c] = true
	_places_herbes[c] = _image_herbe(c)
	_planter(c)
	return true


func retirer_herbe(c: Vector2i) -> bool:
	if not _places_herbes.has(c):
		return false
	var h = _touffes.get(c)
	if h != null and is_instance_valid(h):
		h.queue_free()
	_touffes.erase(c)
	_places_herbes.erase(c)
	herbes_plus.erase(c)
	herbes_moins[c] = true
	return true


# Les touffes debout dont la case est dans `zone` (en cases).
func touffes_dans(zone: Rect2i) -> Array:
	var liste := []
	for c in _touffes:
		var h = _touffes[c]
		if zone.has_point(c) and h != null and is_instance_valid(h) and not h.is_queued_for_deletion():
			liste.append(h)
	return liste


# HERBES et POTS À RUBIS (voir les exports `herbes` et `pots_village`) : on les coupe / casse à la lance, ils laissent parfois un rubis ou un cœur.
func _poser_herbes_et_pots() -> void:
	var images: Array[Texture2D] = []
	for nom in Herbe.VARIANTES:
		images.append(_image(nom))
	for ligne in herbes:
		var t := ligne.strip_edges().split(" ", false)
		if t.size() != 4:
			push_warning("Exterieur : champ d'herbe mal écrit : " + ligne)
			continue
		for y in range(int(t[1]), int(t[1]) + int(t[3])):
			for x in range(int(t[0]), int(t[0]) + int(t[2])):
				var c := Vector2i(x, y)
				if _solides.has(c) or _couvertes.has(c) or _cases_portes.has(c) or _sol(x, y) == ":" or herbes_moins.has(c):   # jamais sur un chemin ni une porte (ni là où on a retiré la touffe)
					continue
				_places_herbes[c] = images[(x * 3 + y * 5) % images.size()]
				_planter(c)
	for c in herbes_plus:   # touffes ajoutées à la main avec l'éditeur (F2)
		if peut_herbe(c) and not _places_herbes.has(c):
			_places_herbes[c] = _image_herbe(c)
			_planter(c)
	for ligne in pots_village:
		var t := ligne.strip_edges().split(" ", false)
		if t.size() != 2:
			continue
		var c := Vector2i(int(t[0]), int(t[1]))
		if _solides.has(c) or _couvertes.has(c) or _sol(c.x, c.y) == ":":
			continue
		var pot := Pot.new()
		pot.position = Vector2(c * TUILE)
		add_child(pot)
		var hd_pot := Ecran.charger_hd("v_pot_bleu" if (c.x + c.y) % 2 == 0 else "v_pot_ocre")   # pots HD du village (sinon ceux du donjon)
		if hd_pot != null:
			pot.initialiser(hd_pot, Pot.COULEURS[1 if (c.x + c.y) % 2 == 0 else 0])
		else:
			pot.initialiser(_image("pot_%d" % (1 + (c.x * 7 + c.y * 3) % 6)), Pot.COULEURS[(c.x + c.y) % 3])
		pot.butin = true


# Objets perdus des quêtes (export `trouvailles`).
func _poser_trouvailles() -> void:
	for ligne in trouvailles:
		var m := ligne.split("|", false, 1)
		var t := m[0].strip_edges().split(" ", false)
		if t.size() != 5:
			push_warning("Exterieur : trouvaille mal écrite : " + ligne)
			continue
		var objet := Trouvaille.new()
		objet.position = Vector2(int(t[0]) * TUILE + 8, int(t[1]) * TUILE + 8)
		add_child(objet)
		objet.initialiser(_image(t[2]), t[3], t[4], m[1].strip_edges() if m.size() > 1 else "")


# COFFRES et SECRETS (voir les exports `coffres` et `secrets`).
# Un secret sans coffre (cx = -1) est un ROCHER QUI BARRE UN PASSAGE : le briser ouvre le chemin vers un écran caché.
func _poser_coffres() -> void:
	var images: Array[Texture2D] = []
	for i in range(1, 6):
		var hd_coffre := Ecran.charger_hd("v_coffre_%d" % i)   # coffre HD du village (le donjon garde le sien)
		images.append(hd_coffre if hd_coffre != null else _image("coffre_%d" % i))
	for ligne in coffres:
		var m := ligne.split("|", false, 1)
		var t := m[0].strip_edges().split(" ", false)
		if t.size() == 3:
			_creer_coffre(Vector2i(int(t[0]), int(t[1])), t[2], m[1].strip_edges() if m.size() > 1 else "", images)
	for ligne in secrets:
		var m := ligne.split("|", false, 1)
		var t := m[0].strip_edges().split(" ", false)
		if t.size() != 5:
			push_warning("Exterieur : secret mal écrit : " + ligne)
			continue
		var case_coffre := Vector2i(int(t[2]), int(t[3]))
		var drapeau := t[4]
		var texte := m[1].strip_edges() if m.size() > 1 else ""
		var sans_coffre := case_coffre.x < 0
		if Etat.est("secret_" + drapeau):
			if not sans_coffre:
				_creer_coffre(case_coffre, drapeau, texte, images)   # déjà découvert : le coffre est là
			continue
		var pierre := SecretPierre.new()
		pierre.position = Vector2(int(t[0]), int(t[1])) * TUILE
		add_child(pierre)
		pierre.initialiser(_image("v_ronces_m"), func():
			Etat.noter("secret_" + drapeau)
			if sans_coffre:
				Etat.annoncer(texte if texte != "" else "Un passage secret s'ouvre !")
			else:
				Etat.annoncer("Un coffre était caché derrière les ronces !")
				_creer_coffre(case_coffre, drapeau, texte, images))


func _creer_coffre(case: Vector2i, drapeau: String, texte: String, images: Array[Texture2D]) -> void:
	var coffre := Coffre.new()
	coffre.position = Vector2(case * TUILE)
	add_child(coffre)
	coffre.initialiser(drapeau, texte, images, _image("insigne"))


# RELIEF : dessine les terrasses (morceaux v_ter_<rangée><colonne>) et les escaliers, et rend le bord et la falaise solides.
func _poser_relief() -> void:
	for ligne in terrasses:
		var m := ligne.split(" ", false)
		if m.size() != 4:
			push_warning("Exterieur : terrasse mal écrite : " + ligne)
			continue
		var x0 := int(m[0])
		var y0 := int(m[1])
		var w := int(m[2])
		var h := int(m[3])
		for j in h:
			for i in w:
				var r := 0 if j == 0 else (2 if j == h - 2 else (3 if j == h - 1 else 1))
				var c := 0 if i == 0 else (2 if i == w - 1 else 1)
				var nom_ter := "v_ter_%d%d" % [r, c]
				if r == 1 and c == 1:   # dessus de la colline : même herbe détaillée (fleurs, touffes, rochers) que le reste du village
					var hh := ((x0 + i) * 73 + (y0 + j) * 151 + grille.x * 31 + grille.y * 17) % 24
					if hh < 12:
						_poser("v_herbe_sol_%d" % (hh + 1), Vector2((x0 + i) * TUILE, (y0 + j) * TUILE))
						_couvertes[Vector2i(x0 + i, y0 + j)] = true
						continue
				var variante := (x0 + i) * 7 % 3 + 1   # le milieu des falaises a des variantes HD (v_ter_<r>1_2 / _3) : le motif ne se répète pas
				if c == 1 and variante > 1 and Ecran.existe(DOSSIER_HD + nom_ter + "_%d.png" % variante):
					nom_ter += "_%d" % variante
				_poser(nom_ter, Vector2((x0 + i) * TUILE, (y0 + j) * TUILE))
				var case := Vector2i(x0 + i, y0 + j)
				_couvertes[case] = true
				if i == 0 or i == w - 1 or j == 0 or j >= h - 2:
					_solides[case] = true
	for ligne in escaliers:
		var m := ligne.split(" ", false)
		if m.size() != 2:
			push_warning("Exterieur : escalier mal écrit : " + ligne)
			continue
		var x0 := int(m[0])
		var y0 := int(m[1])
		_poser("v_escalier", Vector2(x0 * TUILE, y0 * TUILE))
		for j in 4:
			for i in 2:
				_solides.erase(Vector2i(x0 + i, y0 + j))   # on monte l'escalier
				_couvertes[Vector2i(x0 + i, y0 + j)] = true   # (pas d'herbe sur les marches)
		for i in 2:
			_couvertes[Vector2i(x0 + i, y0 + 4)] = true   # ni juste au pied de l'escalier


# De l'eau (ou un pont au-dessus de l'eau) ici ? Hors de l'écran, on prolonge la cellule du bord.
func _est_eau(x: int, y: int) -> bool:
	y = clampi(y, 0, layout.size() - 1)
	x = clampi(x, 0, layout[y].length() - 1)
	return layout[y][x] == "~" or layout[y][x] == "="


# Quelle image d'eau ? Comme le chemin : elle dépend des 4 voisins (bits : 1 nord, 2 sud, 4 ouest, 8 est) ;
# entourée d'eau partout : v_eau_f + 4 bits pour les coins de terre. (Le nom reçoit ensuite _1 ou _2 : les 2 images alternent.)
func _nom_eau(x: int, y: int) -> String:
	var bits := 0
	if _est_eau(x, y - 1): bits |= 1
	if _est_eau(x, y + 1): bits |= 2
	if _est_eau(x - 1, y): bits |= 4
	if _est_eau(x + 1, y): bits |= 8
	if bits != 15:
		return "v_eau_%d" % bits
	var coins := 0
	if not _est_eau(x + 1, y - 1): coins |= 1
	if not _est_eau(x - 1, y - 1): coins |= 2
	if not _est_eau(x + 1, y + 1): coins |= 4
	if not _est_eau(x - 1, y + 1): coins |= 8
	return "v_eau_f%d" % coins


# Le sol d'une case : la lettre du plan, sauf si un objet posé par l'éditeur (F2) cache un chemin / un pavé.
func _sol(x: int, y: int) -> String:
	return sol_dessous.get(Vector2i(x, y), layout[y][x])


# Hors de l'écran, on prolonge la cellule du bord (un chemin qui sort de l'écran n'a pas de bordure).
func _est_chemin(x: int, y: int) -> bool:
	y = clampi(y, 0, layout.size() - 1)
	x = clampi(x, 0, layout[y].length() - 1)
	var s := _sol(x, y)
	return s == ":" or s == ";"   # le pavé compte comme du chemin pour les bords de terre voisins


# Bruit des pas : terre sur le chemin, herbe ailleurs.
func surface_pas(pos: Vector2) -> String:
	var l := to_local(pos)
	var cx := int(l.x / TUILE)
	var cy := int(l.y / TUILE)
	if cy >= 0 and cy < layout.size() and cx >= 0 and cx < layout[cy].length() and _sol(cx, cy) == ";":
		return "dalle"
	return "terre" if _est_chemin(cx, cy) else "herbe"


# Quelle image de chemin ? Elle dépend des 4 voisins (bits : 1 nord, 2 sud, 4 ouest, 8 est) ;
# entouré de chemin partout : v_chemin_f + 4 bits pour les coins en herbe (1 NE, 2 NO, 4 SE, 8 SO).
func _nom_chemin(x: int, y: int) -> String:
	var bits := 0
	if _est_chemin(x, y - 1): bits |= 1
	if _est_chemin(x, y + 1): bits |= 2
	if _est_chemin(x - 1, y): bits |= 4
	if _est_chemin(x + 1, y): bits |= 8
	if bits != 15:
		return "v_chemin_%d" % bits
	var coins := 0
	if not _est_chemin(x + 1, y - 1): coins |= 1
	if not _est_chemin(x - 1, y - 1): coins |= 2
	if not _est_chemin(x + 1, y + 1): coins |= 4
	if not _est_chemin(x - 1, y + 1): coins |= 8
	return "v_chemin_f%d" % coins


func _poser_objet_g(def: Array, cellule: Vector2i) -> void:
	var emprise: Vector2i = def[1]
	var image := _poser_sprite(def[0], cellule, emprise, def[3])
	_objets[cellule] = image
	var lettre_objet := layout[cellule.y][cellule.x]
	if PORTES_MAISONS.has(lettre_objet) and lettre_objet != "U" and _porte_ouverte(cellule + Vector2i(PORTES_MAISONS[lettre_objet], 2)):
		var noire := String(def[0]) + "_noire"
		if Ecran.existe(DOSSIER_HD + noire + ".png"):
			image.texture = _image(noire)   # porte qui s'ouvre vraiment : ouverture sombre (les portes FERMÉES gardent leur porte de bois)
	if STELES.has(lettre_objet) and Etat.est("stele_" + STELES[lettre_objet][0]):
		image.texture = _image(STELES[lettre_objet][1])   # le symbole est déjà déposé
	if lettre_objet == "1":
		image.z_index = 2   # l'enseigne de la boutique est accrochée SUR la façade (devant l'image de la maison)
		image.visible = false   # remplacée par la grande plaque écrite (voir _plaque_boutique)
		_plaque_boutique(cellule)
	if def[2] and image.texture.get_height() >= 24:   # grand objet : le héros doit pouvoir passer derrière
		image.z_index = 1   # arbres/maisons : devant le sol ; chaque acteur choisit de passer devant (2) ou derrière (0)
		_hauts.append([image, (cellule.y + emprise.y) * TUILE, Vector2(cellule.x * TUILE - 8, (cellule.x + emprise.x) * TUILE + 8)])
	for dx in emprise.x:
		for dy in emprise.y:
			_couvertes[cellule + Vector2i(dx, dy)] = true
			if def[2]:
				_solides[cellule + Vector2i(dx, dy)] = true


# Cette case est-elle la porte d'une maison dont la porte est fermée ? (solide : le héros ne monte pas dessus)
func _porte_fermee(case: Vector2i) -> bool:
	for l in PORTES_MAISONS:
		if l == "U":
			continue
		var x: int = case.x - PORTES_MAISONS[l]
		var y := case.y - 2
		if x >= 0 and y >= 0 and y < layout.size() and x < layout[y].length() and layout[y][x] == l:
			return not _porte_ouverte(case)
	return false


# La porte de cette case mène-t-elle vraiment quelque part ? (un passage « x y Ecran ... » ; pas un message « ! » ni un passage `?drapeau` encore fermé)
func _porte_ouverte(case: Vector2i) -> bool:
	for ligne in passages:
		var m := ligne.split(" ", false, 3)
		if m.size() >= 3 and int(m[0]) == case.x and int(m[1]) == case.y:
			if m[2] == "!":
				return false
			if m[2].begins_with("?"):
				return Etat.est(m[2].substr(1))
			return true
	return false


# L'ENSEIGNE de la boutique de décoration : DEUX panneaux de bois accrochés sur la façade (le nom, puis dessous la spécialité).
const TEXTE_BOUTIQUE_1 := "Chez Romane et Valentine."
const TEXTE_BOUTIQUE_2 := "décorations de maison"
# Image de l'enseigne (Outils/traiter_enseigne_deux.py) : x du poteau et zones des 2 panneaux, en px de jeu.
const ENSEIGNE_POTEAU_X := 13.4
const ENSEIGNE_PANNEAU_1 := Rect2(25.4, 17.9, 46.0, 17.1)
const ENSEIGNE_PANNEAU_2 := Rect2(23.6, 39.8, 51.4, 18.9)


func _plaque_boutique(cellule: Vector2i) -> void:
	# ÉTENDARDS de la boutique : deux bannières au coq accrochées au mur, une de chaque côté de la porte (plus de panneau écrit).
	var tex: Texture2D = _image("v_banniere")
	for decalage in [-2, 2]:
		var banniere := Sprite2D.new()
		banniere.texture = tex
		banniere.centered = false
		lisser_hd(banniere)
		var taille := Vector2(tex.get_size())
		banniere.position = Vector2((cellule.x + decalage) * TUILE + 8.0 - taille.x / 2.0, (cellule.y + 2) * TUILE - taille.y).round()
		banniere.z_index = 2   # accrochée SUR la façade
		add_child(banniere)


# Écrit `texte` centré dans un panneau de l'enseigne (`zone` = x, y, largeur, hauteur du panneau en px de jeu, dans l'image).
func _texte_enseigne(parent: Node, texte: String, zone: Rect2) -> void:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_size_override("font_size", 3)
	l.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.07, 0.03))
	l.add_theme_constant_override("outline_size", 1)
	var largeur_texte := l.get_theme_default_font().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 3).x
	l.position = Vector2(zone.position.x + roundf((zone.size.x - largeur_texte) / 2.0), zone.position.y + roundf((zone.size.y - 6.0) / 2.0) - 1.0)
	l.size = Vector2(zone.size.x, 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)


# Une image centrée sur son emprise, alignée en bas. `balance` > 0 : elle se balance au vent (base fixe).
func _poser_sprite(nom: String, cellule: Vector2i, emprise: Vector2i, balance := 0.0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _image(nom)
	sprite.centered = false
	var taille := Vector2(sprite.texture.get_size())
	var bas_milieu := Vector2((cellule.x + emprise.x / 2.0) * TUILE, (cellule.y + emprise.y) * TUILE)
	if balance > 0.0:
		sprite.offset = Vector2(-taille.x / 2.0, -taille.y)
		sprite.position = bas_milieu.round()
		_plantes.append([sprite, balance, sprite.position.x * 0.025, sprite.position.x])
	else:
		sprite.position = (bas_milieu - Vector2(taille.x / 2.0, taille.y)).round()
	add_child(sprite)
	return sprite


func _poser_objet(def: Array, cellule: Vector2i) -> void:
	var region: Rect2i = def[1]
	var image: String = def[0]
	if image.begins_with("tuile:"):
		_poser(image.substr(6), Vector2(cellule * TUILE))
		if image == "tuile:girouette_mat":
			_poser_coq_girouette(cellule)
	else:
		_poser_region(image, region, cellule, def[3])
	for dx in region.size.x:
		for dy in region.size.y:
			_couvertes[cellule + Vector2i(dx, dy)] = true
			if def[2]:
				_solides[cellule + Vector2i(dx, dy)] = true


# Le coq tournant tout en haut du mât.
func _poser_coq_girouette(cellule: Vector2i) -> void:
	_coq = Sprite2D.new()
	_coq.texture = _image("girouette_coq")
	_coq.offset = Vector2(0, -_coq.texture.get_height() / 2.0)   # pivot = pieds du coq
	_coq.position = Vector2(cellule * TUILE) + Vector2(24, 13)
	add_child(_coq)


# Pose un morceau (en cases) d'une planche du pack. Sprite2D + region : marche sur toutes les cartes graphiques.
# `balance` > 0 : l'objet se balance au vent (il penche depuis sa base, qui reste fixe).
func _poser_region(fichier: String, region: Rect2i, cellule: Vector2i, balance := 0.0) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load(fichier)
	sprite.centered = false
	sprite.region_enabled = true
	var taille := Vector2(region.size * TUILE)
	sprite.region_rect = Rect2(Vector2(region.position * TUILE), taille)
	sprite.position = Vector2(cellule * TUILE)
	if balance > 0.0:
		# le point d'accroche passe en bas au milieu : c'est le haut qui bouge
		sprite.offset = Vector2(-taille.x / 2.0, -taille.y)
		sprite.position += Vector2(taille.x / 2.0, taille.y)
		_plantes.append([sprite, balance, sprite.position.x * 0.025, sprite.position.x])
	add_child(sprite)


# Petits décors d'herbe (fleurs, clochettes, brindilles, pierres plates : planche GRASS+, Outils/traiter_decor_grass_plus.py) :
# ~1 case d'herbe libre sur 7, pas sur un chemin, un objet, une touffe ni un champ d'herbe / un jardin. Calcul fixe (pas de hasard).
const DECORS_GP := ["v_gp_fleur_1", "v_gp_fleur_2", "v_gp_fleur_3", "v_gp_fleur_4", "v_gp_cloche_1", "v_gp_cloche_2", "v_gp_cloche_3",
		"v_gp_brindille_1", "v_gp_brindille_2", "v_gp_brindille_3", "v_gp_pierre_1", "v_gp_pierre_2", "v_gp_fleur_1", "v_gp_fleur_3", "v_gp_buisson_fleuri"]


@warning_ignore("integer_division")
func _deco_ici(x: int, y: int, interdites: Dictionary) -> String:
	var h := absi(x * 53 + y * 29 + grille.x * 7 + grille.y * 11)
	if h % 7 != 4 or layout[y][x] != "." or deco_moins.has(Vector2i(x, y)) or _couvertes.has(Vector2i(x, y)) or interdites.has(Vector2i(x, y)):
		return ""
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if _est_chemin(x + d.x, y + d.y):
			return ""
	return DECORS_GP[(h / 7) % DECORS_GP.size()]


# Cases des champs d'herbe (export `herbes`) et des jardins (export `jardin`) : pas de décor dessous.
func _cases_des_champs() -> Dictionary:
	var cases := {}
	for ligne in herbes:
		var t := ligne.strip_edges().split(" ", false)
		if t.size() == 4:
			for yy in range(int(t[1]), int(t[1]) + int(t[3])):
				for xx in range(int(t[0]), int(t[0]) + int(t[2])):
					cases[Vector2i(xx, yy)] = true
	for ligne in jardin:
		var t2 := ligne.strip_edges().split(" ", false)
		if t2.size() == 4:
			for yy in range(int(t2[1]), int(t2[1]) + int(t2[3])):
				for xx in range(int(t2[0]), int(t2[0]) + int(t2[2])):
					cases[Vector2i(xx, yy)] = true
	return cases


# Une touffe d'herbe ici ? Sur ~1 case d'herbe sur 6, pas sous un objet ni au bord d'un chemin (calcul fixe, pas de hasard).
func _touffe_ici(x: int, y: int) -> bool:
	if (x * 37 + y * 91 + grille.x * 13) % 6 != 0 or layout[y][x] != "." or _couvertes.has(Vector2i(x, y)) or deco_moins.has(Vector2i(x, y)):
		return false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if _est_chemin(x + d.x, y + d.y):
			return false
	return true


# Vrai si ce point (coordonnées locales de l'écran) est SOUS le feuillage d'un arbre, le toit d'une maison... (image d'un grand objet) :
# un animal y serait caché derrière l'image, un œuf y serait dessiné par-dessus. `marge` agrandit un peu la zone.
func sous_un_grand_objet(local: Vector2, marge := 0.0) -> bool:
	for h in _hauts:
		var image := h[0] as Sprite2D
		if image == null or not is_instance_valid(image):
			continue
		var rect := image.get_rect()
		rect.position += image.position
		if rect.grow(marge).has_point(local):
			return true
	return false


func _poser_animaux() -> void:
	for ligne in animaux:
		var morceaux := ligne.split(" ")
		if morceaux.size() != 3 or not ANIMAUX.has(morceaux[0]):
			push_warning("Exterieur : animal mal écrit : " + ligne)
			continue
		var def: Array = ANIMAUX[morceaux[0]]
		var animal := Animal.new()
		animal.position = Vector2(int(morceaux[1]) * TUILE + 8, int(morceaux[2]) * TUILE + 10)
		add_child(animal)
		animal.initialiser(def[0], def[1], def[2], def[3], Rect2(Vector2(TUILE, TUILE), Vector2(TAILLE_SALLE) - Vector2(TUILE, TUILE) * 2))
		animal.interdit = func(p: Vector2) -> bool: return sous_un_grand_objet(p, 2.0)   # jamais sous le feuillage d'un arbre


func _poser_chiens_quete() -> void:
	for ligne in chiens_quete:
		var m := ligne.split(" ", false)
		if m.size() != 4:
			push_warning("Exterieur : chien de quête mal écrit : " + ligne)
			continue
		var def: Array = ANIMAUX["d"]
		var chien := Animal.new()
		chien.position = Vector2(int(m[0]) * TUILE + 8, int(m[1]) * TUILE + 10)
		chien.quete_requis = m[2]
		chien.quete_fini = m[3]
		add_child(chien)
		chien.initialiser(def[0], 30.0, false, "chien", Rect2(Vector2(TUILE, TUILE), Vector2(TAILLE_SALLE) - Vector2(TUILE, TUILE) * 2))
		chien.interdit = func(p: Vector2) -> bool: return sous_un_grand_objet(p, 2.0)


func _creer_collisions() -> void:
	for ligne in passages:
		var m0 := ligne.split(" ", false, 2)
		if m0.size() >= 2:
			_cases_portes.append(Vector2i(int(m0[0]), int(m0[1])))
	for ligne in passages:
		var m := ligne.split(" ", false, 2)
		if m.size() >= 2:
			if not _porte_fermee(Vector2i(int(m[0]), int(m[1]))):
				_solides.erase(Vector2i(int(m[0]), int(m[1])))   # on marche dans la porte (sauf si elle est fermée)
	var corps := StaticBody2D.new()
	add_child(corps)
	for cellule in _solides:
		var forme := RectangleShape2D.new()
		forme.size = Vector2(TUILE, TUILE)
		var collision := CollisionShape2D.new()
		collision.shape = forme
		collision.position = Vector2(cellule * TUILE) + Vector2(TUILE, TUILE) / 2.0
		corps.add_child(collision)


# Le point `pos` (en pixels monde) est-il dans un obstacle ? (sert à reprendre une sauvegarde sans coincer le héros)
func position_bloquee(pos: Vector2) -> bool:
	var rel := pos - position
	var c := Vector2i(floori(rel.x / TUILE), floori(rel.y / TUILE))
	return _solides.has(c) or (_cases_deco.has(c) and Decors.CATALOGUE[Etat.decors[_cases_deco[c]]["id"]]["bloque"])


# Une cellule libre pour poser le joueur (mode développeur) : la plus proche du centre de l'écran.
func point_arrivee() -> Vector2:
	var meilleure := Vector2i(12, 11)
	var distance := 1000000
	for y in layout.size():
		for x in layout[y].length():
			var c := Vector2i(x, y)
			if not _solides.has(c) and (layout[y][x] == "." or _sol(x, y) == ":") and not _touffe_ici(x, y):
				var d := (c - Vector2i(12, 10)).length_squared()
				if d < distance:
					meilleure = c
					distance = d
	return position + Vector2(meilleure * TUILE) + Vector2(8, 3)


# --- Les stèles-pattes (parvis) ------------------------------------------------------------------
# Case d'une stèle ("gauche" ou "droite") dans cet écran ; (-1, -1) s'il n'y en a pas.
func case_stele(cote: String) -> Vector2i:
	for lettre in STELES:
		if STELES[lettre][0] == cote:
			for y in layout.size():
				var x := layout[y].find(lettre)
				if x >= 0:
					return Vector2i(x, y)
	return Vector2i(-1, -1)


# Position (monde) de la niche d'une stèle : là où vole le symbole.
func position_niche(cote: String) -> Vector2:
	var c := case_stele(cote)
	return position + Vector2(c * TUILE) + NICHE_STELE


# Le symbole vient d'être déposé : la stèle prend son image « pleine » avec un éclat.
func allumer_stele(cote: String) -> void:
	var c := case_stele(cote)
	if c.x < 0 or not _objets.has(c):
		return
	var image: Sprite2D = _objets[c]
	for lettre in STELES:
		if STELES[lettre][0] == cote:
			image.texture = _image(STELES[lettre][1])
	image.modulate = Color(2.4, 2.1, 1.5)
	create_tween().tween_property(image, "modulate", Color.WHITE, 0.8)
	for cellule in _objets:   # la griffe derrière la pierre s'illumine aussi
		if layout[cellule.y][cellule.x] == ("C" if cote == "gauche" else "D"):
			var griffe: Sprite2D = _objets[cellule]
			griffe.modulate = Color(1.9, 1.6, 1.1)
			create_tween().tween_property(griffe, "modulate", Color.WHITE, 1.2)


# --- La forêt qui s'écarte (parvis, cérémonie de la stèle : world.gd::_ceremonie_stele) -------------------
# Les arbres dont le coin est dans `zone` glissent sur le côté (à gauche s'ils sont à gauche de `axe_x`, sinon à droite)
# en s'effaçant. (Les collisions ne changent pas : la scène est rechargée juste après, avec son plan « révélé ».)
func ecarter_foret(zone: Rect2i, axe_x: float, duree := 2.2) -> void:
	for cellule in _objets:
		if not zone.has_point(cellule):
			continue
		var arbre: Sprite2D = _objets[cellule]
		_plantes = _plantes.filter(func(p): return p[0] != arbre)   # il ne se balance plus au vent
		var sens := -1.0 if arbre.position.x + arbre.texture.get_width() / 2.0 < axe_x else 1.0
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_property(arbre, "position:x", arbre.position.x + sens * 110.0, duree)
		t.tween_property(arbre, "modulate:a", 0.0, duree * 0.6).set_delay(duree * 0.4)


# Fait apparaître doucement un grand objet (ex. le temple du corps du coq), DERRIÈRE les arbres qui s'écartent.
func faire_apparaitre(lettre: String, cellule: Vector2i, duree := 2.0) -> void:
	var def: Array = OBJETS_G[lettre]
	var sprite := _poser_sprite(def[0], cellule, def[1])
	var premier := get_child_count() - 1
	for c in _objets:
		premier = mini(premier, _objets[c].get_index())
	move_child(sprite, premier)
	sprite.modulate.a = 0.0
	create_tween().tween_property(sprite, "modulate:a", 1.0, duree)


# --- DÉCORS DU JARDIN (propriété) ---------------------------------------------------------------------------------
# Clôtures, haies, portillons et massifs achetés chez Rosine (Decors.JARDIN) : rangés dans la BROUETTE (lettre h du plan),
# posés avec le même mode que les meubles de la maison (decoration.gd). Les morceaux de clôture et de haie se RACCORDENT
# à leurs voisins de la même famille (Decors.RACCORDS), clôtures du plan (#) comprises. Images : Outils/traiter_clotures.py.

@export var decors_jardin := false   # vrai : on peut décorer cet écran (seulement une fois la maison achetée)

const SON_PORTILLON := "res://Assets/Sons/porte.wav"

var _fixes := {}                      # case -> famille : clôtures du plan (lettre #)
var _zones_jardin: Array[Rect2i] = [] # parcelles cultivables : on n'y pose rien
var _calque_jardin: Node2D
var _cases_deco := {}                 # case -> index (Etat.decors) du décor de jardin qui l'occupe
var _portillons: Array = []           # [sprite, centre (local), ouvert ?]
var _brouette: MalleDeco


func decor_ici(i: int) -> bool:
	return decors_jardin and Decors.est_jardin(Etat.decors[i]["id"])


func rangement() -> String:
	return "la brouette"


func _poser_jardin_deco() -> void:
	_calque_jardin = Node2D.new()
	add_child(_calque_jardin)
	if decors_jardin:
		for y in layout.size():
			for x in layout[y].length():
				if layout[y][x] == "h" and _brouette == null:   # la brouette neuve (terrain remis en état) : un coup de lance = poser ses décors
					_brouette = MalleDeco.new()
					_brouette.hote = self
					_brouette.taille = Vector2(30, 14)
					_brouette.position = Vector2(x * TUILE + 16, y * TUILE + 8)
					add_child(_brouette)
	poser_decors()


# Coup de lance sur la brouette.
func ouvrir_menu_deco() -> void:
	if not decors_jardin or Etat.en_dialogue:
		return
	if not Etat.est(Decors.DRAPEAU_MAISON):
		Etat.annoncer("Ce terrain n'est pas encore à toi... Le vendeur t'attend sur la place.")
		return
	add_child(Decoration.creer(self))


func cases_de(id: String, case: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	var emprise: Vector2i = Decors.CATALOGUE[id]["emprise"]
	for dx in emprise.x:
		for dy in emprise.y:
			liste.append(case + Vector2i(dx, dy))
	return liste


func decor_en(case: Vector2i) -> int:
	return _cases_deco.get(case, -1)


# L'image d'un morceau qui se raccorde, selon ses voisins de gauche / droite (et haut / bas pour une haie).
func _image_raccord(id: String, c: Vector2i, familles: Dictionary) -> String:
	if id == "portillon":
		return "v_portillon"
	var f: String = familles.get(c, Decors.RACCORDS.get(id, "cloture"))
	var o: bool = familles.get(c + Vector2i.LEFT, "") == f
	var e: bool = familles.get(c + Vector2i.RIGHT, "") == f
	if f == "haie":
		if o and e:
			return "v_haie_m"
		if e:
			return "v_haie_g"
		if o:
			return "v_haie_d"
		var vertical: bool = familles.get(c + Vector2i.UP, "") == f or familles.get(c + Vector2i.DOWN, "") == f
		return "v_haie_m" if vertical else "v_haie_seule"
	if o and e:
		return "v_cloture_h"
	if e:
		return "v_cloture_fin_g"
	if o:
		return "v_cloture_fin_d"
	return "v_cloture_poteau"


# (Re)pose les clôtures du plan et tous les décors de jardin placés : images (de haut en bas : celles du bas recouvrent celles du haut), collisions.
func poser_decors() -> void:
	if _calque_jardin == null:
		return
	for enfant in _calque_jardin.get_children():
		enfant.queue_free()
	_cases_deco.clear()
	_portillons.clear()
	var familles := _fixes.duplicate()
	var a_poser := []   # [case, id ("" = clôture du plan), index]
	for c in _fixes:
		a_poser.append([c, "", -1])
	if decors_jardin:
		for i in Etat.decors.size():
			var d: Dictionary = Etat.decors[i]
			if d["x"] < 0 or not decor_ici(i):
				continue
			var case := Vector2i(d["x"], d["y"])
			for c in cases_de(d["id"], case):
				_cases_deco[c] = i
			if Decors.RACCORDS.has(d["id"]):
				familles[case] = Decors.RACCORDS[d["id"]]
			a_poser.append([case, d["id"], i])
	a_poser.sort_custom(func(a, b): return a[0].y + _emprise(a[1]).y < b[0].y + _emprise(b[1]).y)
	var corps := StaticBody2D.new()
	_calque_jardin.add_child(corps)
	for p in a_poser:
		var case: Vector2i = p[0]
		var id: String = p[1]
		var emprise := _emprise(id)
		var nom: String = Decors.CATALOGUE[id]["image"] if id != "" and not Decors.RACCORDS.has(id) else _image_raccord(id, case, familles)
		var sprite := Sprite2D.new()
		sprite.texture = _image(nom)
		sprite.centered = false
		var taille := Vector2(sprite.texture.get_size())
		var bas_milieu := Vector2((case.x + emprise.x / 2.0) * TUILE, (case.y + emprise.y) * TUILE)
		if id == "portillon":   # charnière à gauche : il s'ouvre en se repliant
			sprite.offset = Vector2(0, -taille.y)
			sprite.position = (bas_milieu - Vector2(taille.x / 2.0, 0)).round()
			_portillons.append([sprite, bas_milieu - Vector2(0, 8), false])
		else:
			sprite.position = (bas_milieu - Vector2(taille.x / 2.0, taille.y)).round()
		_calque_jardin.add_child(sprite)
		if id != "" and Decors.CATALOGUE[id]["bloque"]:
			for c in cases_de(id, case):
				var forme := RectangleShape2D.new()
				forme.size = Vector2(TUILE, TUILE)
				var collision := CollisionShape2D.new()
				collision.shape = forme
				collision.position = Vector2(c * TUILE) + Vector2(TUILE, TUILE) / 2.0
				corps.add_child(collision)
	# l'herbe haute qui se trouve sous un décor disparaît (elle repousse si on le retire)
	for c in _cases_deco:
		var h = _touffes.get(c)
		if h != null and is_instance_valid(h):
			h.queue_free()
		_touffes.erase(c)
		var chaume = _chaumes.get(c)
		if chaume != null and is_instance_valid(chaume):
			chaume.queue_free()
		_chaumes.erase(c)
	lisser_hd(_calque_jardin)


func _emprise(id: String) -> Vector2i:
	return Vector2i.ONE if id == "" else Decors.CATALOGUE[id]["emprise"]


# Le portillon s'ouvre (se replie sur sa charnière) quand le héros arrive tout près, et se referme derrière lui.
func _animer_portillons() -> void:
	if _portillons.is_empty():
		return
	var joueur: Node2D = null
	for j in get_tree().get_nodes_in_group("joueur"):
		if j.get_parent() == get_parent():   # le héros de CE monde
			joueur = j
	if joueur == null:
		return
	var local := joueur.global_position - global_position
	for p in _portillons:
		var sprite := p[0] as Sprite2D
		if not is_instance_valid(sprite):
			continue
		var ouvert: bool = local.distance_to(p[1]) < 20.0
		if ouvert == p[2]:
			continue
		p[2] = ouvert
		sprite.create_tween().tween_property(sprite, "scale:x", 0.18 if ouvert else 1.0, 0.18).set_trans(Tween.TRANS_SINE)
		if ouvert:
			var flux = load(SON_PORTILLON)
			if flux:
				var lecteur := AudioStreamPlayer.new()
				lecteur.stream = flux
				lecteur.volume_db = -16.0
				lecteur.pitch_scale = 1.35
				add_child(lecteur)
				lecteur.play()
				lecteur.finished.connect(lecteur.queue_free)


# Une case où l'on marche (sans compter les décors de jardin) ?
func _marchable(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.y < layout.size() and c.x < layout[c.y].length() and not _solides.has(c)


# Peut-on poser le décor n° `index` en `case` ? Herbe libre seulement (pas le chemin, sauf un portillon ; pas les parcelles, pas le bord de l'écran),
# rien dessous, personne dessus, et on doit toujours pouvoir aller partout : sorties, porte de la maison, parcelles, brouette.
func peut_poser(index: int, case: Vector2i) -> bool:
	var id: String = Etat.decors[index]["id"]
	var cases := cases_de(id, case)
	for c in cases:
		if c.x < 1 or c.y < 1 or c.x > 23 or c.y > 12 or c.y >= layout.size() or c.x >= layout[c.y].length():
			return false
		var sol := layout[c.y][c.x]
		if not (sol == "." or (sol == ":" and id == "portillon")) or _solides.has(c) or _couvertes.has(c) or _cases_portes.has(c):
			return false
		if _cases_deco.has(c) and _cases_deco[c] != index:
			return false
		for z in _zones_jardin:
			if z.has_point(c):
				return false
	var corps: Array = get_tree().get_nodes_in_group("pnj") + get_tree().get_nodes_in_group("animaux")
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur:
		corps.append(joueur)
	for n in corps:
		if n != joueur and not is_ancestor_of(n):
			continue
		var pied := Vector2i(((n.global_position - global_position) / TUILE).floor())
		if pied in cases:
			return false
	if not Decors.CATALOGUE[id]["bloque"]:
		return true   # un portillon ne ferme jamais rien
	var bloque := {}
	for c in _cases_deco:
		var j: int = _cases_deco[c]
		if j != index and Decors.CATALOGUE[Etat.decors[j]["id"]]["bloque"]:
			bloque[c] = true
	for c in cases:
		bloque[c] = true
	return _tout_atteignable(bloque)


# Depuis une sortie de l'écran, peut-on encore atteindre les autres sorties, les portes, chaque parcelle et la brouette ?
func _tout_atteignable(bloque: Dictionary) -> bool:
	var vitales := _vitales_jardin()
	if vitales.is_empty():
		return true
	for c in vitales:
		if bloque.has(c):
			return false
	var vus := _atteintes(vitales[0], bloque)
	for c in vitales:
		if not vus.has(c):
			return false
	if _brouette:   # la brouette : au moins une case voisine accessible (sinon plus moyen de reprendre ses clôtures)
		var b := Vector2i(((_brouette.position - Vector2(16, 8)) / TUILE).round())
		var ok := false
		for v in [Vector2i(-1, 0), Vector2i(2, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 1), Vector2i(1, 1)]:
			if vus.has(b + v):
				ok = true
		if not ok:
			return false
	return true


var _vitales_cache: Array[Vector2i] = []


# Les cases à toujours pouvoir atteindre : sorties de l'écran, portes, parcelles. On ne garde que celles qui sont reliées
# entre elles AVANT toute décoration (un recoin du bord déjà fermé par les arbres ne compte pas).
func _vitales_jardin() -> Array[Vector2i]:
	if not _vitales_cache.is_empty():
		return _vitales_cache
	var vitales: Array[Vector2i] = []
	for y in layout.size():
		for x in layout[y].length():
			var c := Vector2i(x, y)
			if (x == 0 or y == 0 or x == layout[y].length() - 1 or y == layout.size() - 1) and _marchable(c):
				vitales.append(c)   # une sortie
	vitales.append_array(_cases_portes)
	for z in _zones_jardin:
		for y in range(z.position.y, z.end.y):
			for x in range(z.position.x, z.end.x):
				vitales.append(Vector2i(x, y))
	vitales = vitales.filter(func(c): return _marchable(c))   # (un panneau planté dans une parcelle n'est pas une case à atteindre)
	var meilleur := {}
	var reste := vitales.duplicate()
	while not reste.is_empty():   # le plus grand groupe de cases vitales reliées entre elles
		var vus := _atteintes(reste[0], {})
		var groupe := {}
		for c in vitales:
			if vus.has(c):
				groupe[c] = true
		reste = reste.filter(func(c): return not vus.has(c))
		if groupe.size() > meilleur.size():
			meilleur = groupe
	for c in vitales:
		if meilleur.has(c) and not c in _vitales_cache:
			_vitales_cache.append(c)
	return _vitales_cache


# Toutes les cases où l'on peut marcher depuis `depart` (sans traverser les cases `bloque`).
func _atteintes(depart: Vector2i, bloque: Dictionary) -> Dictionary:
	var vus := {depart: true}
	var file: Array[Vector2i] = [depart]
	while not file.is_empty():
		var c: Vector2i = file.pop_back()
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + v
			if not vus.has(n) and _marchable(n) and not bloque.has(n):
				vus[n] = true
				file.append(n)
	return vus
