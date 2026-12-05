extends Node2D
class_name Decoration
# MODE DÉCORATION de la maison achetée : ouvert par un coup d'épée sur la malle (malle_deco.gd), créé dans l'intérieur.
# Le même mode sert DEHORS, dans le jardin de la propriété (clôtures, haies, portillons, massifs) : on l'ouvre en frappant la brouette.
# Seuls les décors de l'écran comptent (`_hote.decor_ici(i)` : meubles dans la maison, décors de jardin dehors).
# La MALLE s'ouvre en GRILLE D'IMAGES (GrilleDecors) : on y choisit le meuble, il est alors dans la main, prêt à poser.
# Clôtures et haies se posent EN SÉRIE : une fois un morceau posé, le suivant est déjà en main.
# Le héros est figé ; un curseur doré se promène sur les cases de la pièce.
#   Flèches / stick : déplacer le curseur      Espace / J / A : prendre le meuble sous le curseur, ou poser celui qu'on tient ; rappuyer aussitôt sur le meuble posé = le VALIDER (on termine)
#   Maj / K : ouvrir la malle (le meuble tenu y retourne)      R : TOURNER le meuble tenu ou survolé (dans tous les sens)
#   Suppr / X : ranger dans la malle (celui qu'on tient, ou celui sous le curseur)      Échap : fini
# MANETTE : stick / croix = curseur ; A = prendre / poser ; Y = malle ; RB ou X = tourner à droite ; LB = tourner à gauche ;
#   B = ranger (le meuble tenu ou survolé ; main vide et rien sous le curseur : on quitte) ; Start = fini.
# Les PETITS OBJETS (vase, lanterne, pot de fleurs...) se posent aussi SUR une table : amène le curseur sur le plateau.
# Souris / doigt : toucher une case = y aller + prendre/poser ; boutons « Malle », « Tourner », « Fini » en bas ; clic droit = tourner.
# Un meuble se pose sur le sol libre, jamais sur la porte, le joueur, un habitant ni une « case vitale » (voir interieur.gd::peut_poser).

const SON_POSER := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Accept.wav"
const SON_PRENDRE := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Move2.wav"
const SON_NON := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Cancel.wav"
const OR := Color(0.98, 0.84, 0.4)
const RAYONS_MALLE := [["Tout", "*"], ["Meubles", "meuble"], ["Plantes", "plante"], ["Murs", "mural"], ["Tapis", "tapis"], ["Jardin", "jardin"]]
const DELAI_1 := 0.28   # secondes avant que le curseur se répète quand on garde la flèche enfoncée
const DELAI_2 := 0.09

var _hote   # l'écran décoré : Interieur (la maison) ou Exterieur (le jardin de la propriété) ; mêmes méthodes (peut_poser, decor_en, decor_ici, poser_decors...)
var _curseur := Vector2i(12, 7)
var _main := -1                    # décor tenu (index dans Etat.decors), -1 = main vide
var _origine := Vector2i(-1, -1)   # d'où vient le meuble tenu (pour l'y remettre si on quitte)
var _fantome: Sprite2D
var _repete := 0.0
var _direction_tenue := Vector2i.ZERO
var _ui: CanvasLayer
var _barre: Panel
var _info: Label
var _aide: Label                   # le bandeau d'aide du haut (change selon qu'on joue au clavier ou à la manette)
var _pad := false                  # la dernière touche venait d'une manette
var _icone_main: TextureRect
var _grille: GrilleDecors
var _note := ""                    # petit message temporaire (« les objets posés dessus sont rangés »)
var _fini := false
var _derniere_pose := -1           # le dernier meuble posé (rappuyer dessus aussitôt = VALIDER et terminer)
var _t_pose := 0


static func creer(hote) -> Decoration:
	var d := Decoration.new()
	d._hote = hote
	return d


