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
	var l := _largeur + 4.0
	var gele := Time.get_ticks_msec() < _bloque_jusqua and _etat == 0
	var t_ms := Time.get_ticks_msec()
	# Couleurs : pierre bleu-gris du donjon, or si juste, rouge si faux.
	var dessus := Color(0.66, 0.71, 0.80)
	var face := Color(0.42, 0.47, 0.57)
	var ombre := Color(0.24, 0.27, 0.35)
	var creux := Color(0.17, 0.19, 0.26)
	var encre := Color(0.93, 0.90, 0.78)
	var gemme := Color(0.45, 0.80, 1.0)
	if _etat == 2:
		var p := 0.5 + 0.5 * sin(t_ms * 0.006)
		dessus = Color(1.0, 0.92, 0.55)
		face = Color(0.80, 0.60, 0.20).lerp(Color(1.0, 0.82, 0.35), p)
		ombre = Color(0.55, 0.38, 0.10)
		creux = Color(0.45, 0.30, 0.06)
		encre = Color(1.0, 0.97, 0.80)
		gemme = Color(1.0, 0.95, 0.5)
	elif _etat == 1 or _luit > 0.0:
		var r := clampf(_luit + 0.3, 0.0, 1.0)
		face = face.lerp(Color(0.80, 0.18, 0.15), r)
		dessus = dessus.lerp(Color(0.95, 0.45, 0.40), r)
		gemme = Color(1.0, 0.3, 0.25)
	elif gele:
		face = Color(0.32, 0.34, 0.40)
		dessus = Color(0.46, 0.49, 0.56)
		encre = Color(0.6, 0.6, 0.62)
		gemme = Color(0.4, 0.45, 0.5)
	var x0 := -l / 2
	# Ombre portée au sol
	_dessin.draw_rect(Rect2(x0 + 2, 6, l, 3), Color(0, 0, 0, 0.28))
	# Socle plus large
	_dessin.draw_rect(Rect2(x0 - 1, 4, l + 2, 4), ombre)
	_dessin.draw_rect(Rect2(x0 - 1, 4, l + 2, 1), dessus)
	# Face de la stèle (contour sombre, biseau clair en haut/gauche, ombre en bas/droite)
	_dessin.draw_rect(Rect2(x0, -8, l, 13), Color(0.08, 0.09, 0.13))
	_dessin.draw_rect(Rect2(x0 + 1, -7, l - 2, 11), face)
	_dessin.draw_rect(Rect2(x0 + 1, -7, l - 2, 1), dessus)
	_dessin.draw_rect(Rect2(x0 + 1, -7, 1, 11), dessus)
	_dessin.draw_rect(Rect2(x0 + 1, 3, l - 2, 1), ombre)
	_dessin.draw_rect(Rect2(x0 + l - 2, -7, 1, 11), ombre)
	# Rivets aux coins
	for cx in [x0 + 3.0, x0 + l - 4.0]:
		_dessin.draw_rect(Rect2(cx, -5, 1, 1), dessus)
		_dessin.draw_rect(Rect2(cx, 1, 1, 1), ombre)
	# Gemme au-dessus (s'allume si juste)
	var lueur := 0.5 + 0.5 * sin(t_ms * 0.004)
	var g := gemme
	if _etat == 0 and not gele:
		g = gemme.darkened(0.35 - 0.2 * lueur)
	_dessin.draw_colored_polygon(PackedVector2Array([Vector2(-2, -11), Vector2(0, -14), Vector2(2, -11), Vector2(0, -8)]), g)
	_dessin.draw_line(Vector2(-1, -11), Vector2(0, -13), Color(1, 1, 1, 0.7), 1.0)
	if _etat == 2:
		_dessin.draw_circle(Vector2(0, -11), 6.0 + 2.0 * lueur, Color(1.0, 0.9, 0.4, 0.18))
	# Panneau gravé creusé pour le mot
	_dessin.draw_rect(Rect2(x0 + 3, -5, l - 6, 8), creux)
	_dessin.draw_rect(Rect2(x0 + 3, 2, l - 6, 1), dessus.darkened(0.2))
	var police := ThemeDB.fallback_font
	var tx := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	_dessin.draw_string(police, Vector2(-tx.x / 2 + 1, 2), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0, 0.5))
	_dessin.draw_string(police, Vector2(-tx.x / 2, 1), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, encre)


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
