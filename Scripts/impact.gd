extends RefCounted
class_name Impact
# « Sensation de frappe » : ce qui fait qu'un coup d'épée qui touche se SENT.
# Étincelles qui partent dans le sens du coup, éclat blanc en étoile, arrêt sur image (quelques centièmes de seconde),
# micro-secousse de la caméra. `force` : 1 = coup normal, ~1,6 = coup qui achève.
# Usage : Impact.jouer(noeud_parent, position_monde, direction_du_coup, force)

static var _arret_en_cours := false


static func jouer(parent: Node, pos: Vector2, direction: Vector2, force := 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var dir := direction.normalized() if direction.length() > 0.01 else Vector2.RIGHT
	_etincelles(parent, pos, dir, force)
	_eclat(parent, pos, force)
	_arret_sur_image(0.045 * force)
	_secouer(parent, 1.2 * force)


static func _etincelles(parent: Node, pos: Vector2, dir: Vector2, force: float) -> void:
	var p := CPUParticles2D.new()
	p.z_index = 30
	p.one_shot = true
	p.emitting = true
	p.amount = int(9.0 * force)
	p.lifetime = 0.28
	p.explosiveness = 1.0
	p.direction = dir
	p.spread = 55.0
	p.initial_velocity_min = 70.0
	p.initial_velocity_max = 150.0
	p.damping_min = 120.0
	p.damping_max = 220.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	var degrade := Gradient.new()
	degrade.set_color(0, Color(1.0, 1.0, 0.9, 1.0))
	degrade.set_color(1, Color(1.0, 0.7, 0.2, 0.0))
	p.color_ramp = degrade
	parent.add_child(p)
	p.global_position = pos
	parent.get_tree().create_timer(0.8).timeout.connect(p.queue_free)


# Éclat blanc en étoile à 8 branches qui grossit puis s'efface en un clin d'œil.
static func _eclat(parent: Node, pos: Vector2, force: float) -> void:
	var etoile := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 16:
		var angle := TAU * float(i) / 16.0
		points.append(Vector2.from_angle(angle) * (9.0 if i % 2 == 0 else 3.0))
	etoile.polygon = points
	etoile.color = Color(1.0, 1.0, 0.92, 0.95)
	etoile.z_index = 31
	etoile.scale = Vector2(0.4, 0.4) * force
	parent.add_child(etoile)
	etoile.global_position = pos
	var t := etoile.create_tween().set_parallel(true)
	t.tween_property(etoile, "scale", Vector2(1.3, 1.3) * force, 0.12)
	t.tween_property(etoile, "modulate:a", 0.0, 0.12)
	t.chain().tween_callback(etoile.queue_free)


# Quelques centièmes de seconde au ralenti : le coup « accroche ». Le minuteur ignore le ralenti pour revenir à temps.
static func _arret_sur_image(duree: float) -> void:
	if _arret_en_cours:
		return
	_arret_en_cours = true
	Engine.time_scale = 0.08
	var arbre := Engine.get_main_loop() as SceneTree
	if arbre == null:
		Engine.time_scale = 1.0
		_arret_en_cours = false
		return
	arbre.create_timer(duree, true, false, true).timeout.connect(func():
		Engine.time_scale = 1.0
		_arret_en_cours = false)


static func _secouer(parent: Node, amplitude: float) -> void:
	var camera := parent.get_viewport().get_camera_2d()
	if camera == null:
		return
	var t := camera.create_tween()
	for i in 3:
		t.tween_property(camera, "offset", Vector2(randf_range(-amplitude, amplitude), randf_range(-amplitude, amplitude)), 0.025)
	t.tween_property(camera, "offset", Vector2.ZERO, 0.03)