func _ready() -> void:
	z_index = 20
	Etat.en_dialogue = true
	Etat.en_menu = true
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur:
		joueur.set_physics_process(false)
		joueur.sprite.play("repos_" + joueur.direction)
		_curseur = Vector2i(((joueur.global_position - _hote.position) / Ecran.TUILE).floor()) + Vector2i(0, -1)
	_fantome = Sprite2D.new()
	_fantome.centered = false
	_fantome.visible = false
	add_child(_fantome)
	_creer_ui()
	_jouer(SON_PRENDRE)
	_maj_barre()
	if _en_malle() > 0:   # un décor attend dans la malle : on l'ouvre tout de suite (la grille d'images)
		_ouvrir_malle.call_deferred()


# --- Interface (bandeau d'aide en haut, barre « main + boutons » en bas) ---------------------------------

# Le texte d'aide du haut : les touches du clavier, ou celles de la manette si c'est elle qu'on vient d'utiliser.
func _maj_aide() -> void:
	if _aide == null:
		return
	var peut_tourner: bool = _hote is Interieur
	if _pad:
		_aide.text = "Stick : bouger   A : prendre / poser   Y : %s%s\nB : ranger (ou quitter)   Start : fini" % [_hote.rangement(), ("   LB / RB : tourner" if peut_tourner else "")]
	else:
		_aide.text = "Flèches : bouger   Espace : prendre / poser   Maj : %s%s\nSuppr : ranger   Échap : fini" % [_hote.rangement(), ("   R : tourner" if peut_tourner else "")]


func _creer_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	var haut := Panel.new()
	haut.position = Vector2(4, 4)
	haut.size = Vector2(392, 29)
	haut.add_theme_stylebox_override("panel", _style())
	_ui.add_child(haut)
	var peut_tourner: bool = _hote is Interieur
	_aide = _label(Vector2(6, 1), Vector2(380, 26), 8, Color.WHITE)
	haut.add_child(_aide)
	_maj_aide()
	_barre = Panel.new()
	_barre.add_theme_stylebox_override("panel", _style())
	_barre.size = Vector2(392, 28)
	_barre.position = Vector2(4, 224 - 4 - 28)
	_ui.add_child(_barre)
	_icone_main = TextureRect.new()
	_icone_main.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone_main.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone_main.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icone_main.position = Vector2(5, 3)
	_icone_main.size = Vector2(22, 22)
	_icone_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barre.add_child(_icone_main)
	_info = _label(Vector2(32, 2), Vector2(200, 24), 8, OR)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_barre.add_child(_info)
	var x := 392.0 - 3.0
	var boutons := [["Fini", _fermer], ["Tourner", _tourner], ["Malle", _ouvrir_malle]]
	for b in boutons:
		if b[0] == "Tourner" and not peut_tourner:
			continue
		var largeur := 48.0
		x -= largeur + 3.0
		var bouton := Panel.new()
		bouton.position = Vector2(x, 5)
		bouton.size = Vector2(largeur, 18)
		var st := _style()
		st.bg_color = Color(0.2, 0.2, 0.36, 0.95)
		bouton.add_theme_stylebox_override("panel", st)
		var action: Callable = b[1]
		bouton.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not _fini: action.call())
		_barre.add_child(bouton)
		var texte := _label(Vector2(0, 0), Vector2(largeur, 18), 8, Color.WHITE)
		texte.text = b[0]
		texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bouton.add_child(texte)
	_maj_barre()


func _style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.16, 0.9)
	style.set_border_width_all(1)
	style.border_color = OR
	style.set_corner_radius_all(3)
	return style


