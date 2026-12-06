extends Ecran
class_name Interieur
# L'INTÉRIEUR d'une maison (un seul écran, 25 x 14 cases, même taille que les autres).
# On y entre par une porte de l'extérieur (voir `passages` dans ecran.gd) et on en sort de même.
# `style` : "maison" (bois, murs crème), "caserne" (pierre) ou "cosy" (la MAISON ACHETÉE : papier peint + lambris, murs de côté en perspective,
#   lumière chaude : voir `_poser_murs_cosy` et `_poser_ambiance`).
# Lettres du plan :
#   ' ' = vide (noir)   # = mur plein (côtés et bas)   . = sol   m = porte (paillasson)
#   MUR DU HAUT (2x2, lettre sur la case haut-gauche) : w x = pans de mur, y = fenêtre, v = tableau, z = cheminée
#   MEUBLES (lettre sur la case haut-gauche de l'emprise) :
#     maison  : L lit rouge  l lit bleu  S étagère  A armoire  T table ronde  U table  C chaise  k coffre
#               o tonneau  p pot  q marmite  B banc  t tapis rouge  Y tapis rond
#     caserne : G lit  H râtelier lances  I râtelier armes  J boucliers  K mannequin  F brasero  M table de carte
#               D coffre d'armes  N bannière  B banc long  o tonneau
#   Z = MALLE À DÉCORS (maison du héros) : un coup de lance ouvre le mode décoration (decoration.gd)
# Les habitants (`pnjs`) fonctionnent comme dehors.
# MAISON À DÉCORER (`decorable`) : les meubles achetés chez Romane et Valentine (Etat.decors, catalogue decors.gd) sont posés par-dessus le plan.
# `cases_vitales` ("x y") : des cases qui doivent toujours rester libres et atteignables depuis la porte (réveil au lit, tableau d'honneur...).
# AGRANDIR : la maison utilise `layout_revele` quand `drapeau_revele` est levé (voir ecran.gd), même en direct (on reconstruit l'écran).

@export var style := "maison"
@export var decorable := false
@export var papier_fixe := -1          # (style cosy, pièce non décorable) papier peint imposé : 0-7 = ceux de la boutique, 8 = pierre, 9 = planches
@export var sol_fixe := ""             # (style cosy) "planches" = sol de planches brunes (comme les maisons de Zelda 3)
@export var sol_pierre := false        # (style cosy) sol de dalles de pierre au lieu du parquet (caserne)
@export var meubles_miroir: PackedStringArray   # meubles du plan (lettres) retournés en miroir par l'éditeur de pièces : "x y" (case haut-gauche)
@export var decors_fixes: PackedStringArray  # (style cosy) décors du catalogue posés d'office : "id x y" (fenêtres, tableaux, meubles, plantes...)
@export var cases_vitales: PackedStringArray

# Par style : sol, murs. Meubles : lettre -> [image, emprise (largeur, hauteur) en cases, bloque ?]
const STYLES := {
	"maison": {
		"sol": ["v_sol_bois", "v_sol_bois", "v_sol_bois", "v_sol_bois_b", "v_sol_bois_c"],
		"mur": "v_mur_bois",
		"haut": {"w": "v_mur_a", "x": "v_mur_b", "y": "v_mur_fenetre", "v": "v_mur_tableau", "z": "v_cheminee"},
	},
	"cosy": {
		"sol": ["v_sol_bois", "v_sol_bois", "v_sol_bois", "v_sol_bois_b", "v_sol_bois_c"],
		"mur": "v_mur_bois",
		"haut": {},
	},
	"caserne": {
		"sol": ["v_sol_pierre"],
		"mur": "v_mur_pierre_16",
		"haut": {"w": "v_mur_pierre", "x": "v_mur_pierre", "y": "v_mur_pierre", "v": "v_mur_pierre", "z": "v_mur_pierre_cheminee"},
	},
}
const MEUBLES := {
	"L": ["v_lit_rouge", Vector2i(2, 3), true],
	"l": ["v_lit_bleu", Vector2i(2, 3), true],
	"S": ["v_etagere", Vector2i(3, 2), true],
	"A": ["v_armoire", Vector2i(2, 3), true],
	"T": ["v_table_ronde", Vector2i(2, 2), true],
	"U": ["v_table", Vector2i(4, 2), true],
	"C": ["v_chaise", Vector2i(1, 1), true],
	"k": ["v_coffre", Vector2i(2, 2), true],
	"o": ["v_tonneau", Vector2i(1, 1), true],
	"p": ["v_pot", Vector2i(1, 1), true],
	"q": ["v_marmite", Vector2i(1, 1), true],
	"B": ["v_banc", Vector2i(3, 1), true],
	"t": ["v_tapis_rouge", Vector2i(3, 2), false],
	"Y": ["v_tapis_rond", Vector2i(3, 3), false],
	"G": ["v_lit_caserne", Vector2i(2, 3), true],
	"H": ["v_ratelier_lances", Vector2i(4, 2), true],
	"I": ["v_ratelier_armes", Vector2i(4, 2), true],
	"J": ["v_boucliers", Vector2i(2, 1), true],
	"K": ["v_mannequin", Vector2i(1, 2), true],
	"F": ["v_brasero", Vector2i(1, 2), true],
	"M": ["v_table_carte", Vector2i(4, 2), true],
	"D": ["v_coffre_armes", Vector2i(2, 2), true],
	"N": ["v_banniere", Vector2i(1, 2), false],
	"m": ["v_paillasson", Vector2i(1, 1), false],
	"Z": ["v_coffre", Vector2i(2, 2), true],
	# La BOUTIQUE de Romane et Valentine (images HD : Outils/traiter_hd2.py)
	"a": ["v_etagere_bocaux", Vector2i(3, 2), true],
	"b": ["v_etagere_graines", Vector2i(2, 2), true],
	"c": ["v_comptoir", Vector2i(4, 2), true],
	"d": ["v_etal_fruits", Vector2i(3, 2), true],
	"e": ["v_presentoir", Vector2i(2, 2), true],
	"f": ["v_tonneau_pommes", Vector2i(1, 2), true],
	"g": ["v_caisse_legumes", Vector2i(2, 1), true],
	"h": ["v_balance_marchand", Vector2i(2, 2), true],
	"i": ["v_sac_grains", Vector2i(1, 1), true],
	"j": ["v_panier_oeufs", Vector2i(1, 1), true],
	"n": ["v_lanterne_table", Vector2i(1, 2), true],
	"r": ["v_tapis_bleu", Vector2i(2, 3), false],
	"s": ["v_ficus", Vector2i(1, 2), true],
}

