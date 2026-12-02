extends Node
## Outil : joue le concours d'œufs à la ferme et vérifie que les poules/œufs ne sont jamais dans un arbre ou un mur.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy res://Tests/simuler_oeufs.tscn

func _ready() -> void:
	_lancer.call_deferred()


func _lancer() -> void:
	Etat.sauvegarde_active = false
	var monde = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	for i in 4:
		await get_tree().process_frame
	var ecran = monde.get_node("Ferme")
	monde._teleporter(ecran)
	await get_tree().create_timer(0.5).timeout
	Etat.minijeu_demande.emit("oeufs")
	await get_tree().process_frame
	var jeu: MiniOeufs = null
	for n in ecran.get_children():
		if n is MiniOeufs:
			jeu = n
	if OS.get_environment("SANS_INTERDIT") != "":   # témoin : sans la protection, combien de poules passent sous les arbres ?
		for p in jeu._poules:
			p.interdit = Callable()
	var dans_mur := 0
	var oeufs_dans_mur := 0
	var sous_arbre := 0
	var pondus := 0
	var vus := {}
	for t in 1500:   # ~25 s de jeu
		await get_tree().physics_frame
		for p in jeu._poules:
			if is_instance_valid(p):
				var c := Vector2i(int(p.position.x / 16), int(p.position.y / 16))
				if ecran._solides.has(c) or ecran._couvertes.has(c):
					dans_mur += 1
					vus[c] = p.position
				if ecran.sous_un_grand_objet(p.position):
					sous_arbre += 1
		for o in jeu._oeufs:
			if is_instance_valid(o[0]):
				var c := Vector2i(int(o[0].position.x / 16), int(o[0].position.y / 16))
				if ecran._solides.has(c) or ecran._couvertes.has(c) or ecran.sous_un_grand_objet(o[0].position):
					oeufs_dans_mur += 1
		if t in [300, 900]:
			DirAccess.make_dir_recursive_absolute("user://captures")
			get_tree().root.get_texture().get_image().save_png("user://captures/oeufs_%d.png" % t)
	print("poules dans un mur/arbre (images) : ", dans_mur, "  cases : ", vus)
	print("poules sous un arbre / un toit (images) : ", sous_arbre)
	print("oeufs dans un mur/arbre (images) : ", oeufs_dans_mur)
	get_tree().quit(1 if (sous_arbre > 0 or oeufs_dans_mur > 0 or dans_mur > 0) else 0)
