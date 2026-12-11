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
	_anneau.position = Vector2(8, 7)
	_anneau.draw.connect(_dessiner)
	add_child(_anneau)


func _process(delta: float) -> void:
	_luit = maxf(0.0, _luit - delta * 2.0)
	_anneau.rotation += delta * (0.4 + _luit * 8.0)
	_anneau.queue_redraw()


func _dessiner() -> void:
	var pierre := Color(0.36, 0.40, 0.48)
	var clair := Color(0.58, 0.63, 0.72)
	var or_ := Color(1.0, 0.82, 0.35).lerp(Color.WHITE, _luit)
	# socle (le dessin de l'anneau tourne : on dessine le socle dans le repère inverse)
	_anneau.draw_set_transform(Vector2(0, 0), -_anneau.rotation, Vector2.ONE)
	_anneau.draw_rect(Rect2(-7, -7, 14, 15), Color(0.15, 0.16, 0.2))
	_anneau.draw_rect(Rect2(-6, -6, 12, 13), pierre)
	_anneau.draw_rect(Rect2(-6, -6, 12, 2), clair)
	_anneau.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# flèche circulaire dorée
	_anneau.draw_arc(Vector2.ZERO, 3.6, 0.3, 4.9, 12, or_, 1.5)
	_anneau.draw_colored_polygon(PackedVector2Array([Vector2(3.6, -1.6), Vector2(6.4, 0.6), Vector2(2.0, 1.4)]), or_)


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
