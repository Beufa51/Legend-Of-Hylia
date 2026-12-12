extends Node
class_name EditeurDecor
# ÉDITEUR DE DÉCOR (mode développeur, touche F2 ; seulement quand on lance le jeu depuis Godot).
# Tu déplaces toi-même miroirs, statues, coqs, pots, cloches... (donjons) ET arbres, buissons, tonneaux, clôtures, fleurs... (village) avec la souris :
#   - clic sur un objet = le PRENDRE, clic sur une case vide = le POSER (l'écran se recharge tout de suite) ;
#   - au village, les objets sont de plusieurs cases (un arbre = 3x3) : un cadre montre leur emprise, un aperçu suit la souris,
#     vert = posable, rouge = refusé (déjà un objet, une porte, un habitant, ou ça boucherait un passage) ; les bâtiments ne se déplacent pas ici ;
#   - clic droit ou Échap = annuler la prise ; Suppr (sur un objet survolé) = le supprimer ;
#   - panneau de droite = ajouter un nouvel objet ; boutons du haut = annuler le dernier changement / revenir au plan d'origine.
# Les changements sont écrits dans `res://ajustements_decor.json` (un plan par écran) et relus au chargement de chaque salle.
# ATTENTION : seul le PLAN (les lettres) bouge. Les réglages donnés en coordonnées (chemin de runes, retour des sentinelles...)
# ne suivent pas : déplace plutôt les objets « libres ». Pour rendre les changements définitifs dans les générateurs
# (Outils/generer_*.py), demande à Claude de les intégrer, puis supprime le fichier json.

const FICHIER := "res://ajustements_decor.json"
const TUILE := 16

# Objets qu'on peut déplacer / poser (une lettre = une case dans le plan du donjon).
const OBJETS := {
	"M": "miroir /", "N": "miroir \\", "S": "statue chevalier", "O": "statue coq", "C": "coq chanteur",
	"I": "stèle à inscription", "V": "pot", "U": "pot sonore", "B": "brasero allumé", "L": "brasero à allumer",
	"l": "foyer", "X": "bloc", "P": "marque / bouton", "K": "cristal", "Q": "coffre", "J": "levier",
	"G": "plume dorée", "W": "fragment d'aile", "Y": "réceptacle", "1": "cloche 1", "2": "cloche 2",
	"3": "cloche 3", "4": "cloche 4", "5": "cloche 5", "^": "sentinelle haut", "v": "sentinelle bas",
	"<": "sentinelle gauche", ">": "sentinelle droite", "r": "départ du reflet", "a": "dalle du reflet",
}

# Objets du VILLAGE (écrans extérieurs) : lettre -> nom. L'emprise (largeur x hauteur en cases) vient de Exterieur.OBJETS_G.
# Les bâtiments (maisons, façades, stèles, girouette) ne sont pas dans la liste : leurs portes sont liées à des coordonnées.
const OBJETS_VILLAGE := {
	"A": "arbre vert", "a": "arbre roux", "P": "arbre fleuri", "b": "buisson", "B": "buisson à baies",
	"f": "tournesol", "g": "fleur rouge", "w": "marguerite", "o": "tonneau", "x": "caisse", "n": "panneau",
	"u": "souche", "r": "rocher", "<": "tas de rochers", ">": "souche à racines", "[": "tronc couché", "^": "fougères", "]": "champignons", "j": "bannière", "W": "puits", "E": "étal", "e": "clôture", "z": "poteau",
	"2": "étal de fruits", "3": "tonneau de pommes", "4": "caisse de légumes", "5": "panier d'œufs",
	"6": "bûches", "7": "bac à fleurs", "%": "banc", "8": "jarres", "9": "échelle", "0": "panier de linge",
	"c": "ronces", "y": "grosses ronces", "t": "mauvaises herbes", "v": "vieille brouette", "p": "panneau penché",
	"s": "épouvantail", "m": "boîte aux lettres", "l": "banc de jardin", "i": "tas de bois", "k": "arrosoir", "d": "foin rond",
}

# Objets qui ont une version pivotée (la touche R / le bouton « Tourner » les fait passer de l'une à l'autre).
const PIVOTS := {"e": "!", "!": "e"}

static var _cache = null              # contenu du json (vidé à chaque écriture)
static var _histo: Array = []         # changements précédents (pour « Annuler ») : {scene, nom, avant}
static var sans_rechargement := false  # test : écrire le fichier sans recharger la scène
static var reouvrir := false          # vrai = l'éditeur se rouvre après le rechargement de la salle

var monde: Node2D
var actif := false
var _main := ""                       # lettre tenue à la souris ("" = rien)
var _origine := Vector2i(-1, -1)      # case d'où l'objet a été pris (-1 = pris dans le panneau)
var _prise := Vector2i.ZERO           # case saisie, relative au coin haut-gauche de l'objet (on le pose comme on l'a tenu)
var _anciennes: Array = []            # cases que l'objet tenu occupait (elles redeviennent libres)
var _ancien_solide := false
var _reservees: Dictionary = {}       # cases occupées par un habitant, un animal, un coffre... (village)
var _apercu: Sprite2D                 # image de l'objet tenu (village)
var _derniere_case := Vector2i(-99, -99)
var _derniere_raison := ""
var _sol_sous := {}                   # copie de `sol_dessous` de l'écran (chemins cachés sous des objets)
var _sol_prise := ""                  # sol qui était sous l'objet tenu (rendu s'il repart d'où il vient)
var _mode_herbes := false             # vrai = on ajoute / retire des touffes d'herbe à couper
var _herbe_ajout := true              # pendant un glissé : on ajoute (vrai) ou on retire (faux)
var _herbe_glisse := false
var _bouton_herbes: Button
var _sel := {}                        # sélection : case -> "obj" (coin d'un objet) | "sol" (pavé / chemin) | "deco" (petit décor du sol)
var _deco_cases := {}                 # cases où le jeu sème un petit décor (brindille, pierre, fleur...) : on peut les supprimer
var _rect_actif := false              # vrai pendant qu'on trace un rectangle de sélection à la souris
var _rect_a := Vector2.ZERO           # coins du rectangle (coordonnées de l'écran du jeu, en pixels)
var _rect_b := Vector2.ZERO
var _appui_case := Vector2i(-99, -99) # case où le bouton gauche a été enfoncé
var _appui_pos := Vector2.ZERO
var _pris_a_l_appui := false          # l'objet tenu vient d'être pris par cet appui : le lâcher ailleurs le pose (glisser-déposer)
var _grp_glisse := false              # vrai pendant qu'on déplace la sélection en glissant
var _grp_delta := Vector2i.ZERO
var _grp_raison := ""
var _calque: Node2D                   # UNE seule surface où tout le surlignage est dessiné (au lieu d'un nœud par objet : bien plus léger)

