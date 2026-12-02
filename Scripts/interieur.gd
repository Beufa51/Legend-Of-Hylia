extends Ecran
class_name Interieur
# L'INTÉRIEUR d'une maison (un seul écran, 25 x 14 cases, même taille que les autres).
# On y entre par une porte de l'extérieur (voir `passages` dans ecran.gd) et on en sort de même.
# `style` : "maison" (bois, murs crème) ou "caserne" (pierre).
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
# MAISON À DÉCORER (`decorable`) : les meubles achetés chez Rosine (Etat.decors, catalogue decors.gd) sont posés par-dessus le plan.
# `cases_vitales` ("x y") : des cases qui doivent toujours rester libres et atteignables depuis la porte (réveil au lit, tableau d'honneur...).
# AGRANDIR : la maison utilise `layout_revele` quand `drapeau_revele` est levé (voir ecran.gd), même en direct (on reconstruit l'écran).

@export var style := "maison"
@export var decorable := false
@export var cases_vitales: PackedStringArray

# Par style : sol, murs. Meubles : lettre -> [image, emprise (largeur, hauteur) en cases, bloque ?]
const STYLES := {
	"maison": {
		"sol": ["v_sol_bois", "v_sol_bois", "v_sol_bois", "v_sol_bois_b", "v_sol_bois_c"],
		"mur": "v_mur_bois",
		"haut": {"w": "v_mur_a", "x": "v_mur_b", "y": "v_mur_fenetre", "v": "v_mur_tableau", "z": "v_cheminee"},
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
	# La BOUTIQUE de Rosine (images HD : Outils/traiter_hd2.py)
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


func _init() -> void:
	interieur = true


# Bruit des pas : planches dans une maison, dalles à la caserne.
func surface_pas(_pos: Vector2) -> String:
	return "bois" if style == "maison" else "dalle"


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
	_construire()


func _construire() -> void:
	_appliquer_revelation()
	position = Vector2(grille * TAILLE_SALLE)
	modulate = teinte
	var def: Dictionary = STYLES.get(style, STYLES["maison"])
	var noir := ColorRect.new()   # tout l'écran en noir, la maison se dessine par-dessus
	noir.color = Color.BLACK
	noir.size = Vector2(TAILLE_SALLE)
	add_child(noir)
	# 1) le sol et les murs pleins
	var sols: Array = def["sol"]
	for y in layout.size():
		for x in layout[y].length():
			var c := layout[y][x]
			var cellule := Vector2i(x, y)
			if c == " ":
				_solides[cellule] = true
			elif c == "#":
				_sprites_murs.append(_poser(def["mur"], Vector2(cellule * TUILE)))
				_solides[cellule] = true
			elif def["haut"].has(c):
				_solides[cellule] = true   # (le dessin du pan de mur vient après)
			else:
				_sprites_sol.append(_poser(sols[(x * 7 + y * 13) % sols.size()], Vector2(cellule * TUILE)))
	_calque_tapis = Node2D.new()   # (les tapis du joueur : au-dessus du sol, sous les meubles)
	add_child(_calque_tapis)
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
	for i in Etat.decors.size():
		if Etat.decors[i]["x"] >= 0 and decor_ici(i):
			places.append(Etat.decors[i])
	places.sort_custom(func(a, b): return a["y"] + _def(a["id"])["emprise"].y < b["y"] + _def(b["id"])["emprise"].y)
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
			sprite.texture = _image(def["image"])
			if est_hd(sprite.texture):
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				pixeliser(sprite)
			sprite.centered = false
			sprite.flip_h = d.get("m", false)   # « tourné » : l'image est retournée comme dans un miroir
			var emprise: Vector2i = def["emprise"]
			var taille := Vector2(sprite.texture.get_size())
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
			var e: Vector2i = _def(d["id"])["emprise"]
			for c in cases_de(d["id"], Vector2i(d["x"], d["y"])):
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
	var cases := cases_de(d["id"], Vector2i(d["x"], d["y"]))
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
		_poser_lueur(sprite)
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


# Petite lueur chaude qui vacille autour d'une lanterne (halo additif, sans lumière réelle : la pièce n'est pas dans le noir).
func _poser_lueur(sprite: Sprite2D) -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1.0, 0.82, 0.45, 0.6), Color(1.0, 0.7, 0.3, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var halo := Sprite2D.new()
	halo.texture = tex
	var taille := Vector2(sprite.texture.get_size())
	halo.position = Vector2(taille.x / 2.0, taille.y * 0.4)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = mat
	halo.z_index = 1
	sprite.add_child(halo)
	var tween := halo.create_tween().set_loops()
	tween.tween_property(halo, "modulate:a", randf_range(0.55, 0.75), randf_range(0.5, 0.9))
	tween.tween_property(halo, "modulate:a", 1.0, randf_range(0.5, 0.9))


# Les cases (de l'écran) couvertes par un décor posé en `case`.
func cases_de(id: String, case: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	var emprise: Vector2i = _def(id)["emprise"]
	for dx in emprise.x:
		for dy in emprise.y:
			liste.append(case + Vector2i(dx, dy))
	return liste


# Le décor posé sur cette case (index dans Etat.decors), les meubles avant les tapis ; -1 s'il n'y en a pas.
func decor_en(case: Vector2i) -> int:
	for i in Etat.decors.size():   # un petit objet posé sur une table se choisit avant la table
		if hauteur_sur_table(i) > 0 and case in cases_de(Etat.decors[i]["id"], Vector2i(Etat.decors[i]["x"], Etat.decors[i]["y"])):
			return i
	var tapis := -1
	for i in Etat.decors.size():
		var d: Dictionary = Etat.decors[i]
		if d["x"] >= 0 and decor_ici(i) and case in cases_de(d["id"], Vector2i(d["x"], d["y"])):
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
	if id == "lit_bleu" and not Etat.en_dialogue:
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
		if d["x"] >= 0 and decor_ici(i) and Decors.est_mural(d["id"]) and not _mur_libre(i, cases_de(d["id"], Vector2i(d["x"], d["y"]))):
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


# Un décor mural peut-il être accroché sur ces cases ? (mur du haut, au-dessus du sol, pas sur un pan spécial ni un autre décor mural)
func _mur_libre(index: int, cases: Array[Vector2i]) -> bool:
	var sol_y := _haut_du_sol()
	var pris := _pans_pris()
	for c in cases:
		if c.y < 3 or c.y >= sol_y or c.x < 0 or c.y >= layout.size() or c.x >= layout[c.y].length():
			return false
		var lettre := layout[c.y][c.x]
		if lettre == " " or lettre == "." or lettre == "m" or pris.has(c):
			return false
		if layout[sol_y][c.x] != ".":   # (pas au-dessus d'un coin ou d'un mur de côté)
			return false
	for i in Etat.decors.size():
		var d: Dictionary = Etat.decors[i]
		if i != index and d["x"] >= 0 and decor_ici(i) and Decors.est_mural(d["id"]):
			for c in cases_de(d["id"], Vector2i(d["x"], d["y"])):
				if c in cases:
					return false
	return true


# Les cases occupées par les décors bloquants (sauf celui d'index `sauf`).
func _cases_decors(sauf: int) -> Dictionary:
	var occupe := {}
	for i in Etat.decors.size():
		var d: Dictionary = Etat.decors[i]
		if i != sauf and d["x"] >= 0 and decor_ici(i) and _def(d["id"])["bloque"] and hauteur_sur_table(i) == 0:
			for c in cases_de(d["id"], Vector2i(d["x"], d["y"])):
				occupe[c] = true
	return occupe


# Peut-on poser le décor n° `index` (de type `id`) en `case` ? Vérifie le sol, les autres décors, le joueur, les habitants,
# et que la porte mène toujours aux cases vitales (on ne s'enferme jamais).
func peut_poser(index: int, case: Vector2i) -> bool:
	var id: String = Etat.decors[index]["id"]
	var def := _def(id)
	var cases := cases_de(id, case)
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
				for c in cases_de(d["id"], Vector2i(d["x"], d["y"])):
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


# Coup de lance sur la malle : le MENU DÉCO s'ouvre (placer les meubles, peindre les murs, changer le sol).
func ouvrir_menu_deco() -> void:
	if not decorable or Etat.en_dialogue:
		return
	var menu := MenuListe.ouvrir(self, "Ma maison", [
		{"texte": "Placer les meubles"},
		{"texte": "Peindre les murs", "couleur": Decors.COULEURS_MURS[Etat.peinture["murs"]]["couleur"]},
		{"texte": "Changer le sol", "couleur": Decors.COULEURS_SOL[Etat.peinture["sol"]]["couleur"]},
		{"texte": "Fermer"}])
	menu.choisi.connect(_suite_menu_deco)


func _suite_menu_deco(i: int) -> void:
	await get_tree().create_timer(0.2).timeout   # (le menu finit de se fermer)
	if i == 0:
		ouvrir_decoration()
	elif i == 1:
		_menu_peinture("murs")
	elif i == 2:
		_menu_peinture("sol")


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
