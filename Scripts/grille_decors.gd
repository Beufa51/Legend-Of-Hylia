extends CanvasLayer
class_name GrilleDecors
# Une GRILLE D'IMAGES façon catalogue d'Animal Crossing : des cases avec l'image de chaque article (et son prix ou son nombre),
# des ONGLETS (rayons) en haut, le nom et la description de l'article choisi en bas.
# Elle sert à la boutique de Rosine (acheter) et à la malle de la maison (choisir le meuble à poser).
#   Flèches / stick : choisir une case (en gardant enfoncé, ça défile)     Espace / J / A : valider      Maj / RB : rayon suivant     R / LB : rayon précédent     Échap / B : fermer
#   Échap / Start : fermer       Souris / doigt : toucher un onglet ou une case (toucher la case déjà choisie = valider), molette = défiler
# La grille ne décide de rien : elle émet `confirme(cle)` (c'est l'hôte qui achète / prend le meuble) et `ferme`.
#
# Une entrée = un dictionnaire : { cle, nom, texture, rayon, badge, badge_couleur, etiquette, etiquette_couleur, grise, texte, hors_tout }
#   rayon      : le filtre de l'onglet où l'article apparaît (comparé au 2e élément de chaque rayon ; "*" = tout)
#   badge      : petit texte en bas à droite de la case (ex. « x3 », « 2/4 »)      etiquette : texte en bas de la case (ex. le prix)
#   grise      : article pas disponible (case pâle)      hors_tout : n'apparaît pas dans l'onglet « Tout »

signal confirme(cle)
signal ferme
signal survole(cle)   # la case choisie change (le papier peint s'essaie en direct sur le mur)

const OR := Color(0.98, 0.84, 0.4)
const COLONNES := 9
const RANGEES := 3
const CASE := Vector2(39, 41)
const ORIGINE := Vector2(24, 40)
const SON_CHOIX := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Move2.wav"
const SON_ONGLET := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Move2.wav"

var titre := ""
var rayons: Array = [["Tout", "*"]]     # [nom affiché, filtre]
var entrees: Array = []
var avec_rubis := false                 # affiche le porte-monnaie en haut à droite
var texte_vide := "Rien ici pour l'instant."
var textes_vides := {}                  # texte « rien ici » propre à un rayon (filtre -> texte)
var aide := "Flèches : choisir    Espace : valider    Maj / R : rayon    Échap : fermer"
var aide_pad := "Croix : choisir    A : valider    LB / RB : rayon    B : fermer"   # (affiché quand on joue à la manette)
var _pied: Label
var _pad := false
var _dir_tenue := Vector2i.ZERO   # direction gardée enfoncée (la grille défile toute seule)
var _delai_dir := 0.0

var compact := false                    # une seule rangée en bas de l'écran : le décor reste visible au-dessus (essayer un papier peint)
var _rangees := RANGEES
var _origine := ORIGINE
var _rayon := 0
var _sel := 0            # position de la case choisie dans la liste filtrée
var _haut := 0           # première rangée visible
var _filtrees: Array = []
var _message := ""       # texte de remplacement du pied de page (« Merci ! », « Il te manque 5 rubis »...), effacé quand on change de case
var _ouverte := true
var _derniere = null     # dernière case annoncée par `survole`
var _panneau: Panel
var _titre: Label
var _rubis: Label
var _onglets: Array = []
var _cases: Array = []   # [Panel, TextureRect, badge, etiquette]
var _nom: Label
var _desc: Label
var _vide: Label
var _fleche_haut: Label
var _fleche_bas: Label