var _plan: Array = []                 # plan modifiable de la salle (liste de textes)
var _salle: Ecran
var _surcouche: Node2D
var _etiquettes: Array = []
var _fantome: Label
var _cadre: ColorRect
var _ui: CanvasLayer
var _info: Label
var _palette: Control
var _appui_sur_ui := false            # le clic en cours a commencé sur la barre du haut ou la liste de droite
var _haut: Control   # barre du haut (boutons) : un clic dessus ne doit pas toucher le décor


static func creer(le_monde: Node2D) -> EditeurDecor:
	var e := EditeurDecor.new()
	e.monde = le_monde
	return e


# --- Lecture / écriture du fichier ------------------------------------------------------------

static func _lire() -> Dictionary:
	if _cache == null:
		_cache = {}
		if FileAccess.file_exists(FICHIER):
			var f := FileAccess.open(FICHIER, FileAccess.READ)
			var donnees = JSON.parse_string(f.get_as_text())
			if donnees is Dictionary:
				_cache = donnees
	return _cache


static func _ecrire(donnees: Dictionary) -> void:
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f == null:
		push_warning("Éditeur de décor : impossible d'écrire " + FICHIER)
		return
	f.store_string(JSON.stringify(donnees, "\t"))
	f.close()
	_cache = null


# Appelé par chaque écran quand il entre dans la scène : prend le plan ajusté s'il existe.
# `revele` : l'écran est dans son état « révélé » (autre plan, ex. le Parvis une fois la forêt écartée) : clé « Nom#revele ».
static func surcharger(ecran: Ecran, revele := false) -> void:
	if ecran.owner == null or ecran.owner.scene_file_path == "":
		return
	var fichier := ecran.owner.scene_file_path.get_file()
	var nom := String(ecran.name) + ("#revele" if revele else "")
	var donnees := _lire()
	var scene: Dictionary = donnees.get(fichier, {})
	var plan = scene.get(nom, null)
	if plan is Array and plan.size() == 14:
		var bon := true
		for ligne in plan:
			if not (ligne is String) or ligne.length() != 25:
				bon = false
		if bon:
			ecran.layout = PackedStringArray(plan)
	# Chemins / pavés cachés sous un objet, touffes d'herbe ajoutées ou retirées à la main.
	ecran.sol_dessous = {}
	var sols: Dictionary = donnees.get(fichier + "#sol", {}).get(nom, {})
	for k in sols:
		var m: PackedStringArray = String(k).split(",")
		if m.size() == 2:
			ecran.sol_dessous[Vector2i(int(m[0]), int(m[1]))] = String(sols[k])
	var herbes: Dictionary = donnees.get(fichier + "#herbes", {}).get(nom, {})
	ecran.herbes_plus = {}
	ecran.herbes_moins = {}
	for c in herbes.get("plus", []):
		ecran.herbes_plus[Vector2i(int(c[0]), int(c[1]))] = true
	for c in herbes.get("moins", []):
		ecran.herbes_moins[Vector2i(int(c[0]), int(c[1]))] = true
	if ecran is Interieur:   # décors d'une pièce déplacés par l'éditeur d'intérieur (editeur_interieur.gd)
		var decors = donnees.get(fichier + "#decors", {}).get(nom, null)
		if decors is Array:
			ecran.decors_fixes = PackedStringArray(decors)
		var miroirs = donnees.get(fichier + "#miroirs", {}).get(nom, null)
		if miroirs is Array:
			ecran.meubles_miroir = PackedStringArray(miroirs)
	ecran.deco_moins = {}
	for c in herbes.get("deco", []):
		ecran.deco_moins[Vector2i(int(c[0]), int(c[1]))] = true


# --- Activation ---------------------------------------------------------------------------------

func _ready() -> void:
	if reouvrir:
		reouvrir = false
		_activer.call_deferred()


func _dans_une_piece() -> bool:
	for e in monde.get_children():
		if e is Interieur and e.grille == monde.salle_actuelle:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2:
			if not actif and _dans_une_piece():
				return   # (dans une maison, c'est l'éditeur d'intérieur qui répond : editeur_interieur.gd)
			if actif:
				_desactiver()
			else:
				_activer()
			get_viewport().set_input_as_handled()
			return
		if actif and event.keycode == KEY_ESCAPE:
			_annuler_prise()
			_vider_selection()
			get_viewport().set_input_as_handled()
			return
		if actif and event.keycode == KEY_O:
			_basculer_palette()
			get_viewport().set_input_as_handled()
			return
		if actif and event.keycode == KEY_H and _est_village() and _bouton_herbes != null:
			_bouton_herbes.button_pressed = not _bouton_herbes.button_pressed
			_basculer_herbes()
			get_viewport().set_input_as_handled()
			return
		if actif and event.keycode == KEY_DELETE and not _mode_herbes:
			if _main != "":
				_supprimer_main()
			else:
				_supprimer_selection()
			return
		if actif and event.keycode == KEY_R and not _mode_herbes:
			_tourner()
			get_viewport().set_input_as_handled()
			return
		if actif and _main == "" and not _mode_herbes and _sel_objets() > 0:
			var d := Vector2i.ZERO
			match event.keycode:
				KEY_LEFT: d = Vector2i(-1, 0)
				KEY_RIGHT: d = Vector2i(1, 0)
				KEY_UP: d = Vector2i(0, -1)
				KEY_DOWN: d = Vector2i(0, 1)
			if d != Vector2i.ZERO:
				_deplacer_selection(d)
				get_viewport().set_input_as_handled()