func _label(pos: Vector2, taille: Vector2, police: int, couleur: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = taille
	l.add_theme_font_size_override("font_size", police)
	l.add_theme_color_override("font_color", couleur)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# Combien de décors de cet écran attendent dans la malle ?
func _en_malle() -> int:
	var n := 0
	for i in Etat.decors.size():
		if _hote.decor_ici(i) and Etat.decors[i]["x"] < 0 and i != _main:
			n += 1
	return n


func _en_reserve(id: String) -> int:
	var n := 0
	for i in Etat.decors.size():
		if _hote.decor_ici(i) and Etat.decors[i]["id"] == id and Etat.decors[i]["x"] < 0 and i != _main:
			n += 1
	return n


func _maj_barre() -> void:
	var tenu: String = Etat.decors[_main]["id"] if _main >= 0 else ""
	_icone_main.texture = _hote._image(Decors.CATALOGUE[tenu]["image"]) if _main >= 0 else null
	if _note != "":
		_info.text = _note
	elif _main >= 0:
		_info.text = "En main : %s" % Decors.CATALOGUE[tenu]["nom"].replace(" (x5)", "")
	elif _en_malle() > 0:
		_info.text = "Main vide. Sur un meuble : A le déplace, B le range. Malle : Y (%d dedans)." % _en_malle() if _pad else "Main vide. Sur un meuble : Espace le déplace, Suppr le range. Malle : Maj (%d dedans)." % _en_malle()
	else:
		_info.text = "Rien dans la malle. Romane et Valentine vendent des meubles sur la place !"


# --- La malle : une grille d'images --------------------------------------------------------------------

func _entrees_malle() -> Array:
	var ordre: Array = []
	for i in Etat.decors.size():
		if _hote.decor_ici(i) and Etat.decors[i]["x"] < 0 and i != _main and not Etat.decors[i]["id"] in ordre:
			ordre.append(Etat.decors[i]["id"])
	var liste := []
	for id in ordre:
		var def: Dictionary = Decors.CATALOGUE[id]
		var n := _en_reserve(id)
		var texte := String(def["texte"])
		if Decors.est_petit(id):
			texte += "  (Se pose aussi sur une table.)"
		liste.append({"cle": id, "nom": String(def["nom"]).replace(" (x5)", ""), "texture": _hote._image(def["image"]), "rayon": Decors.categorie(id),
			"badge": ("x%d" % n) if n > 1 else "", "texte": texte})
	return liste


func _ouvrir_malle() -> void:
	if _fini or (_grille != null and is_instance_valid(_grille)):
		return
	_note = ""
	_grille = GrilleDecors.ouvrir(self, "Ma malle", RAYONS_MALLE, _entrees_malle(), {
		"vide": "La malle est vide. Romane et Valentine vendent des meubles et des plantes dans leur boutique, sur la place !",
		"aide": "Flèches : choisir    Espace : prendre en main    Maj / R : rayon    Échap : retour",
		"aide_pad": "Croix : choisir    A : prendre en main    LB / RB : rayon    B : retour"})
	_grille.confirme.connect(_prendre_sorte)
	_grille.ferme.connect(_fermer_malle)
	_jouer(SON_PRENDRE)


func _fermer_malle() -> void:
	if _grille != null and is_instance_valid(_grille):
		_grille.fermer_grille()
	_grille = null


# Un choix dans la grille : ce meuble (le suivant de cette sorte dans la malle) passe dans la main ; celui qu'on tenait retourne à sa place.
func _prendre_sorte(id) -> void:
	_fermer_malle()
	if _main >= 0:
		_relacher()
	var i := _prochain(String(id))
	if i >= 0:
		_prendre(i)
	else:
		_appliquer()


# --- Le curseur et le meuble tenu ----------------------------------------------------------------------

func _process(delta: float) -> void:
	if _fini:
		return
	var dir := Vector2i(int(Input.get_axis("move_left", "move_right")), int(Input.get_axis("move_up", "move_down")))
	if dir != Vector2i.ZERO and dir.x != 0 and dir.y != 0:
		dir.y = 0   # une seule direction à la fois
	if dir != _direction_tenue:
		_direction_tenue = dir
		_repete = DELAI_1
		if dir != Vector2i.ZERO:
			_bouger(dir)
	elif dir != Vector2i.ZERO:
		_repete -= delta
		if _repete <= 0.0:
			_repete = DELAI_2
			_bouger(dir)
	queue_redraw()
	_maj_fantome()


func _bouger(dir: Vector2i) -> void:
	_curseur = (_curseur + dir).clamp(Vector2i(0, 0), Vector2i(24, 13))


func _emprise_main() -> Vector2i:
	return Decors.emprise_de(Etat.decors[_main]) if _main >= 0 else Vector2i.ONE


func _maj_fantome() -> void:
	if _main < 0:
		_fantome.visible = false
		return
	var vue := Decors.vue(Etat.decors[_main]["id"], Decors.rot(Etat.decors[_main]))
	_fantome.texture = _hote._image(vue["image"])
	var emprise: Vector2i = vue["emprise"]
	var taille := Vector2(_fantome.texture.get_size())
	var lift: int = _hote.soulevement_pour(Etat.decors[_main]["id"], _curseur) if _hote.has_method("soulevement_pour") else 0
	_fantome.flip_h = vue["flip"]
	if vue["rot"] != 0.0:   # tapis pivoté : centré sur ses cases
		_fantome.centered = true
		_fantome.rotation_degrees = vue["rot"]
		_fantome.position = Vector2((_curseur.x + emprise.x / 2.0) * Ecran.TUILE, (_curseur.y + emprise.y / 2.0) * Ecran.TUILE).round()
	else:
		_fantome.centered = false
		_fantome.rotation_degrees = 0.0
		_fantome.position = (Vector2((_curseur.x + emprise.x / 2.0) * Ecran.TUILE, (_curseur.y + emprise.y) * Ecran.TUILE - lift) - Vector2(taille.x / 2.0, taille.y)).round()
	var ok: bool = _hote.peut_poser(_main, _curseur)
	var pulse := 0.65 + 0.2 * sin(Time.get_ticks_msec() / 160.0)
	_fantome.modulate = Color(0.8, 1.0, 0.8, pulse) if ok else Color(1.0, 0.45, 0.45, pulse)
	_fantome.visible = true


func _draw() -> void:
	var emprise := _emprise_main()
	var coin := _curseur
	if _main < 0:   # main vide : on encadre le meuble survolé (s'il y en a un)
		var i: int = _hote.decor_en(_curseur)
		if i >= 0:
			emprise = Decors.emprise_de(Etat.decors[i])
			coin = Vector2i(Etat.decors[i]["x"], Etat.decors[i]["y"])
	var couleur := OR
	if _main >= 0 and not _hote.peut_poser(_main, _curseur):
		couleur = Color(1, 0.4, 0.4)
	couleur.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() / 140.0)
	var r := Rect2(Vector2(coin * Ecran.TUILE), Vector2(emprise * Ecran.TUILE))
	draw_rect(r.grow(1), couleur, false, 1.0)
	draw_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), Color(couleur, 0.12), true)


