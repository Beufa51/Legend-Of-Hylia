extends Node
# Capture (xvfb) de la barrière du champ de Léon, fermée.
func _ready() -> void:
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(1.0).timeout
	var champ: Ecran = null
	for e in monde.get_children():
		if e is Ecran and e.name == "Champ":
			champ = e
	var cam := Camera2D.new()
	cam.position = champ.global_position + Vector2(16 * 16 + 8, 7 * 16 + 8)
	cam.zoom = Vector2(4, 4)
	monde.add_child(cam)
	cam.make_current()
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/barriere.png")
	get_tree().quit()
