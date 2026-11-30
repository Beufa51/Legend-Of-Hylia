extends Node
# Capture (xvfb, rendu réel) : coupe une touffe de la place du village et photographie la gerbe aux instants 0,05 / 0,15 / 0,3 / 0,6 s.
func _ready() -> void:
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(1.0).timeout
	var place: Ecran = null
	for e in monde.get_children():
		if e is Ecran and e.name == "GrandChemin":
			place = e
	var touffes: Array = place.touffes_dans(Rect2i(0, 0, 25, 14))
	var h: Herbe = touffes[touffes.size() / 2]
	var centre: Vector2 = h.global_position + Vector2(8, 8)
	var cam := Camera2D.new()
	cam.position = centre
	cam.zoom = Vector2(4, 4)
	monde.add_child(cam)
	cam.make_current()
	await get_tree().create_timer(0.3).timeout
	Engine.time_scale = 0.12   # ralenti : le rendu logiciel est lent, on veut voir la gerbe
	h.couper()
	var n := 0
	for c in place.get_children():
		if c is FeuilleVolante:
			n += 1
	print("FEUILLES : ", n, " z=", place.z_index, " vis=", place.visible)
	for t in [0.05, 0.1, 0.15, 0.3, 0.9]:
		await get_tree().create_timer(t, true, false, true).timeout   # (temps réel)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/herbe_%d.png" % int(t * 100))
	get_tree().quit()