# --- Actions ---------------------------------------------------------------------------------------------

# Espace : poser ce qu'on tient, sinon prendre ce qui est sous le curseur.
func _action() -> void:
	if _main >= 0:
		if _hote.peut_poser(_main, _curseur):
			var id: String = Etat.decors[_main]["id"]
			Etat.decors[_main]["x"] = _curseur.x
			Etat.decors[_main]["y"] = _curseur.y
			var pose := _main
			_main = -1
			_origine = Vector2i(-1, -1)
			if id in Decors.SERIES:   # clôture, haie : le morceau suivant est déjà en main
				_main = _prochain(id)
			_appliquer()
			_jouer(SON_POSER)
			_bouffee(_curseur)
			if _main < 0:   # posé : on rappelle comment le valider, le ranger ou le tourner
				_derniere_pose = pose
				_t_pose = Time.get_ticks_msec()
				var peut_tourner: bool = _hote is Interieur
				_note = ("Posé ! A : valider   B : ranger" + ("   LB / RB : tourner" if peut_tourner else "")) if _pad else ("Posé ! Espace : valider   Suppr : ranger" + ("   R : tourner" if peut_tourner else ""))
				_maj_barre()
		else:
			_jouer(SON_NON)
		return
	var i: int = _hote.decor_en(_curseur)
	if i >= 0 and i == _derniere_pose and Time.get_ticks_msec() - _t_pose < 2500:   # rappuyer sur le meuble qu'on vient de poser = le VALIDER (on termine)
		_derniere_pose = -1
		_fermer()
	elif i >= 0:
		_prendre(i)
	else:
		_ouvrir_malle()