var _solides := {}           # cases bloquées par le plan (murs, meubles fixes) ; les décors du joueur n'y sont pas
var _calque_tapis: Node2D    # décors posés à plat (tapis, bannières), sous les meubles
var _calque_decors: Node2D   # décors du joueur (images + collisions)
var _calque_murs: Node2D     # décors accrochés au mur du haut (tableaux, horloge...), au-dessus des pans de mur
var _malle: MalleDeco
var _sprites_murs: Array = []   # pans de mur et murs de côté (repeints par appliquer_peinture)
var _sprites_sol: Array = []
var _papier_haut: Sprite2D      # (style « cosy ») le mur du haut : papier peint + lambris
var _papiers_cotes: Array = []  # (style « cosy ») les deux murs de côté


func _init() -> void:
	interieur = true


# Bruit des pas : planches dans une maison, dalles à la caserne.
func surface_pas(_pos: Vector2) -> String:
	return "dalle" if style == "caserne" else "bois"


func _ready() -> void:
	_construire()
	Etat.drapeau_change.connect(func(nom):
		if nom == drapeau_revele and drapeau_revele != "":
			call_deferred("_reconstruire"))


# Agrandissement acheté pendant la partie : on refait l'écran avec le nouveau plan.
func _reconstruire() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()
	_solides.clear()
	_sprites_murs.clear()
	_sprites_sol.clear()
	_papiers_cotes.clear()
	_construire()


func _construire() -> void:
	_appliquer_revelation()
	position = Vector2(grille * TAILLE_SALLE)
	modulate = teinte
	var def: Dictionary = STYLES.get(style, STYLES["maison"])
	var noir := ColorRect.new()   # tout l'écran en noir, la maison se dessine par-dessus
	noir.color = Color(0.13, 0.08, 0.06) if style == "cosy" else Color.BLACK   # (dehors de la maison : le bois sombre des poutres, pas le vide)
	noir.size = Vector2(TAILLE_SALLE)
	add_child(noir)
	# 1) le sol et les murs pleins
	var sols: Array = def["sol"]
	if sol_pierre:
		sols = STYLES["caserne"]["sol"]
	elif sol_fixe == "planches":
		sols = ["v_sol_planches_1", "v_sol_planches_2", "v_sol_planches_1"]
	var bas_cosy := int(_geometrie()["y_bas"]) if style == "cosy" else -1
	for y in layout.size():
		for x in layout[y].length():
			var c := layout[y][x]
			var cellule := Vector2i(x, y)
			if c == " ":
				_solides[cellule] = true
			elif c == "#":
				if style != "cosy" or y == bas_cosy:   # (style cosy : le mur du haut et les murs de côté sont dessinés d'un bloc plus bas)
					_sprites_murs.append(_poser(("v_mur_cadre" if papier_fixe == 10 else (STYLES["caserne"]["mur"] if sol_pierre else def["mur"])), Vector2(cellule * TUILE)))
				_solides[cellule] = true
			elif def["haut"].has(c):
				_solides[cellule] = true   # (le dessin du pan de mur vient après)
			else:
				_sprites_sol.append(_poser(sols[(x * 7 + y * 13) % sols.size()], Vector2(cellule * TUILE)))
	_calque_tapis = Node2D.new()   # (les tapis du joueur : au-dessus du sol, sous les meubles)
	add_child(_calque_tapis)
	if style == "cosy":
		_poser_murs_cosy()
	# 2) les pans de mur du haut (2x2), puis 3) les meubles, de haut en bas
	for y in layout.size():
		for x in layout[y].length():
			var c := layout[y][x]
			if def["haut"].has(c):
				var pan := _poser(def["haut"][c], Vector2(x * TUILE, y * TUILE))
				if c == "w" or c == "x":   # les pans unis se repeignent (pas la fenêtre, le tableau ni la cheminée)
					_sprites_murs.append(pan)
				for dx in 2:
					for dy in 2:
						_solides[Vector2i(x + dx, y + dy)] = true
	_calque_murs = Node2D.new()   # (les décors muraux du joueur : sur les pans de mur, derrière les meubles et le héros)
	add_child(_calque_murs)
	for y in layout.size():
		for x in layout[y].length():
			var c := layout[y][x]
			if MEUBLES.has(c):
				var m: Array = MEUBLES[c]
				var emprise: Vector2i = m[1]
				var sprite := _poser(m[0], Vector2.ZERO)
				sprite.flip_h = ("%d %d" % [x, y]) in meubles_miroir
				var taille := Vector2(sprite.texture.get_size())
				sprite.position = (Vector2((x + emprise.x / 2.0) * TUILE, (y + emprise.y) * TUILE) - Vector2(taille.x / 2.0, taille.y)).round()
				if m[2]:
					for dx in emprise.x:
						for dy in emprise.y:
							_solides[Vector2i(x + dx, y + dy)] = true
				if c == "k":   # le coffre de Maman : un VRAI coffre (coup d'épée pour l'ouvrir), à l'écart des murs
					sprite.queue_free()
					_creer_coffre_maman(Vector2i(x, y))
					continue
				if c == "Z":   # la malle : un corps à part, qui réagit au coup de lance
					_malle = MalleDeco.new()
					_malle.position = Vector2(x, y) * TUILE + Vector2(emprise * TUILE) / 2.0
					_malle.hote = self
					add_child(_malle)
	_calque_decors = Node2D.new()
	add_child(_calque_decors)
	if decorable:
		Decors.preparer()
		_ranger_murs_mal_places()
		poser_decors()
		appliquer_peinture()
	elif decors_fixes.size() > 0:
		poser_decors()
	if style == "cosy":
		_poser_ambiance()
	_poser_pnjs()
	_poser_passages()
	_poser_minijeu()
	_creer_collisions()
	lisser_hd(self)


func _creer_collisions() -> void:
	var corps := StaticBody2D.new()
	add_child(corps)
	for cellule in _solides:
		var forme := RectangleShape2D.new()
		forme.size = Vector2(TUILE, TUILE)
		var collision := CollisionShape2D.new()
		collision.shape = forme
		collision.position = Vector2(cellule * TUILE) + Vector2(TUILE, TUILE) / 2.0
		corps.add_child(collision)


# Une case libre pour poser le joueur (mode développeur) : la plus proche du milieu.
func point_arrivee() -> Vector2:
	var meilleure := Vector2i(12, 8)
	var distance := 1000000
	for y in layout.size():
		for x in layout[y].length():
			var c := Vector2i(x, y)
			if not _solides.has(c) and layout[y][x] in [".", "m"]:
				var d := (c - Vector2i(12, 8)).length_squared()
				if d < distance:
					meilleure = c
					distance = d
	return position + Vector2(meilleure * TUILE) + Vector2(8, 3)


