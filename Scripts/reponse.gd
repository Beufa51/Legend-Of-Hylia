extends StaticBody2D
class_name Reponse
# Une TABLETTE-RÉPONSE d'une devinette (aile droite, plume D5) : une pierre gravée d'un mot ou d'un nombre.
# Un coup d'épée la CHOISIT : la bonne réponse s'allume en or et ouvre la porte de la salle ;
# une mauvaise rougeoie, fait un bruit sourd et toutes les tablettes se bloquent 2 s (on réfléchit !).

const SON_BON := "res://Assets/Ninja_adventure/Audio/Sounds/Bonus/Coin.wav"
const SON_FAUX := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Cancel.wav"
const BLOCAGE := 2.0

static var _bloque_jusqua := 0.0   # (ms) toutes les tablettes sont bloquées jusque-là

var texte := ""
var bonne := false
var drapeau := ""
var _largeur := 24.0
var _etat := 0          # 0 attend, 1 fausse (rouge), 2 bonne (or)
var _luit := 0.0
var _dessin: Node2D


func initialiser(mot: String, est_bonne: bool, nom_drapeau: String) -> void:
	texte = mot
	bonne = est_bonne
	drapeau = nom_drapeau
	add_to_group("frappable")
	var police := ThemeDB.fallback_font
	_largeur = maxf(26.0, police.get_string_size(mot, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10.0)
	var forme := RectangleShape2D.new()
	forme.size = Vector2(_largeur, 12)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	add_child(collision)
	_dessin = Node2D.new()
	_dessin.draw.connect(_dessiner)
	add_child(_dessin)
	if bonne and Etat.est(drapeau):
		_etat = 2   # déjà résolue : la bonne réponse reste allumée


func _process(delta: float) -> void:
	_luit = maxf(0.0, _luit - delta * 1.5)
	_dessin.queue_redraw()


func _dessiner() -> void:
	var l := _largeur
	var gele := Time.get_ticks_msec() < _bloque_jusqua and _etat == 0
	var base := Color(0.40, 0.44, 0.52)
	var bord := Color(0.62, 0.67, 0.76)
	var encre := Color(0.95, 0.93, 0.85)
	if _etat == 2:
		base = Color(0.62, 0.48, 0.16).lerp(Color(1.0, 0.85, 0.35), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))
		bord = Color(1.0, 0.9, 0.5)
		encre = Color(0.2, 0.12, 0.02)
	elif _etat == 1 or _luit > 0.0:
		base = base.lerp(Color(0.85, 0.15, 0.12), clampf(_luit + 0.3, 0.0, 1.0))
	elif gele:
		base = Color(0.30, 0.32, 0.38)
		encre = Color(0.6, 0.6, 0.62)
	_dessin.draw_rect(Rect2(-l / 2 - 1, -7, l + 2, 15), Color(0.1, 0.11, 0.15))
	_dessin.draw_rect(Rect2(-l / 2, -6, l, 12), base)
	_dessin.draw_rect(Rect2(-l / 2, -6, l, 2), bord)
	var police := ThemeDB.fallback_font
	var t := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	_dessin.draw_string(police, Vector2(-t.x / 2, 3), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, encre)


# Appelé par l'épée.
func frapper() -> void:
	if _etat == 2 or Time.get_ticks_msec() < _bloque_jusqua:
		return
	if bonne:
		_etat = 2
		_son(SON_BON, 1.0)
		var t := create_tween()
		t.tween_property(self, "scale", Vector2(1.15, 1.15), 0.08)
		t.tween_property(self, "scale", Vector2.ONE, 0.12)
		Etat.poser(drapeau)
	else:
		_luit = 1.0
		_bloque_jusqua = Time.get_ticks_msec() + int(BLOCAGE * 1000.0)
		_son(SON_FAUX, 0.8)
		var t := create_tween()
		for i in 4:
			t.tween_property(self, "position:x", position.x + (3 if i % 2 == 0 else -3), 0.04)
		t.tween_property(self, "position:x", position.x, 0.04)


func _son(chemin: String, hauteur: float) -> void:
	var flux = load(chemin)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.pitch_scale = hauteur
	lecteur.volume_db = -4.0
	add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)
