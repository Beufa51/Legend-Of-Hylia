extends Node2D
class_name Presentation
# « Objet trouvé ! » façon Zelda : le héros se fige, l'objet monte au-dessus de sa tête, grossit, brille (halo à rayons,
# étincelles) pendant ~1,8 s avec un petit jingle, puis s'efface. Signal `fini` quand c'est terminé.
# Usage : var p := Presentation.jouer(joueur, texture, "Texte", "res://.../Secret1.wav") ; await p.fini (facultatif).

signal fini

const JINGLE := "res://Assets/Musique/jingle_objet.ogg"   # 9 s (début de « A Legend Unearthed », fondu à la fin)
const DUREE := 3.6   # le héros reprend la main avant la fin du jingle, qui se termine tout seul

var _joueur: Node2D
var _sprite: Sprite2D
var _halo: Node2D
var _t := 0.0
var _gele_avant := false


static func jouer(joueur: Node2D, texture: Texture2D, texte := "", jingle := JINGLE) -> Presentation:
	var p := Presentation.new()
	joueur.get_parent().add_child(p)
	p._lancer(joueur, texture, texte, jingle)
	return p


func _lancer(joueur: Node2D, texture: Texture2D, texte: String, jingle: String) -> void:
	_joueur = joueur
	global_position = joueur.global_position
	z_index = 10
	# le héros se fige, bras « levés » : immobile, face à nous
	if joueur.has_method("set_physics_process"):
		joueur.set_physics_process(false)
		if "velocity" in joueur:
			joueur.velocity = Vector2.ZERO
	if "sprite" in joueur and joueur.sprite != null and joueur.sprite.sprite_frames != null:
		for nom in ["repos_bas", "idle_bas", "repos"]:
			if joueur.sprite.sprite_frames.has_animation(nom):
				joueur.sprite.play(nom)
				break
	Etat.en_dialogue = true   # les monstres ne bougent pas pendant la présentation
	# halo : disque sombre + rayons dorés qui tournent
	_halo = Node2D.new()
	_halo.position = Vector2(0, -30)
	_halo.draw.connect(_dessiner_halo)
	_halo.modulate.a = 0.0
	add_child(_halo)
	# l'objet
	_sprite = Sprite2D.new()
	_sprite.texture = texture
	_sprite.position = Vector2(0, -12)
	_sprite.scale = Vector2(0.4, 0.4)
	add_child(_sprite)
	var hauteur := 1.0
	if texture != null and texture.get_height() > 0:
		hauteur = clampf(22.0 / float(texture.get_height()), 0.6, 1.8)   # les petites images sont agrandies, les grandes réduites
	var t := create_tween().set_parallel(true)
	t.tween_property(_sprite, "position:y", -32.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_sprite, "scale", Vector2(hauteur, hauteur), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_halo, "modulate:a", 1.0, 0.35)
	var fin := create_tween()
	fin.tween_interval(DUREE - 0.35)
	fin.tween_property(self, "modulate:a", 0.0, 0.35)
	fin.tween_callback(_terminer)
	# étincelles autour de l'objet
	var e := CPUParticles2D.new()
	e.position = Vector2(0, -32)
	e.amount = 18
	e.lifetime = 1.0
	e.direction = Vector2(0, -1)
	e.spread = 180.0
	e.gravity = Vector2.ZERO
	e.initial_velocity_min = 8.0
	e.initial_velocity_max = 24.0
	e.scale_amount_min = 1.0
	e.scale_amount_max = 2.0
	e.color = Color(1.0, 0.92, 0.55)
	add_child(e)
	if jingle != "" and ResourceLoader.exists(jingle):
		# le lecteur est posé à côté (pas dans la présentation) : le jingle va jusqu'au bout après la fin de l'animation
		var lecteur := AudioStreamPlayer.new()
		lecteur.stream = load(jingle)
		lecteur.volume_db = -3.0
		lecteur.finished.connect(lecteur.queue_free)
		get_parent().add_child(lecteur)
		lecteur.play()
	if texte != "":
		Etat.annoncer(texte)


func _process(delta: float) -> void:
	_t += delta
	if _halo != null:
		_halo.rotation = _t * 0.6
		_halo.queue_redraw()
	if _sprite != null:
		_sprite.position.y += sin(_t * 5.0) * 0.04   # flotte légèrement


func _dessiner_halo() -> void:
	_halo.draw_circle(Vector2.ZERO, 17.0, Color(1.0, 0.9, 0.5, 0.22))
	for i in 8:
		var a := i * TAU / 8.0
		var u := Vector2.from_angle(a)
		var n := Vector2.from_angle(a + PI / 2.0)
		var l := 26.0 + 3.0 * sin(_t * 3.0 + i)
		_halo.draw_colored_polygon(PackedVector2Array([u * 8.0 + n * 2.2, u * l, u * 8.0 - n * 2.2]), Color(1.0, 0.88, 0.4, 0.55))


func _terminer() -> void:
	if is_instance_valid(_joueur):
		_joueur.set_physics_process(true)
	Etat.en_dialogue = false
	fini.emit()
	queue_free()