# --- STYLE « COSY » : la maison achetée ------------------------------------------------------------------

# Où sont les murs ? (lu dans le plan : la 1re rangée de mur du haut, la 1re rangée de sol, la dernière rangée, les colonnes de côté)
func _geometrie() -> Dictionary:
	var y_sol := _haut_du_sol()
	var y_haut := y_sol
	while y_haut > 0 and layout[y_haut - 1][12] == "#":
		y_haut -= 1
	var x_g := 0
	var x_d := 0
	var ligne: String = layout[y_sol]
	for x in ligne.length():
		if ligne[x] == "#":
			if x_g == 0:
				x_g = x
			x_d = x
	var y_bas := y_sol
	for y in layout.size():
		if layout[y].contains("#"):
			y_bas = y
	return {"y_haut": y_haut, "y_sol": y_sol, "y_bas": y_bas, "x_g": x_g, "x_d": x_d}


# Le papier peint du mur du haut (+ lambris) et les murs de côté en perspective.
func _poser_murs_cosy() -> void:
	var g := _geometrie()
	var n := _papier_choisi()
	_papier_haut = Sprite2D.new()
	_papier_haut.centered = false
	_papier_haut.position = Vector2(g["x_g"], g["y_haut"]) * TUILE
	_papier_haut.texture = _image("v_papier_%d" % n)
	add_child(_papier_haut)
	for cote in 2:
		var c := Sprite2D.new()
		c.centered = false
		c.texture = _image("v_papier_cote_%d" % n)
		c.flip_h = cote == 1   # (le mur de droite est le miroir de celui de gauche)
		c.position = Vector2(g["x_g"] if cote == 0 else g["x_d"], g["y_haut"] if n == 10 else g["y_sol"]) * TUILE   # (le cadre « Zelda 3 » monte jusqu'en haut : pas de cassure au coin)
		add_child(c)
		_papiers_cotes.append(c)
	# la poutre du bas (le mur devant nous) : un liseré clair sur le dessus pour la détacher du noir
	var liseré := ColorRect.new()
	liseré.color = Color(0.62, 0.45, 0.3, 0.9)
	liseré.position = Vector2(g["x_g"], g["y_bas"]) * TUILE
	liseré.size = Vector2((g["x_d"] - g["x_g"] + 1) * TUILE, 1)
	add_child(liseré)
	# l'ombre que les murs jettent sur le sol (profondeur)
	_poser_ombres_murs(g)


func _papier_choisi() -> int:
	if papier_fixe >= 0:
		return papier_fixe
	var n := int(Etat.peinture["murs"])
	if n < 0 or n >= Decors.PAPIERS.size() or not n in Etat.papiers:
		return 0
	return n