func _prendre(i: int) -> void:
	_derniere_pose = -1
	if _main >= 0:   # on tenait déjà quelque chose : il retourne d'où il vient (ou dans la malle)
		_relacher()
	var d: Dictionary = Etat.decors[i]
	_ranger_dessus(i)
	_origine = Vector2i(d["x"], d["y"])
	if d["x"] >= 0:
		_curseur = _origine
	d["x"] = -1
	d["y"] = -1
	_main = i
	_appliquer()
	_jouer(SON_PRENDRE)


# Les petits objets posés sur une table qu'on déplace retournent dans la malle.
func _ranger_dessus(i: int) -> void:
	if not _hote.has_method("objets_sur"):
		return
	var dessus: Array = _hote.objets_sur(i)
	for j in dessus:
		Etat.decors[j]["x"] = -1
		Etat.decors[j]["y"] = -1
	_note = "Les objets posés dessus sont rangés dans la malle." if not dessus.is_empty() else ""


# TOURNER le meuble tenu, ou celui sous le curseur : à l'orientation suivante (sens = 1) ou précédente (sens = -1).
# Un tapis pivote ; un meuble qui a des images de ses autres côtés les montre ; sinon il se retourne comme dans un miroir.
# Un meuble déjà posé qui n'aurait plus la place une fois tourné reste comme il était.
func _tourner(sens := 1) -> void:
	if not (_hote is Interieur):
		return
	var i := _main
	if i < 0:
		i = _hote.decor_en(_curseur)
	if i < 0:
		_jouer(SON_NON)
		return
	var d: Dictionary = Etat.decors[i]
	var avant := Decors.rot(d)
	var apres := Decors.orientation_suivante(d["id"], avant, sens)
	d["r"] = apres
	d.erase("m")
	if i != _main and d["x"] >= 0 and not _hote.peut_poser(i, Vector2i(d["x"], d["y"])):   # (pas la place : on annule)
		d["r"] = avant
		_note = "Pas la place pour le tourner ici."
		_jouer(SON_NON)
		_maj_barre()
		return
	_appliquer()
	_jouer(SON_PRENDRE)


# Suppr : ranger dans la malle.
func _ranger() -> void:
	if _main >= 0:
		_main = -1
		_origine = Vector2i(-1, -1)
	else:
		var i: int = _hote.decor_en(_curseur)
		if i < 0:
			_jouer(SON_NON)
			return
		_ranger_dessus(i)
		Etat.decors[i]["x"] = -1
		Etat.decors[i]["y"] = -1
	_appliquer()
	_jouer(SON_PRENDRE)


# Le meuble tenu retourne à sa place d'origine si elle est encore libre ; sinon il reste dans la malle.
func _relacher() -> void:
	if _main >= 0 and _origine.x >= 0 and _hote.peut_poser(_main, _origine):
		Etat.decors[_main]["x"] = _origine.x
		Etat.decors[_main]["y"] = _origine.y
	_main = -1
	_origine = Vector2i(-1, -1)


func _appliquer() -> void:
	_hote.poser_decors()
	_maj_barre()
	_note = ""


