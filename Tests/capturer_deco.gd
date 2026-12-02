extends Node
## Outil : captures réelles de la boutique (grille), de la malle (grille) et de la maison décorée (objets sur une table, meuble tourné).
##   xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy res://Tests/capturer_deco.tscn
## Les images vont dans user://captures/deco_*.png

func _ready() -> void:
	_lancer.call_deferred()


func _photo(nom: String) -> void:
	await get_tree().create_timer(0.4).timeout
	DirAccess.make_dir_recursive_absolute("user://captures")
	get_tree().root.get_texture().get_image().save_png("user://captures/deco_%s.png" % nom)
	print("capture ", nom)


func _lancer() -> void:
	Etat.sauvegarde_active = false
	Etat.noter(Decors.DRAPEAU_MAISON)
	Etat.rubis = 120
	Etat.decors = [
		{"id": "table_ronde", "x": 10, "y": 8}, {"id": "vase_fleurs", "x": 10, "y": 8}, {"id": "lanterne_table", "x": 11, "y": 9},
		{"id": "chaise", "x": 9, "y": 9}, {"id": "chaise", "x": 12, "y": 9, "m": true},
		{"id": "lit_bleu", "x": 4, "y": 7, "m": true}, {"id": "tapis_rouge", "x": 9, "y": 10},
		{"id": "ficus", "x": 20, "y": 7}, {"id": "etagere", "x": 14, "y": 6},
		{"id": "pot_fleurs", "x": -1, "y": -1}, {"id": "cactus", "x": -1, "y": -1}, {"id": "tableau_coq", "x": -1, "y": -1}, {"id": "banc", "x": -1, "y": -1}]
	if OS.get_environment("SALON") != "":   # un salon cosy complet (capture « salon »)
		Etat.papiers = [0, 1, 2, 3, 4, 5, 6, 7]
		Etat.peinture["murs"] = int(OS.get_environment("PAPIER")) if OS.get_environment("PAPIER") != "" else 0
		Etat.noter("decors_init")
		Etat.noter("fenetres_init")
		Etat.decors = [
			{"id": "fenetre_rideaux_creme", "x": 5, "y": 2}, {"id": "fenetre_rideaux_rouges", "x": 17, "y": 2}, {"id": "fenetre_baie", "x": 11, "y": 2},
			{"id": "tapis_grand", "x": 8, "y": 6, "r": 1}, {"id": "canape", "x": 8, "y": 5}, {"id": "table_basse", "x": 9, "y": 8}, {"id": "vase_fleurs", "x": 10, "y": 9},
			{"id": "fauteuil_osier", "x": 14, "y": 7, "m": true}, {"id": "fauteuil_osier_g", "x": 4, "y": 8}, {"id": "lampadaire", "x": 13, "y": 5},
			{"id": "poele", "x": 19, "y": 5}, {"id": "bibliotheque", "x": 2, "y": 5}, {"id": "applique", "x": 7, "y": 3}, {"id": "tableau_fleurs", "x": 15, "y": 2},
			{"id": "horloge_comtoise", "x": 21, "y": 8}, {"id": "lampe_gueridon", "x": 3, "y": 10}, {"id": "ficus", "x": 18, "y": 9}, {"id": "portemanteau", "x": 22, "y": 5}, {"id": "lit_bleu", "x": 4, "y": 5}, {"id": "armoire", "x": 17, "y": 9}, {"id": "table", "x": 12, "y": 9}, {"id": "banc", "x": 6, "y": 10}]
	if OS.get_environment("ROT") != "":   # tous les meubles à vues multiples dans l'orientation demandée (0 à 3)
		for d in Etat.decors:
			if d["id"] in ["canape", "fauteuil_osier", "table_basse", "bibliotheque", "poele", "commode_telephone"]:
				d["r"] = int(OS.get_environment("ROT"))
	var monde = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	for i in 4:
		await get_tree().process_frame
	var maison = monde.get_node("InterieurMaisonOuest")
	monde._teleporter(maison)
	await get_tree().create_timer(0.5).timeout
	await _photo("maison")
	if OS.get_environment("SALON") != "":
		Etat.papiers = [0, 1, 2, 3, 4, 5, 6, 7]
		maison._menu_papier()
		await get_tree().create_timer(0.4).timeout
		for n in maison.get_children():
			if n is GrilleDecors:
				n.choisir(5)   # (les petites roses, essayées en direct)
		await get_tree().create_timer(0.3).timeout
		await _photo("papier")
		get_tree().quit(0)
		return
	maison.ouvrir_decoration()
	await get_tree().create_timer(0.3).timeout
	await _photo("malle")
	var deco: Decoration = null
	for n in maison.get_children():
		if n is Decoration:
			deco = n
	deco._prendre_sorte("pot_fleurs")
	deco._curseur = Vector2i(11, 8)   # sur le plateau de la table ronde
	await get_tree().create_timer(0.3).timeout
	await _photo("sur_table")
	deco._fermer()
	await get_tree().create_timer(0.4).timeout
	var boutique: Boutique = null
	for n in monde.get_children():
		if n is Boutique:
			boutique = n
	boutique.ouvrir()
	await get_tree().create_timer(0.3).timeout
	await _photo("boutique")
	get_tree().quit(0)