# Un dégradé sombre le long du mur du haut et des murs de côté (la pièce paraît creusée, les meubles « posent » mieux).
func _poser_ombres_murs(g: Dictionary) -> void:
	var haut := TextureRect.new()
	var degrade := Gradient.new()
	degrade.colors = PackedColorArray([Color(0.1, 0.05, 0.02, 0.38), Color(0.1, 0.05, 0.02, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = degrade
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 12
	haut.texture = tex
	haut.stretch_mode = TextureRect.STRETCH_SCALE
	haut.position = Vector2((g["x_g"] + 1) * TUILE, g["y_sol"] * TUILE)
	haut.size = Vector2((g["x_d"] - g["x_g"] - 1) * TUILE, 12)
	add_child(haut)
	for cote in 2:
		var d := TextureRect.new()
		var dg := Gradient.new()
		dg.colors = PackedColorArray([Color(0.1, 0.05, 0.02, 0.3), Color(0.1, 0.05, 0.02, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = dg
		t.fill_from = Vector2(0 if cote == 0 else 1, 0)
		t.fill_to = Vector2(1 if cote == 0 else 0, 0)
		t.width = 8
		t.height = 4
		d.texture = t
		d.stretch_mode = TextureRect.STRETCH_SCALE
		d.size = Vector2(8, (g["y_bas"] - g["y_sol"]) * TUILE)
		d.position = Vector2((g["x_g"] + 1) * TUILE if cote == 0 else g["x_d"] * TUILE - 8, g["y_sol"] * TUILE)
		add_child(d)


# L'AMBIANCE : bords de la pièce un peu plus sombres (la lumière se concentre au milieu), poussière dorée qui flotte dans l'air.
func _poser_ambiance() -> void:
	var g := _geometrie()
	var vignette := Sprite2D.new()
	var degrade := Gradient.new()
	degrade.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	degrade.colors = PackedColorArray([Color(0.1, 0.04, 0.0, 0.0), Color(0.1, 0.04, 0.0, 0.0), Color(0.08, 0.03, 0.0, 0.5)])
	var tex := GradientTexture2D.new()
	tex.gradient = degrade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 100
	tex.height = 56
	vignette.texture = tex
	vignette.centered = false
	vignette.scale = Vector2(TAILLE_SALLE) / Vector2(100, 56)
	vignette.z_index = 40
	add_child(vignette)
	var poussiere := CPUParticles2D.new()
	poussiere.position = Vector2((g["x_g"] + g["x_d"] + 1) / 2.0 * TUILE, (g["y_sol"] + g["y_bas"]) / 2.0 * TUILE)
	poussiere.amount = 22
	poussiere.lifetime = 9.0
	poussiere.preprocess = 9.0
	poussiere.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	poussiere.emission_rect_extents = Vector2((g["x_d"] - g["x_g"] - 2) * TUILE / 2.0, (g["y_bas"] - g["y_sol"] - 1) * TUILE / 2.0)
	poussiere.direction = Vector2(0.4, -1)
	poussiere.spread = 40.0
	poussiere.gravity = Vector2.ZERO
	poussiere.initial_velocity_min = 1.5
	poussiere.initial_velocity_max = 4.0
	poussiere.scale_amount_min = 0.6
	poussiere.scale_amount_max = 1.2
	poussiere.color = Color(1.0, 0.9, 0.6, 0.35)
	var rampe := Gradient.new()
	rampe.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	poussiere.color_ramp = rampe
	poussiere.z_index = 41
	add_child(poussiere)


# --- MAISON À DÉCORER --------------------------------------------------------------------------------

func _def(id: String) -> Dictionary:
	return Decors.CATALOGUE[id]


# Le décor n° i se pose-t-il ici ? (les décors du JARDIN se posent dehors, dans la propriété : la maison les ignore)
func decor_ici(i: int) -> bool:
	return not Decors.est_jardin(Etat.decors[i]["id"])


func rangement() -> String:
	return "la malle"


# (Re)pose tous les décors du joueur : images alignées comme les meubles (centrées sur l'emprise, posées en bas), + collisions.
func poser_decors() -> void:
	for calque in [_calque_tapis, _calque_murs, _calque_decors]:
		for enfant in calque.get_children():
			enfant.queue_free()
	var places := []
	if decorable:
		for i in Etat.decors.size():
			if Etat.decors[i]["x"] >= 0 and decor_ici(i):
				places.append(Etat.decors[i])
	for ligne in decors_fixes:   # décors d'une pièce non décorable : "id x y" (ou "id x y r")
		var m := ligne.split(" ", false)
		if m.size() >= 3 and Decors.CATALOGUE.has(m[0]):
			places.append({"id": m[0], "x": int(m[1]), "y": int(m[2]), "r": int(m[3]) if m.size() > 3 else 0})
	places.sort_custom(func(a, b): return a["y"] + Decors.emprise_de(a).y < b["y"] + Decors.emprise_de(b).y)
	var hauteurs := {}   # index dans Etat.decors -> soulèvement (px) des petits objets posés sur une table
	for i in Etat.decors.size():
		var h := hauteur_sur_table(i)
		if h > 0:
			hauteurs[Etat.decors[i]] = h
	for passe in 2:   # 1re passe : meubles, tapis, tableaux ; 2e passe : les petits objets posés SUR les tables (dessinés par-dessus)
		for d in places:
			var h: int = hauteurs.get(d, 0)
			if (h > 0) != (passe == 1):
				continue
			var def := _def(d["id"])
			var calque := _calque_murs if Decors.est_mural(d["id"]) else (_calque_decors if def["bloque"] else _calque_tapis)
			var sprite := Sprite2D.new()
			var vue := Decors.vue(d["id"], Decors.rot(d))   # (orientation : image de ce côté, miroir, ou tapis pivoté)
			sprite.texture = _image(vue["image"])
			if est_hd(sprite.texture):
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				pixeliser(sprite)
			sprite.flip_h = vue["flip"]
			var emprise: Vector2i = vue["emprise"]
			var taille := Vector2(sprite.texture.get_size())
			if vue["rot"] != 0.0:   # un tapis pivoté : centré sur ses cases, à plat
				sprite.centered = true
				sprite.rotation_degrees = vue["rot"]
				sprite.position = (Vector2((d["x"] + emprise.x / 2.0) * TUILE, (d["y"] + emprise.y / 2.0) * TUILE)).round()
			else:
				sprite.centered = false
				sprite.position = (Vector2((d["x"] + emprise.x / 2.0) * TUILE, (d["y"] + emprise.y) * TUILE - h) - Vector2(taille.x / 2.0, taille.y)).round()
			calque.add_child(sprite)
			_vivifier_decor(sprite, d["id"])
			if def["bloque"] and h == 0:
				var corps: StaticBody2D = StaticBody2D.new()
				if d["id"] in Decors.ACTIFS:
					corps = DecorActif.new()
					corps.interieur = self
					corps.id = d["id"]
				var forme := RectangleShape2D.new()
				forme.size = Vector2(emprise * TUILE)
				var collision := CollisionShape2D.new()
				collision.shape = forme
				collision.position = Vector2(d["x"], d["y"]) * TUILE + Vector2(emprise * TUILE) / 2.0
				corps.add_child(collision)
				_calque_decors.add_child(corps)


# --- Petits objets SUR les tables (vase de fleurs sur la table ronde, lanterne sur le comptoir...) ---------------------------------------

# Les cases couvertes par un meuble-surface posé (table, comptoir, coffre...), avec le soulèvement (px) d'un objet posé dessus.
func _cases_surface() -> Dictionary:
	var surf := {}
	for i in Etat.decors.size():
		var d: Dictionary = Etat.decors[i]
		if d["x"] >= 0 and decor_ici(i) and Decors.SURFACES.has(d["id"]):
			var def: Dictionary = Decors.SURFACES[d["id"]]
			var e: Vector2i = Decors.emprise_de(d)
			for c in cases_de(d["id"], Vector2i(d["x"], d["y"]), Decors.rot(d)):
				if def["rangees"] == "toutes" or c.y == d["y"] + e.y - 1:
					surf[c] = int(def["lift"])
	return surf


# Le « pied » d'un objet = la rangée du bas de son emprise (un vase de 2 cases de haut ne pose qu'une case sur la table, sa tête dépasse).
func _pieds(id: String, case: Vector2i) -> Array[Vector2i]:
	var e: Vector2i = _def(id)["emprise"]
	var liste: Array[Vector2i] = []
	for dx in e.x:
		liste.append(Vector2i(case.x + dx, case.y + e.y - 1))
	return liste


# De combien (px) le décor n° i est-il soulevé parce qu'il est posé sur une table ? 0 = par terre (ou pas un petit objet).
func hauteur_sur_table(i: int) -> int:
	var d: Dictionary = Etat.decors[i]
	if d["x"] < 0:
		return 0
	return soulevement_pour(d["id"], Vector2i(d["x"], d["y"]))


# Si on posait un décor de type `id` en `case` : de combien serait-il soulevé (0 = il serait par terre) ?
func soulevement_pour(id: String, case: Vector2i) -> int:
	if not Decors.est_petit(id):
		return 0
	var surf := _cases_surface()
	var h := 0
	for c in _pieds(id, case):
		if not surf.has(c):
			return 0
		h = maxi(h, int(surf[c]))
	return h


# Les petits objets posés sur le meuble n° `index` (pour les ranger quand on déplace la table).
func objets_sur(index: int) -> Array:
	var d: Dictionary = Etat.decors[index]
	var liste := []
	if d["x"] < 0 or not Decors.SURFACES.has(d["id"]):
		return liste
	var cases := cases_de(d["id"], Vector2i(d["x"], d["y"]), Decors.rot(d))
	for i in Etat.decors.size():
		if i != index and hauteur_sur_table(i) > 0:
			for c in _pieds(Etat.decors[i]["id"], Vector2i(Etat.decors[i]["x"], Etat.decors[i]["y"])):
				if c in cases:
					liste.append(i)
					break
	return liste


# Décors « vivants » : le panneau des rubans s'allume selon les rubans gagnés, la vitrine expose les insignes trouvés.
# Les positions sont en pixels du jeu, dans l'image (les images HD sont 3 fois plus grandes, d'où les /3).
const JEUX_RUBANS := ["tir", "poules", "champ"]
const COLONNES_RUBANS := [24.0, 43.0, 62.0, 81.0, 100.0]
const RANGEES_RUBANS := [[12.0, 40.0], [50.0, 76.0], [80.0, 108.0]]   # bronze, argent, or (haut, bas)
const ETAGERES_VITRINE := [[31.0, 4], [58.0, 3], [84.0, 3]]            # (dessus de l'étagère, nombre d'insignes)


func _vivifier_decor(sprite: Sprite2D, id: String) -> void:
	if id in Decors.LUMINEUX:
		_poser_lueur(sprite, id)
	if id in Decors.FENETRES:
		_poser_rayon_fenetre(sprite)
	if id == "rubans_mur":
		for colonne in COLONNES_RUBANS.size():
			for niveau in 3:
				var gagne := false
				if colonne < JEUX_RUBANS.size():
					for n in range(niveau, 3):
						if Etat.est("ruban_%s_%s" % [JEUX_RUBANS[colonne], ["bronze", "argent", "or"][n]]):
							gagne = true
				var haut: float = RANGEES_RUBANS[niveau][0] / 3.0
				var bas: float = RANGEES_RUBANS[niveau][1] / 3.0
				var cx: float = COLONNES_RUBANS[colonne] / 3.0
				if not gagne:
					# ruban pas encore gagné : voile sombre
					var voile := ColorRect.new()
					voile.color = Color(0.08, 0.04, 0.1, 0.62)
					voile.position = Vector2(cx - 2.6, haut)
					voile.size = Vector2(5.2, bas - haut)
					sprite.add_child(voile)
				else:
					var eclat := Polygon2D.new()
					eclat.polygon = PackedVector2Array([Vector2(0, -2), Vector2(0.7, -0.7), Vector2(2, 0), Vector2(0.7, 0.7), Vector2(0, 2), Vector2(-0.7, 0.7), Vector2(-2, 0), Vector2(-0.7, -0.7)])
					eclat.color = Color(1, 1, 0.85, 0.9)
					eclat.position = Vector2(cx, haut + 3.0)
					sprite.add_child(eclat)
					var tween := eclat.create_tween().set_loops()
					tween.tween_interval(randf_range(0.2, 3.0))
					tween.tween_property(eclat, "scale", Vector2(1.5, 1.5), 0.25)
					tween.tween_property(eclat, "scale", Vector2(0.0, 0.0), 0.35)
					tween.tween_interval(randf_range(2.0, 4.0))
	elif id == "vitrine":
		var tex := _image("insigne")
		var numero := 0
		var total := Etat.nombre_insignes()
		for etagere in ETAGERES_VITRINE:
			var n: int = etagere[1]
			for i in n:
				var objet := Sprite2D.new()
				objet.texture = tex
				objet.scale = Vector2(0.62, 0.62)
				var x := lerpf(9.0, 25.0, (i + 0.5) / n) if n > 1 else 17.0
				objet.position = Vector2(x, etagere[0] / 3.0 - 4.0)
				if numero >= total:
					objet.modulate = Color(0, 0, 0, 0.28)   # place vide : simple silhouette
				else:
					var halo := Sprite2D.new()
					halo.texture = tex
					halo.modulate = Color(1, 0.9, 0.5, 0.35)
					halo.scale = Vector2(1.5, 1.5)
					objet.add_child(halo)
					halo.show_behind_parent = true
				sprite.add_child(objet)
				numero += 1


# Lueur chaude qui vacille autour d'une source de lumière (lanterne, lampadaire, applique, poêle) : halo additif, sans lumière réelle (la pièce n'est pas dans le noir).
# Réglages : Decors.LUEURS (position de la source dans l'image, rayon, intensité, vacillement fort pour le feu).
func _poser_lueur(sprite: Sprite2D, id := "") -> void:
	var reglage: Array = Decors.LUEURS.get(id, [0.4, 20, 0.6, false])
	var rayon: float = reglage[1]
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1.0, 0.82, 0.45, reglage[2]), Color(1.0, 0.7, 0.3, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var halo := Sprite2D.new()
	halo.texture = tex
	halo.scale = Vector2(rayon * 2.0 / 64.0, rayon * 2.0 / 64.0)
	var taille := Vector2(sprite.texture.get_size())
	halo.position = Vector2(taille.x / 2.0, taille.y * reglage[0])
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = mat
	halo.z_index = 1
	sprite.add_child(halo)
	var fort: bool = reglage[3]
	var tween := halo.create_tween().set_loops()
	for k in 4:   # (le feu d'un poêle ne fait jamais la même flamme deux fois de suite)
		tween.tween_property(halo, "modulate:a", randf_range(0.45, 0.7) if fort else randf_range(0.55, 0.75), randf_range(0.12, 0.3) if fort else randf_range(0.5, 0.9))
		tween.tween_property(halo, "modulate:a", randf_range(0.85, 1.0), randf_range(0.12, 0.3) if fort else randf_range(0.5, 0.9))
	if fort:   # quelques braises qui montent du poêle
		var braises := CPUParticles2D.new()
		braises.position = Vector2(taille.x / 2.0, taille.y * 0.3)
		braises.amount = 4
		braises.lifetime = 1.6
		braises.direction = Vector2(0, -1)
		braises.spread = 25.0
		braises.gravity = Vector2.ZERO
		braises.initial_velocity_min = 6.0
		braises.initial_velocity_max = 12.0
		braises.color = Color(1.0, 0.6, 0.2, 0.9)
		braises.scale_amount_min = 0.7
		braises.scale_amount_max = 1.1
		var degrade := Gradient.new()
		degrade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		braises.color_ramp = degrade
		braises.z_index = 2
		sprite.add_child(braises)


# Une fenêtre laisse entrer un RAYON DE SOLEIL : un faisceau doré sur le sol (qui respire doucement), avec de la poussière dedans.
func _poser_rayon_fenetre(sprite: Sprite2D) -> void:
	var t := Vector2(sprite.texture.get_size())
	var faisceau := Polygon2D.new()
	var haut := t.y + 16.0   # (le sol commence 1 case sous le bas de la fenêtre : le lambris)
	faisceau.polygon = PackedVector2Array([Vector2(t.x * 0.1, haut), Vector2(t.x * 0.9, haut), Vector2(t.x * 0.9 + 26.0, haut + 50.0), Vector2(t.x * 0.1 + 26.0, haut + 50.0)])
	faisceau.vertex_colors = PackedColorArray([Color(1.0, 0.92, 0.6, 0.26), Color(1.0, 0.92, 0.6, 0.26), Color(1.0, 0.92, 0.6, 0.0), Color(1.0, 0.92, 0.6, 0.0)])
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	faisceau.material = mat
	if sprite.flip_h:
		faisceau.scale.x = -1
		faisceau.position.x = t.x
	faisceau.z_index = 1
	sprite.add_child(faisceau)
	var tween := faisceau.create_tween().set_loops()
	tween.tween_property(faisceau, "modulate:a", 0.65, randf_range(2.5, 4.0))
	tween.tween_property(faisceau, "modulate:a", 1.0, randf_range(2.5, 4.0))
	var grains := CPUParticles2D.new()
	grains.position = Vector2(t.x * 0.5 + 13.0, haut + 25.0)
	grains.amount = 7
	grains.lifetime = 5.0
	grains.preprocess = 5.0
	grains.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	grains.emission_rect_extents = Vector2(t.x * 0.4, 20.0)
	grains.direction = Vector2(0.3, -1)
	grains.spread = 30.0
	grains.gravity = Vector2.ZERO
	grains.initial_velocity_min = 1.0
	grains.initial_velocity_max = 3.0
	grains.color = Color(1.0, 0.95, 0.7, 0.6)
	grains.scale_amount_min = 0.7
	grains.scale_amount_max = 1.2
	var rampe := Gradient.new()
	rampe.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	grains.color_ramp = rampe
	grains.z_index = 2
	sprite.add_child(grains)


# Les cases (de l'écran) couvertes par un décor posé en `case`.
func cases_de(id: String, case: Vector2i, r := 0) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	var emprise: Vector2i = Decors.vue(id, r)["emprise"]
	for dx in emprise.x:
		for dy in emprise.y:
			liste.append(case + Vector2i(dx, dy))
	return liste


# Le décor posé sur cette case (index dans Etat.decors), les meubles avant les tapis ; -1 s'il n'y en a pas.
func decor_en(case: Vector2i) -> int:
	for i in Etat.decors.size():   # un petit objet posé sur une table se choisit avant la table
		if hauteur_sur_table(i) > 0 and case in cases_de(Etat.decors[i]["id"], Vector2i(Etat.decors[i]["x"], Etat.decors[i]["y"]), Decors.rot(Etat.decors[i])):
			return i
	var tapis := -1
	for i in Etat.decors.size():
		var d: Dictionary = Etat.decors[i]
		if d["x"] >= 0 and decor_ici(i) and case in cases_de(d["id"], Vector2i(d["x"], d["y"]), Decors.rot(d)):
			if _def(d["id"])["bloque"]:
				return i
			tapis = i
	return tapis


func _vitales() -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for ligne in cases_vitales:
		var m := ligne.split(" ")
		liste.append(Vector2i(int(m[0]), int(m[1])))
	return liste


# Une case de SOL de la pièce (pas un mur, pas la porte, pas sous un meuble fixe) ?
func _sol_libre(case: Vector2i) -> bool:
	if case.y < 0 or case.y >= layout.size() or case.x < 0 or case.x >= layout[case.y].length():
		return false
	return layout[case.y][case.x] == "." and not _solides.has(case)


# Coup de lance sur un décor actif.
func utiliser_decor(id: String) -> void:
	if id in ["lit_bleu", "pk_lit", "p16_lit_vert", "p16_lit_bleu"] and not Etat.en_dialogue:
		var menu := MenuListe.ouvrir(self, "Un bon lit", [{"texte": "Dormir un peu"}, {"texte": "Pas maintenant"}])
		menu.choisi.connect(func(i):
			if i == 0:
				_dormir())


static var dernier_dodo := -1000.0


func _dormir() -> void:
	if Jardin.maintenant() - dernier_dodo < 300.0:   # pas deux siestes de suite (le jardin ne boit pas 10 fois !)
		Etat.annoncer("Tu n'as pas sommeil... Reviens un peu plus tard.")
		return
	dernier_dodo = Jardin.maintenant()
	Etat.en_dialogue = true
	var voile := CanvasLayer.new()
	voile.layer = 20
	var noir := ColorRect.new()
	noir.color = Color(0.02, 0.02, 0.08, 0.0)
	noir.size = Vector2(TAILLE_SALLE)
	voile.add_child(noir)
	add_child(voile)
	var t := create_tween()
	t.tween_property(noir, "color:a", 1.0, 0.9)
	t.tween_interval(0.8)
	t.tween_callback(_au_reveil)
	t.tween_property(noir, "color:a", 0.0, 0.9)
	t.tween_callback(func():
		voile.queue_free()
		Etat.en_dialogue = false)


# Pendant la nuit : cœurs rendus, partie sauvée, chaque plante qui pousse a bu (avance de 20 %, terre humide).
func _au_reveil() -> void:
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur and joueur.has_method("soigner"):
		joueur.soigner()
	var arrosees := 0
	for cle in Etat.jardin:
		var d: Dictionary = Etat.jardin[cle]
		if d["etat"] == "plantee" and Jardin.CULTURES.has(d["graine"]):
			var duree: float = Jardin.CULTURES[d["graine"]]["duree"]
			if (Jardin.maintenant() - float(d["t"])) < duree:
				d["t"] = float(d["t"]) - duree * 0.2
				d["eau"] = Jardin.maintenant()
				arrosees += 1
	Etat.sauver()
	Etat.annoncer("Bien dormi ! Tes cœurs sont rétablis et la partie est sauvée." + (" Le jardin a bu pendant la nuit." if arrosees > 0 else ""))


# Anciennes sauvegardes : un décor mural qui avait été posé au sol retourne dans la malle (il se raccroche au mur ensuite).
func _ranger_murs_mal_places() -> void:
	var change := false
	for i in Etat.decors.size():
		var d: Dictionary = Etat.decors[i]
		if d["x"] >= 0 and decor_ici(i) and Decors.est_mural(d["id"]) and not _mur_libre(i, cases_de(d["id"], Vector2i(d["x"], d["y"]), Decors.rot(d))):
			d["x"] = -1
			d["y"] = -1
			change = true
	if change:
		Etat.sauver()


# La 1re rangée de sol de la pièce (au-dessus : le mur du haut).
func _haut_du_sol() -> int:
	for y in layout.size():
		if layout[y].contains("."):
			return y
	return 5


# Les cases couvertes par un pan de mur qui n'est pas uni (fenêtre, tableau, cheminée) : on n'y accroche rien.
func _pans_pris() -> Dictionary:
	var pris := {}
	for y in layout.size():
		for x in layout[y].length():
			var c := layout[y][x]
			if c in ["y", "z", "v"]:
				for dx in 2:
					for dy in 2:
						pris[Vector2i(x + dx, y + dy)] = true
	return pris


# La 1re rangée du mur du haut (la rangée 3 dans les vieilles maisons à pans de 2x2 ; la rangée 2 dans la maison cosy).
func _mur_y0() -> int:
	return int(_geometrie()["y_haut"]) if style == "cosy" else 3


# Un décor mural peut-il être accroché sur ces cases ? (mur du haut, au-dessus du sol, pas sur un pan spécial ni un autre décor mural)
# Une FENÊTRE ne se pose qu'en haut du mur (sa base repose sur le lambris).
func _mur_libre(index: int, cases: Array[Vector2i]) -> bool:
	var sol_y := _haut_du_sol()
	var pris := _pans_pris()
	if Decors.FENETRES.has(Etat.decors[index]["id"]):
		for c in cases:
			if c.y != _mur_y0() and c.y != _mur_y0() + 1:
				return false
		if cases[0].y != _mur_y0():
			return false
	for c in cases:
		if c.y < _mur_y0() or c.y >= sol_y or c.x < 0 or c.y >= layout.size() or c.x >= layout[c.y].length():
			return false
		var lettre := layout[c.y][c.x]
		if lettre == " " or lettre == "." or lettre == "m" or pris.has(c):
			return false
		if layout[sol_y][c.x] != ".":   # (pas au-dessus d'un coin ou d'un mur de côté)
			return false
	for i in Etat.decors.size():
		var d: Dictionary = Etat.decors[i]
		if i != index and d["x"] >= 0 and decor_ici(i) and Decors.est_mural(d["id"]):
			for c in cases_de(d["id"], Vector2i(d["x"], d["y"]), Decors.rot(d)):
				if c in cases:
					return false
	return true


# Les cases occupées par les décors bloquants (sauf celui d'index `sauf`).
func _cases_decors(sauf: int) -> Dictionary:
	var occupe := {}
	for i in Etat.decors.size():
		var d: Dictionary = Etat.decors[i]
		if i != sauf and d["x"] >= 0 and decor_ici(i) and _def(d["id"])["bloque"] and hauteur_sur_table(i) == 0:
			for c in cases_de(d["id"], Vector2i(d["x"], d["y"]), Decors.rot(d)):
				occupe[c] = true
	return occupe


# Peut-on poser le décor n° `index` (de type `id`) en `case` ? Vérifie le sol, les autres décors, le joueur, les habitants,
# et que la porte mène toujours aux cases vitales (on ne s'enferme jamais).
func peut_poser(index: int, case: Vector2i) -> bool:
	var id: String = Etat.decors[index]["id"]
	var def := _def(id)
	var cases := cases_de(id, case, Decors.rot(Etat.decors[index]))
	if Decors.est_petit(id) and not Decors.est_mural(id):   # sur une table ? (les pieds de l'objet doivent tous être sur le plateau, sans autre objet dessus)
		var surf := _cases_surface()
		var pieds := _pieds(id, case)
		var dessus := true
		for c in pieds:
			if not surf.has(c):
				dessus = false
		if dessus:
			for j in Etat.decors.size():
				if j != index and hauteur_sur_table(j) > 0:
					for c in _pieds(Etat.decors[j]["id"], Vector2i(Etat.decors[j]["x"], Etat.decors[j]["y"])):
						if c in pieds:
							return false
			return true
	if Decors.est_mural(id):   # un décor mural : seulement sur le mur du haut, jamais sur une fenêtre, un tableau fixe ou la cheminée, ni sur un autre décor mural
		return _mur_libre(index, cases)
	for c in cases:
		if not _sol_libre(c):
			return false
	if not def["bloque"]:   # un tapis : seulement pas sur un autre tapis
		for i in Etat.decors.size():
			var d: Dictionary = Etat.decors[i]
			if i != index and d["x"] >= 0 and decor_ici(i) and not _def(d["id"])["bloque"] and not Decors.est_mural(d["id"]):
				for c in cases_de(d["id"], Vector2i(d["x"], d["y"]), Decors.rot(d)):
					if c in cases:
						return false
		return true
	var occupe := _cases_decors(index)
	var vitales := _vitales()
	for c in cases:
		if occupe.has(c) or c in vitales:
			return false
	# ni sur le joueur, ni sur un habitant
	var corps: Array = get_tree().get_nodes_in_group("pnj")
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur:
		corps.append(joueur)
	for n in corps:
		var pied := Vector2i(((n.global_position - position) / TUILE).floor())
		if pied in cases:
			return false
	for c in cases:
		occupe[c] = true
	return _vitales_atteignables(occupe)


# Depuis la porte (1re case vitale), toutes les cases vitales sont-elles atteignables à pied ?
func _vitales_atteignables(occupe: Dictionary) -> bool:
	var vitales := _vitales()
	if vitales.is_empty():
		return true
	var vus := {vitales[0]: true}
	var file: Array[Vector2i] = [vitales[0]]
	while not file.is_empty():
		var c: Vector2i = file.pop_back()
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + v
			if not vus.has(n) and _sol_libre(n) and not occupe.has(n):
				vus[n] = true
				file.append(n)
	for c in vitales:
		if not vus.has(c):
			return false
	return true


# Coup de lance sur la malle : le MENU DÉCO s'ouvre (placer les meubles, changer le papier peint / peindre les murs, changer le sol).
func ouvrir_menu_deco() -> void:
	if not decorable or Etat.en_dialogue:
		return
	var cosy := style == "cosy"
	var entrees: Array = [{"texte": "Placer les meubles"}]
	if cosy and papier_fixe >= 0:
		pass   # murs « Zelda 3 » imposés : plus de papier peint à choisir
	elif cosy:
		entrees.append({"texte": "Papier peint : " + String(Decors.PAPIERS[_papier_choisi()]["nom"])})
	else:
		entrees.append({"texte": "Peindre les murs", "couleur": Decors.COULEURS_MURS[Etat.peinture["murs"]]["couleur"]})
	entrees.append({"texte": "Changer le sol", "couleur": Decors.COULEURS_SOL[Etat.peinture["sol"]]["couleur"]})
	entrees.append({"texte": "Fermer"})
	var menu := MenuListe.ouvrir(self, "Ma maison", entrees)
	menu.choisi.connect(_suite_menu_deco)


func _suite_menu_deco(i: int) -> void:
	await get_tree().create_timer(0.2).timeout   # (le menu finit de se fermer)
	if i == 0:
		ouvrir_decoration()
	elif i == 1 and not (style == "cosy" and papier_fixe >= 0):
		if style == "cosy":
			_menu_papier()
		else:
			_menu_peinture("murs")
	elif i == 1 or (i == 2 and not (style == "cosy" and papier_fixe >= 0)):
		_menu_peinture("sol")


# Choisir son PAPIER PEINT dans une grille d'images (ceux qu'on possède) : le mur change en direct quand on survole, Espace garde, Échap annule.
# Les autres papiers s'achètent chez Romane et Valentine (rayon « Murs »).
func _menu_papier() -> void:
	var entrees: Array = []
	for n in Decors.PAPIERS.size():
		if n in Etat.papiers:
			entrees.append({"cle": n, "nom": String(Decors.PAPIERS[n]["nom"]), "texture": _image("v_papier_icone_%d" % n), "rayon": "*", "texte": String(Decors.PAPIERS[n]["texte"]),
				"badge": "posé" if n == _papier_choisi() else "", "badge_couleur": Color(0.5, 1.0, 0.6)})
	var gardee := {"n": _papier_choisi()}
	Etat.en_dialogue = true
	Etat.en_menu = true
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur:
		joueur.set_physics_process(false)
		joueur.sprite.play("repos_" + joueur.direction)
	var grille := GrilleDecors.ouvrir(self, "Papier peint", [["Papiers", "*"]], entrees, {"aide": "Flèches : essayer    Espace : garder    Échap : annuler    (d'autres papiers chez Romane et Valentine)", "compact": true})
	var ferme := func(garder: bool):
		if not is_instance_valid(grille):
			return
		if not garder:
			Etat.peinture["murs"] = gardee["n"]
			appliquer_peinture()
		grille.fermer_grille()
		await get_tree().create_timer(0.3).timeout
		Etat.en_dialogue = false
		Etat.en_menu = false
		if joueur:
			joueur.set_physics_process(true)
		ouvrir_menu_deco()
	grille.survole.connect(func(cle):
		Etat.peinture["murs"] = int(cle)
		appliquer_peinture())
	grille.confirme.connect(func(cle):
		Etat.peinture["murs"] = int(cle)
		appliquer_peinture()
		Etat.sauver()
		Etat.annoncer("Papier peint « %s » : c'est posé !" % String(Decors.PAPIERS[int(cle)]["nom"]))
		ferme.call(true))
	grille.ferme.connect(func(): ferme.call(false))


# Le mode décoration (placer les meubles à la souris / au curseur).
func ouvrir_decoration() -> void:
	if decorable and not Etat.en_dialogue:
		add_child(Decoration.creer(self))


# Choisir une couleur : on voit le résultat tout de suite (survol), Espace garde, Échap annule l'essai.
func _menu_peinture(type: String) -> void:
	var liste: Array = Decors.COULEURS_MURS if type == "murs" else Decors.COULEURS_SOL
	var entrees: Array = []
	for c in liste:
		entrees.append({"texte": c["nom"], "couleur": c["couleur"]})
	var memo := {"gardee": int(Etat.peinture[type])}   # (un dictionnaire : une lambda GDScript copie les variables simples, elle ne verrait pas le changement)
	var menu := MenuListe.ouvrir(self, "Peinture des murs" if type == "murs" else "Revêtement du sol", entrees, memo["gardee"], true)
	menu.survol.connect(func(i):
		Etat.peinture[type] = i
		appliquer_peinture())
	menu.choisi.connect(func(i):
		memo["gardee"] = i
		Etat.peinture[type] = i
		appliquer_peinture()
		Etat.sauver()
		Etat.annoncer("« %s » : c'est peint !" % liste[i]["nom"]))
	menu.ferme.connect(func():
		Etat.peinture[type] = memo["gardee"]
		appliquer_peinture()
		await get_tree().create_timer(0.3).timeout
		ouvrir_menu_deco())


const SHADER_PEINTURE := """shader_type canvas_item;
uniform vec3 teinte = vec3(1.0, 1.0, 1.0);
uniform float force = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 peint = teinte * (0.4 + 0.95 * l);
	COLOR = vec4(mix(c.rgb, peint, force), c.a);
}
"""


# Applique les couleurs choisies (Etat.peinture) aux murs et au sol : la teinte suit la lumière du bois, les détails restent.
func appliquer_peinture() -> void:
	if not decorable:
		return
	if style == "cosy":   # papier peint : on change l'image du mur du haut et des murs de côté
		var n := _papier_choisi()
		if _papier_haut:
			_papier_haut.texture = _image("v_papier_%d" % n)
		for c in _papiers_cotes:
			c.texture = _image("v_papier_cote_%d" % n)
		_peindre(_sprites_sol, Decors.COULEURS_SOL[clampi(Etat.peinture["sol"], 0, Decors.COULEURS_SOL.size() - 1)])
		return
	_peindre(_sprites_murs, Decors.COULEURS_MURS[clampi(Etat.peinture["murs"], 0, Decors.COULEURS_MURS.size() - 1)])
	_peindre(_sprites_sol, Decors.COULEURS_SOL[clampi(Etat.peinture["sol"], 0, Decors.COULEURS_SOL.size() - 1)])


func _peindre(sprites: Array, couleur: Dictionary) -> void:
	var materiel: ShaderMaterial = null
	if couleur["force"] > 0.0:
		var shader := Shader.new()
		shader.code = SHADER_PEINTURE
		materiel = ShaderMaterial.new()
		materiel.shader = shader
		materiel.set_shader_parameter("teinte", Vector3(couleur["couleur"].r, couleur["couleur"].g, couleur["couleur"].b))
		materiel.set_shader_parameter("force", couleur["force"])
	for s in sprites:
		if is_instance_valid(s):
			s.material = materiel


# Le coffre de la maison de Maman : même coffre que dehors (images HD du village), s'ouvre d'un coup d'épée.
# Récompense : un petit pécule + un clin d'œil (le masque d'enfance offert par son père).
func _creer_coffre_maman(case: Vector2i) -> void:
	var images: Array[Texture2D] = []
	for i in range(1, 6):
		var hd := Ecran.charger_hd("v_coffre_%d" % i)
		images.append(hd if hd != null else _image("coffre_%d" % i))
	var coffre := Coffre.new()
	coffre.position = Vector2(case * TUILE)
	add_child(coffre)
	coffre.recompense = "rubis:50"
	coffre.initialiser("coffre_maman", "Un vieux masque d'enfant : celui que Papa t'avait offert ! Au fond, 50 rubis.", images, _image("insigne"))
	_solides[case] = true