static func ouvrir(parent: Node, titre_: String, rayons_: Array, entrees_: Array, options := {}) -> GrilleDecors:
	var g := GrilleDecors.new()
	g.titre = titre_
	if not rayons_.is_empty():
		g.rayons = rayons_
	g.entrees = entrees_
	g.avec_rubis = options.get("rubis", false)
	g.texte_vide = options.get("vide", g.texte_vide)
	g.textes_vides = options.get("vides", {})
	g.aide = options.get("aide", g.aide)
	g.aide_pad = options.get("aide_pad", g.aide_pad)
	g.compact = options.get("compact", false)
	parent.add_child(g)
	return g


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panneau = Panel.new()
	_panneau.position = Vector2(4, 4)
	_panneau.size = Vector2(392, 216)
	if compact:
		_rangees = 1
		_origine = Vector2(24, 22)
		_panneau.position = Vector2(4, 128)
		_panneau.size = Vector2(392, 92)
	_panneau.add_theme_stylebox_override("panel", _style(Color(0.06, 0.07, 0.16, 1.0), 2, OR, 4))
	add_child(_panneau)
	_titre = _label(Vector2(10, 4), Vector2(220, 14), 10, OR)
	_titre.text = titre
	if avec_rubis:
		var gemme := TextureRect.new()
		gemme.texture = load("res://Assets/Ninja_adventure/Items/Resource/GemGreen.png")
		gemme.position = Vector2(332, 3)
		gemme.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panneau.add_child(gemme)
		_rubis = _label(Vector2(350, 4), Vector2(38, 14), 10, Color.WHITE)
	_creer_onglets()
	for k in COLONNES * _rangees:
		_creer_case(k)
	_vide = _label(Vector2(30, 80), Vector2(332, 30), 10, Color(0.7, 0.72, 0.85))
	_vide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fleche_haut = _label(Vector2(374, 38), Vector2(12, 10), 8, OR)
	_fleche_haut.text = "▲"
	_fleche_bas = _label(Vector2(374, 150), Vector2(12, 10), 8, OR)
	_fleche_bas.text = "▼"
	_nom = _label(Vector2(10, 166), Vector2(372, 14), 10, OR)
	_desc = _label(Vector2(10, 179), Vector2(372, 26), 8, Color(0.85, 0.87, 0.95))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pied := _label(Vector2(10, 204), Vector2(372, 10), 7, Color(0.55, 0.58, 0.7))
	if compact:   # (le titre prend la place des onglets, le nom et la description se serrent sous la rangée)
		_titre.position = Vector2(10, 2)
		_nom.position = Vector2(10, 68)
		_nom.size = Vector2(150, 12)
		_desc.position = Vector2(100, 69)
		_desc.size = Vector2(285, 12)
		_desc.add_theme_font_size_override("font_size", 7)
		pied.position = Vector2(10, 82)
	pied.text = aide
	_pied = pied
	_rafraichir()