# Les clics sont lus ici (avant l'interface) : un autre élément plein écran du jeu pouvait avaler le clic
# avant `_unhandled_input`. On ignore seulement les clics sur la barre du haut et la liste de droite.
#   - appui sur un objet = le prendre (le lâcher sur une autre case le pose : glisser-déposer ; ou clic = poser) ;
#   - appui sur le vide puis glisser = rectangle de sélection ; appui sur un objet sélectionné puis glisser = déplace toute la sélection.
func _input(event: InputEvent) -> void:
	if actif and _mode_herbes:
		_input_herbes(event)
		return
	if not actif:
		return
	if event is InputEventMouseMotion:
		if _rect_actif:
			_rect_b = _salle.get_local_mouse_position()
			_calque.queue_redraw()
		elif _grp_glisse:
			var d := _case_souris() - _appui_case
			if d != _grp_delta:
				_grp_delta = d
				_grp_raison = _refus_groupe(d) if d != Vector2i.ZERO else ""
				_calque.queue_redraw()
		return
	if not (event is InputEventMouseButton):
		return
	if event.pressed:
		_appui_sur_ui = false
		if _sur_ui(event.position):
			_appui_sur_ui = true
			return
	elif _appui_sur_ui:   # le relâchement d'un clic fait sur un bouton lui revient (sinon « pressed » n'est jamais émis)
		_appui_sur_ui = false
		return
	var vue := get_viewport()   # avant le clic : poser un objet recharge la scène et retire ce nœud de l'arbre
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		vue.set_input_as_handled()
		_annuler_prise()
		_vider_selection()
	elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		vue.set_input_as_handled()
		_appui(_case_souris(), event.position)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		vue.set_input_as_handled()
		_relache(_case_souris(), event.position)


func _appui(c: Vector2i, pos: Vector2) -> void:
	_appui_case = c
	_appui_pos = pos
	_pris_a_l_appui = false
	if not _dans_plan(c):
		return
	if _main != "":   # un objet est tenu : cet appui le pose
		_clic(c)
		return
	var coin := _coin_en(c)
	if coin.x >= 0 and _liste_objets().has(_lettre(coin)):
		if _sel.has(coin):   # on saisit la sélection : elle se déplace d'un bloc
			_grp_glisse = true
			_grp_delta = Vector2i.ZERO
			_grp_raison = ""
			return
		_vider_selection()
		_clic(c)
		_pris_a_l_appui = _main != ""
		return
	# le vide (ou un pavé, un petit décor, un bâtiment) : début d'un rectangle de sélection
	_rect_actif = true
	_rect_a = _salle.get_local_mouse_position()
	_rect_b = _rect_a
	_calque.queue_redraw()


func _relache(c: Vector2i, pos: Vector2) -> void:
	if _grp_glisse:
		_grp_glisse = false
		var d := _grp_delta
		_grp_delta = Vector2i.ZERO
		if d != Vector2i.ZERO:
			_deplacer_selection(d)
		else:
			_calque.queue_redraw()
		return
	if _rect_actif:
		_rect_actif = false
		if pos.distance_to(_appui_pos) < 5.0:   # simple clic : on sélectionne la case (pavé, petit décor) ou on désélectionne
			_vider_selection()
			_selectionner_case(_appui_case)
			if _sel.is_empty() and _dans_plan(_appui_case):
				var coin := _coin_en(_appui_case)
				if coin.x >= 0 and not _liste_objets().has(_lettre(coin)):
					Etat.annoncer("Un bâtiment ne se déplace pas ici : demande à Claude.")
		else:
			_selectionner_rectangle()
		_calque.queue_redraw()
		_texte_info()
		return
	if _pris_a_l_appui and _main != "" and c != _appui_case:   # glisser-déposer : on lâche l'objet sur une autre case
		_pris_a_l_appui = false
		_clic(c)


func _activer() -> void:
	_salle = null
	for e in monde.get_children():
		if (e is Room or e is Exterieur) and e.grille == monde.salle_actuelle:
			_salle = e
	if _salle == null:
		Etat.annoncer("Éditeur de décor : seulement dans une salle de donjon ou un écran du village (pas dans une maison).")
		return
	actif = true
	monde.joueur.set_physics_process(false)
	monde.joueur.velocity = Vector2.ZERO
	_plan = Array(_salle.layout)
	_reservees = _cases_reservees() if _est_village() else {}
	_sol_sous = _salle.sol_dessous.duplicate()
	_mode_herbes = false
	_sel = {}
	_deco_cases = _cases_deco_du_jeu() if _est_village() else {}
	_creer_interface()
	_rafraichir()


func _desactiver() -> void:
	actif = false
	_main = ""
	if _ui:
		_ui.queue_free()
		_ui = null
	if _surcouche:
		_surcouche.queue_free()
		_surcouche = null
	_etiquettes.clear()
	monde.joueur.set_physics_process(not monde.en_transition)


func _creer_interface() -> void:
	# Étiquettes (une lettre sur chaque objet déplaçable) : dans le monde, au-dessus de tout.
	_surcouche = Node2D.new()
	_surcouche.z_index = 200
	_salle.add_child(_surcouche)
	_calque = Calque.new()
	_calque.rappel = _dessiner
	_surcouche.add_child(_calque)
	_cadre = ColorRect.new()
	_cadre.size = Vector2(TUILE, TUILE)
	_surcouche.add_child(_cadre)
	_apercu = Sprite2D.new()
	_apercu.centered = false
	_apercu.modulate = Color(1, 1, 1, 0.75)
	_apercu.visible = false
	_surcouche.add_child(_apercu)
	_fantome = Label.new()
	_fantome.add_theme_font_size_override("font_size", 8)
	_fantome.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	_fantome.add_theme_color_override("font_outline_color", Color.BLACK)
	_fantome.add_theme_constant_override("outline_size", 3)
	_fantome.visible = false
	_surcouche.add_child(_fantome)
	# Panneau fixe (boutons en haut, liste d'objets à droite, aide en bas).
	_ui = CanvasLayer.new()
	_ui.layer = 11
	monde.add_child(_ui)
	var haut := PanelContainer.new()
	haut.position = Vector2(2, 1)
	_haut = haut
	_ui.add_child(haut)
	var ligne := HBoxContainer.new()
	haut.add_child(ligne)
	var boutons := [["Annuler", _annuler_dernier], ["Origine", _plan_origine], ["Suppr", _supprimer_selection], ["Tourner (R)", _tourner], ["Objets (O)", _basculer_palette], ["Quitter", _desactiver]]
	for b in boutons:
		var bouton := Button.new()
		bouton.text = b[0]
		bouton.add_theme_font_size_override("font_size", 7)
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.pressed.connect(b[1])
		ligne.add_child(bouton)
	_info = Label.new()   # une ligne d'aide en bas de l'écran : dit toujours quoi faire
	_info.position = Vector2(3, 211)
	_info.add_theme_font_size_override("font_size", 7)
	_info.add_theme_color_override("font_color", Color(1, 1, 0.8))
	_info.add_theme_color_override("font_outline_color", Color.BLACK)
	_info.add_theme_constant_override("outline_size", 3)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_info)
	var defil := ScrollContainer.new()
	defil.position = Vector2(300, 22)
	defil.custom_minimum_size = Vector2(96, 196)
	defil.size = Vector2(96, 196)
	_ui.add_child(defil)
	var liste := VBoxContainer.new()
	liste.custom_minimum_size = Vector2(88, 0)
	defil.add_child(liste)
	if _est_village():   # gros bouton vert en tête de la liste : ajouter / retirer des herbes à couper (raccourci H)
		var bh := Button.new()
		bh.text = "HERBES (H)"
		bh.toggle_mode = true
		bh.add_theme_font_size_override("font_size", 8)
		bh.modulate = Color(0.55, 1.0, 0.55)
		bh.focus_mode = Control.FOCUS_NONE
		bh.pressed.connect(_basculer_herbes)
		liste.add_child(bh)
		_bouton_herbes = bh
	for lettre in _liste_objets():
		var bouton := Button.new()
		bouton.text = "%s  %s" % [lettre, _liste_objets()[lettre]]
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.add_theme_font_size_override("font_size", 7)
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.pressed.connect(_prendre_du_panneau.bind(lettre))
		liste.add_child(bouton)
	_palette = defil
	defil.visible = false   # cachée par défaut : elle masquait le bord droit de l'écran (bouton « Objets » ou touche O)


