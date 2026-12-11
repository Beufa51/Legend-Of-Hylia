extends StaticBody2D
class_name SecretPierre
# Des RONCES ÉPAISSES : un coup de lance les coupe (gerbe de feuilles) et révèle un secret (un coffre caché, voir exterieur.gd::_poser_coffres).

const SON := "res://Assets/Ninja_adventure/Audio/Sounds/Whoosh & Slash/Slash2.wav"

var _revele: Callable
var _casse := false


func initialiser(texture: Texture2D, quand_brise: Callable) -> void:
	_revele = quand_brise
	add_to_group("frappable")
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = Vector2(8 - texture.get_width() / 2.0, 16 - texture.get_height())
	add_child(sprite)
	var forme := RectangleShape2D.new()
	forme.size = Vector2(14, 12)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(8, 9)
	add_child(collision)
	# Quelques paillettes dorées : on devine que ces ronces cachent quelque chose
	var paillettes := CPUParticles2D.new()
	paillettes.position = Vector2(8, 8)
	paillettes.amount = 6
	paillettes.lifetime = 1.6
	paillettes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	paillettes.emission_rect_extents = Vector2(9, 8)
	paillettes.direction = Vector2(0, -1)
	paillettes.spread = 30.0
	paillettes.initial_velocity_min = 4.0
	paillettes.initial_velocity_max = 9.0
	paillettes.gravity = Vector2.ZERO
	paillettes.scale_amount_min = 1.0
	paillettes.scale_amount_max = 1.6
	paillettes.color = Color(1.0, 0.9, 0.45, 0.9)
	paillettes.z_index = 3
	add_child(paillettes)


# Appelé par la lance.
func frapper() -> void:
	if _casse:
		return
	_casse = true
	var flux = load(SON)
	if flux != null:
		var lecteur := AudioStreamPlayer.new()
		lecteur.stream = flux
		get_parent().add_child(lecteur)
		lecteur.play()
		lecteur.finished.connect(lecteur.queue_free)
	_revele.call()
	for i in 9:   # gerbe de feuilles sombres
		var a := TAU * i / 9.0
		FeuilleVolante.lancer(get_parent(), position + Vector2(8, 8), Vector2(cos(a), sin(a) - 0.6) * randf_range(40, 80), randf_range(0.5, 0.9), Color(0.2, 0.45, 0.16))
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)
	collision_layer = 0