func _style(fond: Color, bord: int, couleur: Color, rayon: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.set_border_width_all(bord)
	s.border_color = couleur
	s.set_corner_radius_all(rayon)
	return s


func _label(pos: Vector2, taille: Vector2, police: int, couleur: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = taille
	l.add_theme_font_size_override("font_size", police)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panneau.add_child(l)
	return l


func _creer_onglets() -> void:
	if compact:
		return
	var x := 10.0
	for k in rayons.size():
		var largeur := float(String(rayons[k][0]).length()) * 4.6 + 12.0
		var p := Panel.new()
		p.position = Vector2(x, 20)
		p.size = Vector2(largeur, 14)
		p.gui_input.connect(_clic_onglet.bind(k))
		_panneau.add_child(p)
		var t := Label.new()
		t.text = rayons[k][0]
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.add_theme_font_size_override("font_size", 8)
		t.add_theme_color_override("font_outline_color", Color.BLACK)
		t.add_theme_constant_override("outline_size", 2)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(t)
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # le texte remplit l'onglet : centré, sans décalage
		_onglets.append([p, t])
		x += largeur + 3.0


func _creer_case(k: int) -> void:
	var p := Panel.new()
	p.position = _origine + Vector2((k % COLONNES) * CASE.x, (k / COLONNES) * CASE.y)
	p.size = CASE - Vector2(3, 3)
	p.gui_input.connect(_clic_case.bind(k))
	_panneau.add_child(p)
	var icone := TextureRect.new()
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icone.position = Vector2(3, 2)
	icone.size = Vector2(30, 25)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(icone)
	var etiquette := Label.new()
	etiquette.position = Vector2(0, 26)
	etiquette.size = Vector2(36, 9)
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette.add_theme_font_size_override("font_size", 7)
	etiquette.add_theme_color_override("font_outline_color", Color.BLACK)
	etiquette.add_theme_constant_override("outline_size", 2)
	etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(etiquette)
	var badge := Label.new()
	badge.position = Vector2(14, 1)
	badge.size = Vector2(21, 9)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.add_theme_font_size_override("font_size", 7)
	badge.add_theme_color_override("font_outline_color", Color.BLACK)
	badge.add_theme_constant_override("outline_size", 2)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(badge)
	_cases.append([p, icone, badge, etiquette])


# --- Données -------------------------------------------------------------------------------------------

# Remplace les articles (après un achat...) en gardant, si possible, la case choisie.
func maj_entrees(nouvelles: Array) -> void:
	var cle = _cle_choisie()
	entrees = nouvelles
	_filtrer()
	if cle != null:
		for i in _filtrees.size():
			if _filtrees[i]["cle"] == cle:
				_sel = i
				break
	_rafraichir()


func message(texte: String) -> void:
	_message = texte
	_rafraichir()


func fermer_grille() -> void:
	if not _ouverte:
		return
	_ouverte = false
	queue_free()


func choisir(cle) -> void:
	for i in _filtrees.size():
		if _filtrees[i]["cle"] == cle:
			_sel = i
	_rafraichir()


func _cle_choisie():
	if _sel >= 0 and _sel < _filtrees.size():
		return _filtrees[_sel]["cle"]
	return null


func _filtrer() -> void:
	var filtre: String = rayons[_rayon][1]
	_filtrees = []
	for e in entrees:
		if filtre == "*" or filtre == "":
			if not e.get("hors_tout", false):
				_filtrees.append(e)
		elif e.get("rayon", "") == filtre:
			_filtrees.append(e)
	_sel = clampi(_sel, 0, maxi(_filtrees.size() - 1, 0))


func _rafraichir() -> void:
	_filtrer()
	var rangee_sel := _sel / COLONNES
	if rangee_sel < _haut:
		_haut = rangee_sel
	elif rangee_sel >= _haut + _rangees:
		_haut = rangee_sel - _rangees + 1
	_haut = clampi(_haut, 0, maxi(ceili(_filtrees.size() / float(COLONNES)) - _rangees, 0))
	if _rubis:
		_rubis.text = str(Etat.rubis)
	for k in _onglets.size():
		var actif := k == _rayon
		_onglets[k][0].add_theme_stylebox_override("panel", _style(Color(0.3, 0.27, 0.12, 0.98) if actif else Color(0.12, 0.13, 0.24, 0.9), 1, OR if actif else Color(0.3, 0.32, 0.45), 3))
		_onglets[k][1].add_theme_color_override("font_color", OR if actif else Color(0.7, 0.72, 0.85))
	for k in COLONNES * _rangees:
		var c: Array = _cases[k]
		var i := _haut * COLONNES + k
		c[0].visible = i < _filtrees.size()
		if i >= _filtrees.size():
			continue
		var e: Dictionary = _filtrees[i]
		var choisie := i == _sel
		c[0].add_theme_stylebox_override("panel", _style(Color(0.24, 0.23, 0.12, 0.98) if choisie else Color(0.11, 0.12, 0.22, 0.9), 2 if choisie else 1, OR if choisie else Color(0.26, 0.28, 0.4), 3))
		c[1].texture = e.get("texture", null)
		c[1].modulate = Color(1, 1, 1, 0.4) if e.get("grise", false) else Color.WHITE
		c[2].text = String(e.get("badge", ""))
		c[2].add_theme_color_override("font_color", e.get("badge_couleur", Color.WHITE))
		c[3].text = String(e.get("etiquette", ""))
		c[3].add_theme_color_override("font_color", e.get("etiquette_couleur", OR))
	_vide.visible = _filtrees.is_empty()
	_vide.text = textes_vides.get(rayons[_rayon][1], texte_vide)
	_fleche_haut.visible = _haut > 0
	_fleche_bas.visible = (_haut + _rangees) * COLONNES < _filtrees.size()
	if _filtrees.is_empty():
		_nom.text = ""
		_desc.text = _message
		return
	var choisi: Dictionary = _filtrees[_sel]
	if choisi["cle"] != _derniere:
		_derniere = choisi["cle"]
		survole.emit(_derniere)
	_nom.text = String(choisi.get("nom", ""))
	_desc.text = _message if _message != "" else String(choisi.get("texte", ""))


# --- Entrées -------------------------------------------------------------------------------------------

func _bouger(dx: int, dy: int) -> void:
	if _filtrees.is_empty():
		return
	var col := _sel % COLONNES
	var rangee := _sel / COLONNES
	var derniere := (_filtrees.size() - 1) / COLONNES
	col = posmod(col + dx, COLONNES)
	rangee = clampi(rangee + dy, 0, derniere)
	_sel = mini(rangee * COLONNES + col, _filtrees.size() - 1)
	_message = ""
	_son(SON_CHOIX)
	_rafraichir()


func _changer_rayon(sens: int) -> void:
	_rayon = posmod(_rayon + sens, rayons.size())
	_sel = 0
	_haut = 0
	_message = ""
	_son(SON_ONGLET)
	_rafraichir()


func _valider() -> void:
	if _filtrees.is_empty():
		return
	confirme.emit(_filtrees[_sel]["cle"])


# Garder une direction enfoncée (croix, stick, flèche) fait défiler la grille : les boutons de manette ne se répètent pas tout seuls.
func _process(delta: float) -> void:
	if not _ouverte:
		return
	var d := Vector2i(int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left")), int(Input.is_action_pressed("move_down")) - int(Input.is_action_pressed("move_up")))
	if d == Vector2i.ZERO or (d.x != 0 and d.y != 0):
		_dir_tenue = Vector2i.ZERO
		return
	if d != _dir_tenue:   # (la 1re pression est déjà traitée par _input)
		_dir_tenue = d
		_delai_dir = 0.35
		return
	_delai_dir -= delta
	if _delai_dir <= 0.0:
		_delai_dir = 0.09
		_bouger(d.x, d.y)


func _input(event: InputEvent) -> void:
	if not _ouverte:
		return
	if event is InputEventJoypadButton or (event is InputEventKey and event.pressed):   # le pied de page suit la dernière entrée utilisée
		var manette := event is InputEventJoypadButton
		if manette != _pad:
			_pad = manette
			if _pied:
				_pied.text = aide_pad if _pad else aide
	if Etat.annule(event):
		get_viewport().set_input_as_handled()
		ferme.emit()
	elif event.is_action_pressed("move_left"):
		get_viewport().set_input_as_handled()
		_bouger(-1, 0)
	elif event.is_action_pressed("move_right"):
		get_viewport().set_input_as_handled()
		_bouger(1, 0)
	elif event.is_action_pressed("move_up"):
		get_viewport().set_input_as_handled()
		_bouger(0, -1)
	elif event.is_action_pressed("move_down"):
		get_viewport().set_input_as_handled()
		_bouger(0, 1)
	elif event.is_action_pressed("run") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_SHOULDER):
		get_viewport().set_input_as_handled()
		_changer_rayon(1)
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_LEFT_SHOULDER:
		get_viewport().set_input_as_handled()
		_changer_rayon(-1)
	elif event.is_action_pressed("reset"):
		get_viewport().set_input_as_handled()
		_changer_rayon(-1)
	elif event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_valider()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		get_viewport().set_input_as_handled()
		_bouger(0, -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()   # (le reste des touches est ignoré tant que la grille est ouverte)


func _clic_onglet(event: InputEvent, k: int) -> void:
	if _ouverte and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and k != _rayon:
		_changer_rayon(k - _rayon)


func _clic_case(event: InputEvent, k: int) -> void:
	if not _ouverte or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var i := _haut * COLONNES + k
	if i >= _filtrees.size():
		return
	if i == _sel:
		_valider()
	else:
		_sel = i
		_message = ""
		_son(SON_CHOIX)
		_rafraichir()


func _son(chemin: String) -> void:
	var flux = load(chemin)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -10.0
	add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)