func _basculer_palette() -> void:
	if _palette:
		_palette.visible = not _palette.visible


# Redessine les étiquettes d'après le plan courant.
func _rafraichir() -> void:
	_calque.queue_redraw()
	_texte_info()


# Dessine d'un seul coup (un seul nœud) : cadres des objets, lettres du donjon, sélection, rectangle, aperçu du déplacement de groupe.
func _dessiner(c: Node2D) -> void:
	var police := ThemeDB.fallback_font
	for y in _plan.size():
		for x in _plan[y].length():
			var l: String = _plan[y][x]
			if _est_village() and Exterieur.OBJETS_G.has(l):   # cadre de l'emprise : doré = déplaçable, gris = bâtiment (fixe)
				var e: Vector2i = Exterieur.OBJETS_G[l][1]
				if e.x * e.y > 1 or not OBJETS_VILLAGE.has(l):
					var couleur := Color(1, 0.85, 0.2, 0.9) if OBJETS_VILLAGE.has(l) else Color(0.6, 0.6, 0.6, 0.5)
					c.draw_rect(Rect2(x * TUILE + 0.5, y * TUILE + 0.5, e.x * TUILE - 1, e.y * TUILE - 1), couleur, false, 1.0)
			if not _est_village() and _liste_objets().has(l):   # donjon : la lettre de l'objet sur sa case
				var p := Vector2(x * TUILE + 3, y * TUILE + 9)
				c.draw_string_outline(police, p, l, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color.BLACK)
				c.draw_string(police, p, l, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	for case in _sel:   # sélection : bleu clair
		var genre: String = _sel[case]
		var taille := _emprise_de(_lettre(case)) if genre == "obj" else Vector2i.ONE
		var r := Rect2(case.x * TUILE, case.y * TUILE, taille.x * TUILE, taille.y * TUILE)
		c.draw_rect(r, Color(0.3, 0.8, 1, 0.3))
		c.draw_rect(r, Color(0.5, 0.9, 1, 1), false, 1.0)
	if _grp_glisse and _grp_delta != Vector2i.ZERO:   # aperçu du déplacement : vert = permis, rouge = refusé
		var couleur2 := Color(0.2, 1, 0.3, 0.4) if _grp_raison == "" else Color(1, 0.2, 0.2, 0.4)
		for case in _sel:
			if _sel[case] == "obj":
				var e2 := _emprise_de(_lettre(case))
				c.draw_rect(Rect2((case.x + _grp_delta.x) * TUILE, (case.y + _grp_delta.y) * TUILE, e2.x * TUILE, e2.y * TUILE), couleur2)
	if _rect_actif:
		var r2 := Rect2(_rect_a, _rect_b - _rect_a).abs()
		c.draw_rect(r2, Color(0.3, 0.8, 1, 0.15))
		c.draw_rect(r2, Color(0.5, 0.9, 1, 0.9), false, 1.0)


# Petit nœud qui délègue son dessin à une fonction de l'éditeur.
class Calque extends Node2D:
	var rappel: Callable

	func _draw() -> void:
		if rappel.is_valid():
			rappel.call(self)


func _texte_info() -> void:
	if _info == null:
		return
	if _mode_herbes:
		_info.text = "HERBES : clic = ajouter / retirer (glisse pour en faire plusieurs) · H = quitter ce mode"
	elif _main != "":
		_info.text = "« %s » : clic = poser · R = tourner · clic droit = annuler" % _liste_objets().get(_main, _main)
	elif not _sel.is_empty():
		_info.text = "%d sélectionné(s) : glisse = déplacer · flèches = décaler · Suppr = supprimer · Échap = désélectionner" % _sel.size()
	else:
		_info.text = "Clic = prendre un objet · glisse sur le vide = sélectionner une zone · Suppr · H = herbes"


func _process(_delta: float) -> void:
	if not actif or _salle == null:
		return
	var survol := _case_souris()
	_cadre.visible = _dans_plan(survol)
	if _mode_herbes:
		_apercu.visible = false
		_fantome.visible = false
		_cadre.position = Vector2(survol.x * TUILE, survol.y * TUILE)
		_cadre.size = Vector2(TUILE, TUILE)
		var ext := _salle as Exterieur
		if ext.a_herbe(survol):
			_cadre.color = Color(1, 0.5, 0.1, 0.4)    # orange : une touffe (un clic la retire)
		elif ext.peut_herbe(survol) and not _reservees.has(survol):
			_cadre.color = Color(0.2, 1, 0.3, 0.35)   # vert : on peut en ajouter une
		else:
			_cadre.color = Color(0.6, 0.6, 0.6, 0.3)
		return
	if _main == "":
		_apercu.visible = false
		var coin := _coin_en(survol)
		if coin.x >= 0:   # tout l'objet survolé s'éclaire
			var e := _emprise_de(_lettre(coin))
			_cadre.position = Vector2(coin.x * TUILE, coin.y * TUILE)
			_cadre.size = Vector2(e.x * TUILE, e.y * TUILE)
			_cadre.color = Color(1, 0.9, 0.2, 0.3) if _liste_objets().has(_lettre(coin)) else Color(0.7, 0.7, 0.7, 0.25)
		else:
			_cadre.position = Vector2(survol.x * TUILE, survol.y * TUILE)
			_cadre.size = Vector2(TUILE, TUILE)
			_cadre.color = Color(0.3, 0.8, 1, 0.25) if (_deco_cases.has(survol) or (_salle is Exterieur and (_salle as Exterieur).a_herbe(survol)) or _lettre(survol) == ";" or _lettre(survol) == ":") else Color(1, 1, 1, 0.08)
		_fantome.visible = false
	else:
		var coin := survol - _prise
		var e := _emprise_de(_main)
		_cadre.position = Vector2(coin.x * TUILE, coin.y * TUILE)
		_cadre.size = Vector2(e.x * TUILE, e.y * TUILE)
		if coin != _derniere_case:   # le calcul de refus (passages...) n'est refait que quand on change de case
			_derniere_case = coin
			_derniere_raison = _refus(coin)
		_cadre.color = Color(0.2, 1, 0.3, 0.35) if _derniere_raison == "" else Color(1, 0.2, 0.2, 0.4)
		_fantome.visible = true
		_fantome.text = _main
		_fantome.position = Vector2(coin.x * TUILE + 3, coin.y * TUILE - 1)
		_montrer_apercu(coin)


func _case_souris() -> Vector2i:
	var local := _salle.get_local_mouse_position()
	return Vector2i(floori(local.x / TUILE), floori(local.y / TUILE))


func _dans_plan(c: Vector2i) -> bool:
	return c.y >= 0 and c.y < _plan.size() and c.x >= 0 and c.x < _plan[c.y].length()


func _lettre(c: Vector2i) -> String:
	return _plan[c.y][c.x] if _dans_plan(c) else ""


func _poser_lettre(c: Vector2i, lettre: String) -> void:
	var ligne: String = _plan[c.y]
	_plan[c.y] = ligne.substr(0, c.x) + lettre + ligne.substr(c.x + 1)


func _est_village() -> bool:
	return _salle is Exterieur


func _liste_objets() -> Dictionary:
	return OBJETS_VILLAGE if _est_village() else OBJETS


# Nom du plan dans le fichier : « Parvis » ou, une fois la forêt écartée, « Parvis#revele ».
func _nom_plan() -> String:
	return String(_salle.name) + ("#revele" if _salle.revele_actif else "")


# Largeur x hauteur (en cases) d'un objet : 1x1 dans les donjons, celle de Exterieur.OBJETS_G au village.
func _emprise_de(lettre: String) -> Vector2i:
	if _est_village() and Exterieur.OBJETS_G.has(lettre):
		return Exterieur.OBJETS_G[lettre][1]
	return Vector2i.ONE


func _cases_de(coin: Vector2i, lettre: String) -> Array:
	var cases: Array = []
	var e := _emprise_de(lettre)
	for dx in e.x:
		for dy in e.y:
			cases.append(coin + Vector2i(dx, dy))
	return cases


# Le coin haut-gauche de l'objet dont l'emprise contient la case `c` ((-1,-1) = aucun). Au village, le dernier trouvé gagne (il est dessiné au-dessus).
func _coin_en(c: Vector2i) -> Vector2i:
	if not _dans_plan(c):
		return Vector2i(-1, -1)
	if not _est_village():
		return c if OBJETS.has(_lettre(c)) else Vector2i(-1, -1)
	var trouve := Vector2i(-1, -1)
	for y in range(0, c.y + 1):
		for x in range(0, c.x + 1):
			var l: String = _plan[y][x]
			if Exterieur.OBJETS_G.has(l):
				var e: Vector2i = Exterieur.OBJETS_G[l][1]
				if c.x < x + e.x and c.y < y + e.y:
					trouve = Vector2i(x, y)
	return trouve


func _clic(c: Vector2i) -> void:
	if not _dans_plan(c):
		return
	if _main == "":
		var coin := _coin_en(c)
		if coin.x >= 0 and _liste_objets().has(_lettre(coin)):
			_main = _lettre(coin)
			_origine = coin
			_prise = c - coin
			_anciennes = _cases_de(coin, _main)
			_ancien_solide = _est_village() and Exterieur.OBJETS_G[_main][2]
			_derniere_case = Vector2i(-99, -99)
			_sol_prise = _sol_sous.get(coin, "")   # le chemin caché sous l'objet réapparaît
			_sol_sous.erase(coin)
			_poser_lettre(coin, _sol_prise if _sol_prise != "" else ".")
			_montrer_original(false)
			_rafraichir()
		elif coin.x >= 0:
			Etat.annoncer("Un bâtiment ne se déplace pas ici : demande à Claude.")
		elif _lettre(c) != ".":
			Etat.annoncer("Cet élément (mur, porte, chemin, eau...) ne se déplace pas ici.")
	else:
		var coin := c - _prise
		var raison := _refus(coin)
		if raison == "":
			var dessous := _lettre(coin)
			if dessous == ":" or dessous == ";":
				_sol_sous[coin] = dessous   # l'objet se pose SUR le chemin sans l'effacer
			_poser_lettre(coin, _main)
			_sol_prise = ""
			_main = ""
			_enregistrer_et_recharger()
		else:
			Etat.annoncer(raison)


# Pourquoi l'objet tenu ne peut pas être posé avec son coin en `coin` ("" = c'est permis).
func _refus(coin: Vector2i) -> String:
	if not _est_village():
		return "" if _lettre(coin) == "." else "Case occupée : choisis une case vide."
	var e := _salle as Exterieur
	for c in _cases_de(coin, _main):
		if not _dans_plan(c):
			return "Ça dépasse de l'écran."
		var l := _lettre(c)
		if l != "." and l != ":" and l != ";":   # herbe, chemin et pavé sont libres : tout le reste est un objet, de l'eau...
			return "Case occupée : choisis une case vide."
		if not _anciennes.has(c) and (e._solides.has(c) or e._couvertes.has(c)):
			return "Il y a déjà un objet ici (arbre, clôture, relief...)."
		if _reservees.has(c):
			return "Un habitant, un animal ou un coffre se trouve ici."
		if e._cases_portes.has(c):
			return "Ne bouche pas une porte."
	if coin != _origine and _coupe_un_passage(coin):
		return "Ça boucherait un passage (sortie, porte, habitant ou coffre)."
	return ""


# Au village : poser un objet solide ne doit ni fermer une sortie ni couper l'écran en deux (portes, habitants, coffres).
# On compare à l'écran SANS l'objet tenu : on refuse seulement si la pose empire les choses.
func _coupe_un_passage(coin: Vector2i) -> bool:
	if not Exterieur.OBJETS_G[_main][2]:
		return false
	var e := _salle as Exterieur
	var avant: Dictionary = e._solides.duplicate()
	if _ancien_solide:
		for c in _anciennes:
			avant.erase(c)
	var apres: Dictionary = avant.duplicate()
	for c in _cases_de(coin, _main):
		apres[c] = true
	return _passages_bouches(avant, apres)


# Vrai si le passage de `avant` à `apres` (cases solides) ferme une sortie entière ou sépare des points à garder atteignables.
func _passages_bouches(avant: Dictionary, apres: Dictionary) -> bool:
	# Une sortie (suite de cases libres au bord de l'écran) ne doit pas être entièrement bouchée.
	var vraies: Array = _sorties(avant).filter(func(so): return so.has(Vector2i(_plan[0].length() / 2, so[0].y)) or so.has(Vector2i(so[0].x, _plan.size() / 2)))   # seules les sorties standard (colonne 12 en haut/bas, rangée 7 à gauche/droite) comptent : une trouée dans la forêt n'est pas une sortie
	for sortie in vraies:
		var libre := false
		for c in sortie:
			if not apres.has(c):
				libre = true
		if not libre:
			return true
	# Les points à garder atteignables (restés libres) ne doivent pas être séparés en plus de zones qu'avant.
	var points: Array = []
	var bord_utile := {}
	for so in vraies:
		for c in so:
			bord_utile[c] = true
	for p in _points_cles():
		if _dans_plan(p) and not apres.has(p) and (bord_utile.has(p) or not _sur_le_bord(p)):
			points.append(p)
	return _zones(apres, points) > _zones(avant, points)


func _sur_le_bord(c: Vector2i) -> bool:
	return c.x == 0 or c.y == 0 or c.x == _plan[0].length() - 1 or c.y == _plan.size() - 1


# Les sorties de l'écran : suites de cases libres le long de chaque bord.
func _sorties(solides: Dictionary) -> Array:
	var l: int = _plan[0].length()
	var h := _plan.size()
	var cotes: Array = []
	var haut: Array = []
	var bas: Array = []
	for x in l:
		haut.append(Vector2i(x, 0))
		bas.append(Vector2i(x, h - 1))
	var gauche: Array = []
	var droite: Array = []
	for y in h:
		gauche.append(Vector2i(0, y))
		droite.append(Vector2i(l - 1, y))
	cotes = [haut, bas, gauche, droite]
	var sorties: Array = []
	for cote in cotes:
		var courante: Array = []
		for c in cote:
			if solides.has(c):
				if not courante.is_empty():
					sorties.append(courante)
				courante = []
			else:
				courante.append(c)
		if not courante.is_empty():
			sorties.append(courante)
	return sorties


# Les cases qui doivent rester atteignables : bord de l'écran (sorties), portes, habitants, coffres, rochers-passages.
func _points_cles() -> Array:
	var points: Array = []
	for x in _plan[0].length():
		points.append(Vector2i(x, 0))
		points.append(Vector2i(x, _plan.size() - 1))
	for y in _plan.size():
		points.append(Vector2i(0, y))
		points.append(Vector2i(_plan[0].length() - 1, y))
	for c in (_salle as Exterieur)._cases_portes:
		points.append(c)
	for c in _reservees:
		points.append(c)
	return points


# Nombre de zones séparées parmi ces points (la marche est possible sur toute case qui n'est pas solide).
func _zones(solides: Dictionary, points: Array) -> int:
	var vus := {}
	var zones := 0
	for p in points:
		if solides.has(p) or vus.has(p):
			continue
		zones += 1
		var pile: Array = [p]
		vus[p] = true
		while not pile.is_empty():
			var c: Vector2i = pile.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if _dans_plan(n) and not vus.has(n) and not solides.has(n):
					vus[n] = true
					pile.append(n)
	return zones


# Cases occupées par ce qui n'est pas dans le plan : habitants, animaux, pots, coffres, trouvailles, monstres...
func _cases_reservees() -> Dictionary:
	var r := {}
	var e := _salle as Exterieur
	_reserver(r, e.pnjs, 1, 2, "|")
	_reserver(r, e.animaux, 1, 2)
	_reserver(r, e.pots_village, 0, 1)
	_reserver(r, e.coffres, 0, 1, "|")
	_reserver(r, e.secrets, 0, 1, "|")
	_reserver(r, e.secrets, 2, 3, "|")
	_reserver(r, e.trouvailles, 0, 1, "|")
	_reserver(r, e.ennemis, 1, 2)
	return r


func _reserver(r: Dictionary, lignes: PackedStringArray, ix: int, iy: int, coupe := "") -> void:
	for ligne in lignes:
		var texte: String = ligne.split(coupe)[0] if coupe != "" else ligne
		var m := texte.split(" ", false)
		if m.size() > maxi(ix, iy) and m[ix].is_valid_int() and m[iy].is_valid_int() and int(m[ix]) >= 0:
			r[Vector2i(int(m[ix]), int(m[iy]))] = true


# Au village, l'objet saisi disparaît de sa place d'origine tant qu'on le tient (et revient si on annule).
func _montrer_original(visible: bool) -> void:
	if _est_village() and _origine.x >= 0:
		var image = (_salle as Exterieur)._objets.get(_origine, null)
		if image != null and is_instance_valid(image):
			image.visible = visible


# L'image de l'objet tenu, posée comme le jeu la poserait (centrée sur l'emprise, alignée en bas).
func _montrer_apercu(coin: Vector2i) -> void:
	if not _est_village() or not Exterieur.OBJETS_G.has(_main):
		_apercu.visible = false
		return
	var def: Array = Exterieur.OBJETS_G[_main]
	var tex: Texture2D = _salle._image(def[0])
	if tex == null:
		_apercu.visible = false
		return
	var e: Vector2i = def[1]
	_apercu.texture = tex
	var taille := Vector2(tex.get_size())
	_apercu.position = (Vector2((coin.x + e.x / 2.0) * TUILE, (coin.y + e.y) * TUILE) - Vector2(taille.x / 2.0, taille.y)).round()
	_apercu.visible = true


func _prendre_du_panneau(lettre: String) -> void:
	if _mode_herbes:
		_mode_herbes = false
		_bouton_herbes.button_pressed = false
	_annuler_prise()
	if _palette:
		_palette.visible = false   # l'objet choisi est en main : on libère le bord droit de l'écran
	_main = lettre
	_origine = Vector2i(-1, -1)
	_prise = Vector2i.ZERO
	_anciennes = []
	_ancien_solide = false
	_derniere_case = Vector2i(-99, -99)
	_texte_info()


func _annuler_prise() -> void:
	if _main != "" and _origine.x >= 0:
		_poser_lettre(_origine, _main)   # l'objet repart d'où il venait
		if _sol_prise != "":
			_sol_sous[_origine] = _sol_prise
		_sol_prise = ""
	_montrer_original(true)
	_main = ""
	_anciennes = []
	if actif:
		_apercu.visible = false
		_rafraichir()


# --- Sélection, suppression, déplacement de groupe, rotation -----------------------------------

func _vider_selection() -> void:
	if not _sel.is_empty():
		_sel = {}
		if _calque:
			_calque.queue_redraw()
		_texte_info()


func _sel_objets() -> int:
	var n := 0
	for case in _sel:
		if _sel[case] == "obj":
			n += 1
	return n


# Sélectionne ce qu'il y a sur une case : un objet, un pavé / chemin, ou un petit décor du sol (brindille, pierre...).
func _selectionner_case(c: Vector2i) -> void:
	if not _dans_plan(c):
		return
	var coin := _coin_en(c)
	if coin.x >= 0 and _liste_objets().has(_lettre(coin)):
		_sel[coin] = "obj"
	elif _lettre(c) == ";" or _lettre(c) == ":":
		_sel[c] = "sol"
	elif _deco_cases.has(c):
		_sel[c] = "deco"
	elif _salle is Exterieur and (_salle as Exterieur).a_herbe(c):
		_sel[c] = "herbe"


# Rectangle : objets touchés, pavés et petits décors dedans (les chemins de terre ne sont PAS pris : on ne les efface qu'à l'unité).
func _selectionner_rectangle() -> void:
	var r := Rect2(_rect_a, _rect_b - _rect_a).abs()
	var x0 := floori(r.position.x / TUILE)
	var y0 := floori(r.position.y / TUILE)
	var x1 := floori(r.end.x / TUILE)
	var y1 := floori(r.end.y / TUILE)
	_sel = {}
	for y in range(maxi(y0, 0), mini(y1, _plan.size() - 1) + 1):
		for x in range(maxi(x0, 0), mini(x1, _plan[y].length() - 1) + 1):
			var c := Vector2i(x, y)
			var coin := _coin_en(c)
			if coin.x >= 0 and _liste_objets().has(_lettre(coin)):
				_sel[coin] = "obj"
			elif _lettre(c) == ";":
				_sel[c] = "sol"
			elif _deco_cases.has(c):
				_sel[c] = "deco"
			elif _salle is Exterieur and (_salle as Exterieur).a_herbe(c):
				_sel[c] = "herbe"


# Suppr pendant qu'on tient un objet : il est supprimé pour de bon (sa case d'origine est déjà vide dans le plan).
func _supprimer_main() -> void:
	var venait_du_plan := _origine.x >= 0
	if venait_du_plan:
		_sol_sous.erase(_origine)
	_sol_prise = ""
	_main = ""
	_anciennes = []
	_apercu.visible = false
	_montrer_original(false)
	if venait_du_plan:
		_enregistrer_et_recharger()
	else:
		_rafraichir()


# Suppr : la sélection, sinon ce qui est sous la souris.
func _supprimer_selection() -> void:
	if _main != "" or _mode_herbes:
		return
	if _sel.is_empty():
		_selectionner_case(_case_souris())
	if _sel.is_empty():
		return
	var deco := false
	for case in _sel:
		match _sel[case]:
			"obj":
				var sol: String = _sol_sous.get(case, "")
				_sol_sous.erase(case)
				_poser_lettre(case, sol if sol != "" else ".")
			"sol":
				_poser_lettre(case, ".")
			"deco":
				_salle.deco_moins[case] = true
				deco = true
			"herbe":
				(_salle as Exterieur).retirer_herbe(case)
				deco = true
	_sel = {}
	if deco:
		_ecrire_herbes()
	_enregistrer_et_recharger()


func _supprimer(c: Vector2i) -> void:   # (gardé pour les tests : supprime ce qu'il y a sur la case)
	_sel = {}
	_selectionner_case(c)
	_supprimer_selection()


# Pourquoi la sélection ne peut pas être décalée de `d` cases ("" = c'est permis).
func _refus_groupe(d: Vector2i) -> String:
	var anciennes := {}
	for case in _sel:
		if _sel[case] == "obj":
			for c in _cases_de(case, _lettre(case)):
				anciennes[c] = true
	var nouvelles := {}
	for case in _sel:
		if _sel[case] != "obj":
			continue
		var l := _lettre(case)
		for c in _cases_de(case + d, l):
			if not _dans_plan(c):
				return "Ça dépasse de l'écran."
			nouvelles[c] = true
			if anciennes.has(c):
				continue
			var m := _lettre(c)
			if m != "." and (not _est_village() or (m != ":" and m != ";")):
				return "Case occupée."
			if _est_village():
				var e := _salle as Exterieur
				if e._solides.has(c) or e._couvertes.has(c):
					return "Il y a déjà un objet ici."
				if _reservees.has(c):
					return "Un habitant, un animal ou un coffre se trouve ici."
				if e._cases_portes.has(c):
					return "Ne bouche pas une porte."
	if _est_village():
		var e2 := _salle as Exterieur
		var avant: Dictionary = e2._solides.duplicate()
		var apres: Dictionary
		for case in _sel:
			if _sel[case] == "obj" and Exterieur.OBJETS_G[_lettre(case)][2]:
				for c in _cases_de(case, _lettre(case)):
					avant.erase(c)
		apres = avant.duplicate()
		for case in _sel:
			if _sel[case] == "obj" and Exterieur.OBJETS_G[_lettre(case)][2]:
				for c in _cases_de(case + d, _lettre(case)):
					apres[c] = true
		if _passages_bouches(avant, apres):
			return "Ça boucherait un passage (sortie, porte, habitant ou coffre)."
	return ""


func _deplacer_selection(d: Vector2i) -> void:
	var raison := _refus_groupe(d)
	if raison != "":
		Etat.annoncer(raison)
		_calque.queue_redraw()
		return
	var objets := {}
	for case in _sel:
		if _sel[case] == "obj":
			objets[case] = _lettre(case)
	for case in objets:   # d'abord on retire tout (les cases d'arrivée peuvent être d'anciennes cases)
		var sol: String = _sol_sous.get(case, "")
		_sol_sous.erase(case)
		_poser_lettre(case, sol if sol != "" else ".")
	for case in objets:
		var n: Vector2i = case + d
		var dessous := _lettre(n)
		if dessous == ":" or dessous == ";":
			_sol_sous[n] = dessous
		_poser_lettre(n, objets[case])
	_sel = {}
	_enregistrer_et_recharger()


# R : fait pivoter l'objet tenu, ou celui sous la souris (clôture <-> clôture verticale).
func _tourner() -> void:
	if _mode_herbes:
		return
	if _main != "":
		if not PIVOTS.has(_main):
			Etat.annoncer("Cet objet ne pivote pas.")
			return
		_main = PIVOTS[_main]
		var e := _emprise_de(_main)
		_prise = Vector2i(mini(_prise.x, e.x - 1), mini(_prise.y, e.y - 1))
		_derniere_case = Vector2i(-99, -99)
		_texte_info()
		return
	var coin := _coin_en(_case_souris())
	if coin.x < 0 or not PIVOTS.has(_lettre(coin)):
		Etat.annoncer("Mets la souris sur une clôture, puis R.")
		return
	var l := _lettre(coin)
	_main = l
	_origine = Vector2i(-1, -1)
	_anciennes = _cases_de(coin, l)
	_ancien_solide = true
	_poser_lettre(coin, ".")
	_main = PIVOTS[l]
	var raison := _refus(coin)
	if raison == "":
		_poser_lettre(coin, _main)
		_main = ""
		_anciennes = []
		_enregistrer_et_recharger()
	else:
		_poser_lettre(coin, l)
		_main = ""
		_anciennes = []
		Etat.annoncer("Pas la place pour la faire pivoter : " + raison)


# Cases où le jeu sème un petit décor du sol (calcul identique à celui de l'écran).
func _cases_deco_du_jeu() -> Dictionary:
	var r := {}
	var e := _salle as Exterieur
	var interdites := e._cases_des_champs()
	for y in _plan.size():
		for x in _plan[y].length():
			if e._touffe_ici(x, y) or e._deco_ici(x, y, interdites) != "":
				r[Vector2i(x, y)] = true
	return r


# --- Enregistrement ----------------------------------------------------------------------------

func _cle_scene() -> String:
	return monde.scene_file_path.get_file()


func _sols_en_texte() -> Dictionary:
	var d := {}
	for c in _sol_sous:
		d["%d,%d" % [c.x, c.y]] = _sol_sous[c]
	return d


func _enregistrer_et_recharger() -> void:
	var donnees := _lire().duplicate(true)
	var scene: Dictionary = donnees.get(_cle_scene(), {})
	var sols: Dictionary = donnees.get(_cle_scene() + "#sol", {})
	_histo.append({"scene": _cle_scene(), "nom": _nom_plan(), "avant": scene.get(_nom_plan(), null), "sol_avant": sols.get(_nom_plan(), null)})
	scene[_nom_plan()] = _plan.duplicate()
	donnees[_cle_scene()] = scene
	var texte := _sols_en_texte()
	if texte.is_empty():
		sols.erase(_nom_plan())
	else:
		sols[_nom_plan()] = texte
	donnees[_cle_scene() + "#sol"] = sols
	_ecrire(donnees)
	_recharger()


func _annuler_dernier() -> void:
	if _histo.is_empty():
		Etat.annoncer("Rien à annuler.")
		return
	var h: Dictionary = _histo.pop_back()
	_restaurer(h["scene"], h["nom"], h["avant"], h["sol_avant"])


# « Origine » : retire TOUS les ajustements de l'écran (objets, chemins cachés, herbes ajoutées ou retirées).
func _plan_origine() -> void:
	_restaurer(_cle_scene(), _nom_plan(), null, null, true)


func _restaurer(cle_scene: String, nom: String, plan, sol, herbes_aussi := false) -> void:
	var donnees := _lire().duplicate(true)
	var scene: Dictionary = donnees.get(cle_scene, {})
	if plan == null:
		scene.erase(nom)
	else:
		scene[nom] = plan
	donnees[cle_scene] = scene
	var sols: Dictionary = donnees.get(cle_scene + "#sol", {})
	if sol == null:
		sols.erase(nom)
	else:
		sols[nom] = sol
	donnees[cle_scene + "#sol"] = sols
	if herbes_aussi:
		var h: Dictionary = donnees.get(cle_scene + "#herbes", {})
		h.erase(nom)
		donnees[cle_scene + "#herbes"] = h
	_ecrire(donnees)
	_recharger()


# --- Herbes à couper --------------------------------------------------------------------------

func _basculer_herbes() -> void:
	_mode_herbes = _bouton_herbes.button_pressed
	_annuler_prise()
	_herbe_glisse = false
	_texte_info()


# Vrai si `pos` est sur un bouton de la barre du haut (seulement eux : le reste de la barre laisse passer les clics) ou sur la liste d'objets visible.
func _sur_ui(pos: Vector2) -> bool:
	if _palette and _palette.visible and _palette.get_global_rect().has_point(pos):
		return true
	if _haut:
		for b in _haut.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
				return true
	return false


func _input_herbes(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if _sur_ui(event.position):
				return
			var c := _case_souris()
			if not _dans_plan(c):
				return
			get_viewport().set_input_as_handled()
			_herbe_glisse = true
			_herbe_ajout = not (_salle as Exterieur).a_herbe(c)   # clic sur une touffe = on retire (et on peut glisser pour en retirer d'autres)
			if not _toucher_herbe(c):
				Etat.annoncer("Pas d'herbe possible ici (chemin, objet, clôture, habitant...).")
		elif event.button_index == MOUSE_BUTTON_LEFT and _herbe_glisse:
			_herbe_glisse = false
			_ecrire_herbes()
	elif event is InputEventMouseMotion and _herbe_glisse:
		_toucher_herbe(_case_souris())


func _toucher_herbe(c: Vector2i) -> bool:
	if not _dans_plan(c):
		return false
	var e := _salle as Exterieur
	if _herbe_ajout:
		return not _reservees.has(c) and e.ajouter_herbe(c)
	return e.retirer_herbe(c)


func _ecrire_herbes() -> void:
	var donnees := _lire().duplicate(true)
	var cle := _cle_scene() + "#herbes"
	var tous: Dictionary = donnees.get(cle, {})
	var plus: Array = []
	var moins: Array = []
	for c in _salle.herbes_plus:
		plus.append([c.x, c.y])
	for c in _salle.herbes_moins:
		moins.append([c.x, c.y])
	var deco: Array = []
	for c in _salle.deco_moins:
		deco.append([c.x, c.y])
	if plus.is_empty() and moins.is_empty() and deco.is_empty():
		tous.erase(_nom_plan())
	else:
		tous[_nom_plan()] = {"plus": plus, "moins": moins, "deco": deco}
	donnees[cle] = tous
	_ecrire(donnees)


# Recharge la scène (le héros reste où il est, la partie est gardée) et rouvre l'éditeur.
func _recharger() -> void:
	if sans_rechargement:
		return
	reouvrir = true
	Etat.memoriser_position(monde.joueur.position)
	monde.get_tree().reload_current_scene()
