extends CanvasLayer
class_name MenuListe
# Petit MENU EN LISTE réutilisable (choix de graines, menu de la malle, peinture des murs...).
# `entrees` : Array de { "texte": String, "couleur": Color (pastille facultative), "grise": bool }.
# Haut / bas : choisir (signal `survol`)   Espace / J / A : valider (signal `choisi`)   Échap / Maj / B : fermer (signal `ferme`).
# `reste_ouvert` : vrai = le menu ne se ferme pas quand on valide (peinture : on essaie plusieurs couleurs).
# Souris / doigt : toucher une ligne = la choisir puis la valider en la retouchant.

signal choisi(index: int)
signal survol(index: int)
signal ferme

const OR := Color(0.98, 0.84, 0.4)
const VISIBLES := 7
const HAUTEUR_LIGNE := 17
const SON_CHOIX := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Move2.wav"

var titre := ""
var entrees: Array = []
var reste_ouvert := false
var _choix := 0
var _haut := 0
var _ouvert := true
var _panneau: Panel
var _lignes: Array = []   # [Panel, ColorRect pastille, Label]


static func ouvrir(parent: Node, titre_menu: String, liste: Array, depart := 0, garder_ouvert := false) -> MenuListe:
	var m := MenuListe.new()
	m.titre = titre_menu
	m.entrees = liste
	m._choix = clampi(depart, 0, maxi(liste.size() - 1, 0))
	m.reste_ouvert = garder_ouvert
	parent.add_child(m)
	return m


func _ready() -> void:
	layer = 6
	Etat.en_dialogue = true
	Etat.en_menu = true
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur:
		joueur.set_physics_process(false)
		joueur.sprite.play("repos_" + joueur.direction)
	var hauteur := 26 + mini(entrees.size(), VISIBLES) * HAUTEUR_LIGNE + 6
	_panneau = Panel.new()
	_panneau.size = Vector2(216, hauteur)
	_panneau.position = Vector2(92, 18)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.16, 0.95)
	style.set_border_width_all(2)
	style.border_color = OR
	style.set_corner_radius_all(3)
	_panneau.add_theme_stylebox_override("panel", style)
	add_child(_panneau)
	var t := _etiquette(Vector2(10, 4), Vector2(196, 14), 10, OR)
	t.text = titre
	for k in mini(entrees.size(), VISIBLES):
		var ligne := Panel.new()
		ligne.position = Vector2(6, 22 + k * HAUTEUR_LIGNE)
		ligne.size = Vector2(204, HAUTEUR_LIGNE - 2)
		ligne.gui_input.connect(_clic.bind(k))
		_panneau.add_child(ligne)
		var pastille := ColorRect.new()
		pastille.position = Vector2(4, 2)
		pastille.size = Vector2(18, 11)
		pastille.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ligne.add_child(pastille)
		var nom := _etiquette(Vector2(28, 2), Vector2(170, 13), 10, Color.WHITE)
		_panneau.remove_child(nom)
		ligne.add_child(nom)
		_lignes.append([ligne, pastille, nom])
	_afficher()


func _etiquette(pos: Vector2, taille: Vector2, police: int, couleur: Color) -> Label:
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


func _afficher() -> void:
	if _choix < _haut:
		_haut = _choix
	elif _choix >= _haut + VISIBLES:
		_haut = _choix - VISIBLES + 1
	for k in _lignes.size():
		var i := _haut + k
		var e: Dictionary = entrees[i]
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.2, 0.2, 0.36, 0.95) if i == _choix else Color(0.1, 0.11, 0.2, 0.6)
		style.set_border_width_all(1 if i == _choix else 0)
		style.border_color = OR
		_lignes[k][0].add_theme_stylebox_override("panel", style)
		_lignes[k][1].visible = e.has("couleur")
		if e.has("couleur"):
			_lignes[k][1].color = e["couleur"]
		_lignes[k][2].text = ("▶ " if i == _choix else "") + str(e.get("texte", ""))
		_lignes[k][2].modulate = Color(1, 1, 1, 0.45) if e.get("grise", false) else Color.WHITE


func choisir(index: int) -> void:
	_choix = clampi(index, 0, entrees.size() - 1)
	_afficher()
	survol.emit(_choix)


func valider() -> void:
	if not _ouvert:
		return
	var i := _choix
	if not reste_ouvert:
		fermer(false)
	choisi.emit(i)


func fermer(avec_signal := true) -> void:
	if not _ouvert:
		return
	_ouvert = false
	_panneau.visible = false
	var joueur := get_tree().get_first_node_in_group("joueur")
	if avec_signal:
		ferme.emit()
	await get_tree().create_timer(0.15).timeout   # (la touche qui ferme ne doit pas donner un coup de lance)
	Etat.en_dialogue = false
	Etat.en_menu = false
	if joueur and is_instance_valid(joueur):
		joueur.set_physics_process(true)
	queue_free()


func _input(event: InputEvent) -> void:
	if not _ouvert:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("run"):
		get_viewport().set_input_as_handled()
		fermer()
	elif event.is_action_pressed("move_down", true) or event.is_action_pressed("move_up", true):
		get_viewport().set_input_as_handled()
		choisir(posmod(_choix + (1 if event.is_action_pressed("move_down", true) else -1), entrees.size()))
		_son()
	elif event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		valider()
	elif event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


func _clic(event: InputEvent, k: int) -> void:
	if not _ouvert or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var i := _haut + k
	if i == _choix:
		valider()
	else:
		choisir(i)
		_son()


func _son() -> void:
	var flux = load(SON_CHOIX)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -10.0
	add_child(lecteur)
	lecteur.play()