# Petit nuage de poussière quand un meuble se pose.
func _bouffee(case: Vector2i) -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(case * Ecran.TUILE) + Vector2(_emprise_pose(case)) * Ecran.TUILE * Vector2(0.5, 1.0)
	p.amount = 10
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 0.5
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 12.0
	p.initial_velocity_max = 24.0
	p.gravity = Vector2(0, 20)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(0.85, 0.78, 0.65, 0.7)
	_hote.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _emprise_pose(case: Vector2i) -> Vector2i:
	var i: int = _hote.decor_en(case)
	return Decors.emprise_de(Etat.decors[i]) if i >= 0 else Vector2i.ONE


func _fermer() -> void:
	if _fini:
		return
	_fini = true
	_relacher()
	_hote.poser_decors()
	Etat.sauver()
	_jouer(SON_PRENDRE)
	_fermer_malle()
	_ui.visible = false
	_fantome.visible = false
	queue_redraw()
	# petit délai : la touche qui ferme ne doit pas donner un coup de lance
	await get_tree().create_timer(0.15).timeout
	Etat.en_dialogue = false
	Etat.en_menu = false
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur:
		joueur.set_physics_process(true)
	queue_free()


func _exit_tree() -> void:
	if not _fini:   # (écran détruit pendant le mode : on rend la main au joueur)
		Etat.en_dialogue = false
		Etat.en_menu = false


# --- Entrées -------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _fini or (_grille != null and is_instance_valid(_grille)):
		return   # (la grille de la malle gère ses propres touches)
	if (event is InputEventJoypadButton and event.pressed) != _pad and (event is InputEventJoypadButton or (event is InputEventKey and event.pressed) or event is InputEventMouseButton):
		_pad = event is InputEventJoypadButton
		_maj_aide()
	if event is InputEventJoypadButton and event.pressed:   # MANETTE : A prendre / poser, B ranger, X / LB tourner, Y / RB malle
		var gere := true
		match event.button_index:
			JOY_BUTTON_A:
				_action()
			JOY_BUTTON_B:
				if _main >= 0 or _hote.decor_en(_curseur) >= 0:
					_ranger()
				else:
					_fermer()
			JOY_BUTTON_LEFT_SHOULDER:
				_tourner(-1)
			JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_X:
				_tourner(1)
			JOY_BUTTON_Y:
				_ouvrir_malle()
			JOY_BUTTON_START:
				_fermer()
			_:
				gere = false
		if gere:
			get_viewport().set_input_as_handled()
			return
	if Etat.annule(event):
		get_viewport().set_input_as_handled()
		_fermer()
	elif event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_action()
	elif event.is_action_pressed("run"):
		get_viewport().set_input_as_handled()
		_ouvrir_malle()
	elif event.is_action_pressed("reset"):
		get_viewport().set_input_as_handled()
		_tourner()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_DELETE, KEY_X, KEY_BACKSPACE]:
		get_viewport().set_input_as_handled()
		_ranger()
	elif event is InputEventMouseButton and event.pressed:
		var ecran_pos: Vector2 = event.position
		if _barre.get_global_rect().has_point(ecran_pos):
			return   # (la barre gère ses propres clics)
		var case := Vector2i((get_global_mouse_position() - _hote.position) / Ecran.TUILE)
		var emprise := _emprise_main()
		_curseur = (case - (emprise - Vector2i.ONE) / 2).clamp(Vector2i(0, 0), Vector2i(24, 13))
		get_viewport().set_input_as_handled()
		if event.button_index == MOUSE_BUTTON_LEFT:
			_action()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_tourner()


# Le prochain décor de cette sorte qui attend dans la malle (-1 s'il n'y en a plus).
func _prochain(id: String) -> int:
	for i in Etat.decors.size():
		if i != _main and _hote.decor_ici(i) and Etat.decors[i]["id"] == id and Etat.decors[i]["x"] < 0:
			return i
	return -1


func _jouer(chemin: String) -> void:
	var flux = load(chemin)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -10.0
	add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)
