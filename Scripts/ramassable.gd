extends Area2D
class_name Ramassable
# Un objet à ramasser en le touchant (ici : la plume dorée). Il flotte doucement et brille.
# Quand le joueur le touche, il lève le drapeau `drapeau` et affiche `texte`.

var drapeau := ""
var texte := ""
var _pris := false


# `texture` : l'image de l'objet (par défaut, la plume dorée).
func initialiser(nom_drapeau: String, message: String, texture: Texture2D = null) -> void:
	drapeau = nom_drapeau
	texte = message
	collision_layer = 0
	collision_mask = 1
	var forme := CircleShape2D.new()
	forme.radius = 7.0
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(8, 8)
	add_child(collision)
	# La plume dorée : image plume_doree.png (Outils/fabriquer_objets.py), avec une lueur qui pulse
	var image := Sprite2D.new()
	image.texture = texture if texture != null else load("res://Assets/Gemini/tuiles/plume_doree.png")
	if image.texture == null:   # image pas encore importée par Godot : lecture directe du fichier
		image.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://Assets/Gemini/tuiles/plume_doree.png")))
	image.centered = true   # centrée sur la case, même si l'image dépasse 16 px (fragment d'aile)
	image.position = Vector2(8, 8)
	add_child(image)
	if texture != null:   # FRAGMENT D'AILE : plus gros, sur un disque sombre, avec des rayons dorés qui tournent et des étincelles
		image.scale = Vector2(1.5, 1.5)
		var halo := Halo.new()
		halo.position = Vector2(8, 8)
		halo.show_behind_parent = true
		add_child(halo)
		var etincelles := CPUParticles2D.new()
		etincelles.position = Vector2(8, 10)
		etincelles.amount = 12
		etincelles.lifetime = 1.6
		etincelles.direction = Vector2(0, -1)
		etincelles.spread = 60.0
		etincelles.gravity = Vector2(0, -4)
		etincelles.initial_velocity_min = 4.0
		etincelles.initial_velocity_max = 10.0
		etincelles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		etincelles.emission_rect_extents = Vector2(12, 4)
		etincelles.scale_amount_min = 1.0
		etincelles.scale_amount_max = 1.6
		etincelles.color = Color(1.0, 0.9, 0.5)
		etincelles.z_index = 1
		add_child(etincelles)
	var lueur := Lumiere.creer(Color(1.0, 0.85, 0.4), 0.45, 0.8)
	lueur.position = Vector2(8, 8)
	add_child(lueur)
	var pulse := create_tween().set_loops()
	# La plume alterne avec sa version brillante (planche Gemini plume_doree_eclat.png) ; sinon simple pulsation
	var eclat: Texture2D = null
	if texture == null:
		eclat = load("res://Assets/Gemini/tuiles/plume_doree_eclat.png")
	if eclat != null:
		var normale := image.texture
		pulse.tween_callback(func() -> void: image.texture = eclat)
		pulse.tween_property(image, "modulate", Color(1.2, 1.15, 1.05), 0.6)
		pulse.tween_callback(func() -> void: image.texture = normale)
		pulse.tween_property(image, "modulate", Color(1, 1, 1), 0.6)
	else:
		pulse.tween_property(image, "modulate", Color(1.35, 1.3, 1.1), 0.6)
		pulse.tween_property(image, "modulate", Color(1, 1, 1), 0.6)
	body_entered.connect(_sur_contact)
	var flotte := create_tween().set_loops()
	flotte.tween_property(self, "position:y", position.y - 2.0, 0.7)
	flotte.tween_property(self, "position:y", position.y + 2.0, 0.7)


func _sur_contact(corps: Node) -> void:
	if _pris or not corps.is_in_group("joueur"):
		return
	_pris = true
	# l'objet est brandi au-dessus du héros (jingle), PUIS le drapeau est levé (les cinématiques de fin d'aile attendent la fin)
	var image: Sprite2D = null
	for enfant in get_children():
		if enfant is Sprite2D and enfant.texture != null and not (enfant.material is CanvasItemMaterial):
			image = enfant
			break
	hide()
	set_deferred("monitoring", false)
	var tex: Texture2D = image.texture if image != null else null
	var p := Presentation.jouer(corps as Node2D, tex, texte, "res://Assets/Ninja_adventure/Audio/Jingles/Secret2.wav")
	var drap := drapeau
	p.fini.connect(func() -> void: Etat.poser(drap))
	get_tree().create_timer(0.1).timeout.connect(queue_free)


# Disque sombre + rayons dorés qui tournent lentement derrière le fragment (il ressort sur n'importe quel sol, tapis compris).
class Halo extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 15.0, Color(0.05, 0.04, 0.1, 0.55))
		draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.4, 0.6 + 0.2 * sin(_t * 3.0)), 1.0)
		for i in 8:
			var a := _t * 0.5 + i * TAU / 8.0
			var d := Vector2.from_angle(a)
			var n := Vector2.from_angle(a + PI / 2.0)
			var longueur := 22.0 + 3.0 * sin(_t * 2.0 + i)
			draw_colored_polygon(PackedVector2Array([d * 8.0 + n * 1.6, d * longueur, d * 8.0 - n * 1.6]), Color(1.0, 0.85, 0.4, 0.45))
