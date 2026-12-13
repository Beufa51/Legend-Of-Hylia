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
var _stele: Sprite2D
var _ecart := 1.0
var peinte := false   # la stèle est PEINTE dans le fond de la salle (donjon final) : on n'écrit que le mot, sur une plaque au-dessus
var rang := 0         # rang de la tablette : les plaques sont décalées une sur deux en hauteur (les stèles peintes sont serrées)


func initialiser(mot: String, est_bonne: bool, nom_drapeau: String) -> void:
	texte = mot
	bonne = est_bonne
	drapeau = nom_drapeau
	add_to_group("frappable")
	var police := ThemeDB.fallback_font
	_ecart = maxf(1.0, (police.get_string_size(mot, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 4.0) / 13.0)   # la stèle s'élargit pour les mots longs
	_largeur = 16.0 * _ecart
	var forme := RectangleShape2D.new()
	forme.size = Vector2(_largeur - 2.0, 10)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(0, 3)
	add_child(collision)
	_stele = Sprite2D.new()
	_stele.texture = Ecran.charger_brut("res://Assets/Gemini/tuiles/stele_inscription.png")
	_stele.centered = true
	_stele.position = Vector2(0, -8)   # image 18x32 : le bas de la pierre tombe à y = +8
	_stele.scale = Vector2(_ecart, 1.0)
	add_child(_stele)
	if peinte:
		_stele.visible = false
	_dessin = Node2D.new()
	_dessin.draw.connect(_dessiner)
	add_child(_dessin)
	if bonne and Etat.est(drapeau):
		_etat = 2   # déjà résolue : la bonne réponse reste allumée


func _process(delta: float) -> void:
	_luit = maxf(0.0, _luit - delta * 1.5)
	_dessin.queue_redraw()


func _dessiner() -> void:
	var t_ms := Time.get_ticks_msec()
	var gele := Time.get_ticks_msec() < _bloque_jusqua and _etat == 0
	var teinte := Color.WHITE
	var encre := Color(0.10, 0.13, 0.24)
	if _etat == 2:
		var p := 0.5 + 0.5 * sin(t_ms * 0.006)
		teinte = Color(1.5, 1.25 + 0.2 * p, 0.6)
		encre = Color(0.35, 0.18, 0.02)
		_dessin.draw_circle(Vector2(0, -8), 12.0 + 3.0 * p, Color(1.0, 0.9, 0.4, 0.16))
	elif _etat == 1 or _luit > 0.0:
		teinte = Color.WHITE.lerp(Color(1.7, 0.45, 0.4), clampf(_luit + 0.3, 0.0, 1.0))
		encre = Color(0.5, 0.05, 0.05)
	elif gele:
		teinte = Color(0.6, 0.62, 0.7)
		encre = Color(0.3, 0.3, 0.38)
	_stele.modulate = teinte
	var police := ThemeDB.fallback_font
	var tx := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	if peinte:
		_dessiner_plaque(police, tx, teinte, gele)
		return
	_dessin.draw_string(police, Vector2(-tx.x / 2, -5.0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, encre)


# Stèle peinte : halo sur la pierre (or si juste, rouge si faux) et le mot sur une petite plaque de pierre au-dessus.
func _dessiner_plaque(police: Font, tx: Vector2, teinte: Color, gele: bool) -> void:
	var centre_pierre := Vector2(0, -8)
	if _etat == 2:
		_dessin.draw_circle(centre_pierre, 12.0, Color(1.0, 0.85, 0.3, 0.30))
	elif _etat == 1 or _luit > 0.0:
		_dessin.draw_circle(centre_pierre, 11.0, Color(1.0, 0.2, 0.15, 0.35 * clampf(_luit + 0.3, 0.0, 1.0)))
	var y := -27.0 - (9.0 if rang % 2 == 1 else 0.0)
	var boite := Rect2(-tx.x / 2 - 3, y - 7, tx.x + 6, 9)
	var fond := Color(0.12, 0.13, 0.2, 0.92)
	var bord := Color(0.85, 0.7, 0.35)
	var encre := Color(1.0, 0.93, 0.72)
	if _etat == 2:
		bord = Color(1.0, 0.9, 0.4)
		encre = Color(1.0, 0.95, 0.55)
	elif _etat == 1 or _luit > 0.0:
		bord = Color(0.9, 0.25, 0.2)
	elif gele:
		encre = Color(0.55, 0.55, 0.62)
		bord = Color(0.45, 0.45, 0.5)
	_dessin.draw_line(Vector2(0, y + 2), Vector2(0, -18), Color(bord, 0.5), 1.0)   # un fil relie la plaque à sa stèle
	_dessin.draw_rect(boite, fond)
	_dessin.draw_rect(boite, bord, false, 1.0)
	_dessin.draw_string(police, Vector2(-tx.x / 2, y), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, encre)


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
		_punir()


# PUNITION d'une mauvaise réponse : des SQUELETTES surgissent du sol et te poursuivent (on peut les vaincre à l'épée ;
# s'ils t'attrapent : retour à l'entrée de la salle, aucun dégât). Une bonne réponse peut toujours être donnée ensuite.
func _punir() -> void:
	var salle := get_parent()
	if salle == null or not salle.has_method("invoquer_squelettes"):
		return
	Etat.secousse.emit()
	await get_tree().create_timer(0.5).timeout
	if is_inside_tree() and not Etat.est(drapeau):
		Etat.annoncer("Faux ! Des squelettes surgissent du sol...")
		salle.invoquer_squelettes(2)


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
