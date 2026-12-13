extends StaticBody2D
class_name PlaqueReset
# Une BORNE DE REMISE À ZÉRO (lettre `j`) : un socle de pierre avec une flèche circulaire dorée.
# Un coup d'épée remet l'énigme de la salle à son début (dalles de couleur...), sans toucher au clavier.

var _salle
var _anneau: Node2D
var _luit := 0.0


func initialiser(salle) -> void:
	_salle = salle
	add_to_group("frappable")
	var forme := RectangleShape2D.new()
	forme.size = Vector2(14, 12)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(8, 9)
	add_child(collision)
	_anneau = Node2D.new()
	_anneau.position = Vector2(8, 6)
	_anneau.draw.connect(_dessiner)
	add_child(_anneau)


func _process(delta: float) -> void:
	_luit = maxf(0.0, _luit - delta * 2.0)
	_anneau.rotation += delta * (0.4 + _luit * 8.0)
	_anneau.queue_redraw()


func _dessiner() -> void:
	# repère fixe : on annule la rotation de l'anneau pour le socle et le mini-sol
	_anneau.draw_set_transform(Vector2.ZERO, -_anneau.rotation, Vector2.ONE)
	_anneau.draw_rect(Rect2(-7, -8, 14, 16), Color(0.12, 0.13, 0.17))
	_anneau.draw_rect(Rect2(-6, -7, 12, 14), Color(0.36, 0.40, 0.48))
	_anneau.draw_rect(Rect2(-6, -7, 12, 2), Color(0.58, 0.63, 0.72))
	if _salle != null and _salle._dalles.is_empty():
		# salle de blocs : 3 petits blocs de pierre (ce que la borne remet en place)
		for r in [Rect2(-4, -3.5, 3.5, 3.5), Rect2(0.5, -3.5, 3.5, 3.5), Rect2(-1.75, 0.5, 3.5, 3.5)]:
			_anneau.draw_rect(r, Color(0.2, 0.22, 0.28))
			_anneau.draw_rect(r.grow(-0.6), Color(0.62, 0.66, 0.74))
		_anneau.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_dessiner_dalles()
	# flèche circulaire dorée qui tourne autour du mini-sol
	var or_ := Color(1.0, 0.82, 0.35).lerp(Color.WHITE, _luit)
	_anneau.draw_arc(Vector2.ZERO, 7.2, 0.3, 4.9, 14, or_, 1.4)
	_anneau.draw_colored_polygon(PackedVector2Array([Vector2(7.2, -2.4), Vector2(10.4, 1.0), Vector2(5.0, 1.8)]), or_)


func _dessiner_dalles() -> void:
	# mini-sol : 2 dalles rouges et 2 bleues (ce que la borne remet en ordre)
	var rouge := Color(0.82, 0.18, 0.2)
	var bleu := Color(0.25, 0.5, 0.95)
	_anneau.draw_rect(Rect2(-3.5, -3.5, 3, 3), rouge)
	_anneau.draw_rect(Rect2(0.5, -3.5, 3, 3), bleu)
	_anneau.draw_rect(Rect2(-3.5, 0.5, 3, 3), bleu)
	_anneau.draw_rect(Rect2(0.5, 0.5, 3, 3), rouge)
	_anneau.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



# Appelé par l'épée.
func frapper() -> void:
	_luit = 1.0
	var flux = load("res://Assets/Ninja_adventure/Audio/Sounds/Menu/Move2.wav")
	if flux != null:
		var lecteur := AudioStreamPlayer.new()
		lecteur.stream = flux
		lecteur.volume_db = -6.0
		lecteur.pitch_scale = 0.7
		add_child(lecteur)
		lecteur.play()
		lecteur.finished.connect(lecteur.queue_free)
	if _salle != null:
		_salle.remise_a_zero_joueur()
