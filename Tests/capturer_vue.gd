extends Node
## Joue la vue aérienne de l'aile gauche en x4 et photographie à intervalles : godot ... res://Tests/capturer_vue.tscn
func _ready() -> void:
	Etat.sauvegarde_active = false
	Etat.noter("fragment_gauche")
	Engine.time_scale = 4.0
	var monde: Node = load("res://Scenes/world.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(0.5).timeout
	print("en_transition avant=", monde.en_transition)
	monde.set("_vue", VueAerienne.new(monde))
	monde._vue.jouer("gauche")
	DirAccess.make_dir_recursive_absolute("user://captures")
	for i in 9:
		await get_tree().create_timer(1.2).timeout
		print(i, " fondu=", monde._fondu.modulate.a, " vis=", monde._fondu.visible, " layers=", monde.get_children().filter(func(n): return n is CanvasLayer).map(func(n): return str(n.name, ":", n.layer, ":", n.visible)))
		get_viewport().get_texture().get_image().save_png("user://captures/vue_%d.png" % i)
	print("fini")
	get_tree().quit()
