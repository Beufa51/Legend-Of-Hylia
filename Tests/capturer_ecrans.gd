extends Node
## Outil : prend des captures d'écran réelles de quelques écrans (audit visuel). Lancer sous Xvfb :
##   xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy res://Tests/capturer_ecrans.tscn -- <scene.tscn> <Ecran1,Ecran2> [drapeau1,drapeau2]
## Les captures vont dans user://captures/<Ecran>.png. Le jeu n'est PAS sauvegardé (Etat.sauvegarde_active = faux).

func _ready() -> void:
	_lancer.call_deferred()


var _attente := 0.5


func _lancer() -> void:
	if OS.get_environment("ATTENTE") != "":
		_attente = float(OS.get_environment("ATTENTE"))
	var args := OS.get_cmdline_user_args()
	Etat.sauvegarde_active = false
	if args.size() > 2:
		for d in args[2].split(","):
			Etat.noter(d)
	if OS.get_environment("PEINTURE") != "":   # PEINTURE=murs,sol (index des couleurs) : capture une maison repeinte
		var pc := OS.get_environment("PEINTURE").split(",")
		Etat.peinture = {"murs": int(pc[0]), "sol": int(pc[1])}
	if OS.get_environment("DECORS") != "":   # DECORS=id:x:y,id:x:y : décors déjà posés dans la maison
		Etat.decors = []
		for e in OS.get_environment("DECORS").split(","):
			var q := e.split(":")
			Etat.decors.append({"id": q[0], "x": int(q[1]), "y": int(q[2])})
	if OS.get_environment("JARDIN") != "":   # JARDIN=x,y:graine:stade(0..)  (stade = dernier -> mûr) : parcelles déjà plantées (ex. 4,3:rose:4;5,3:navet:3;6,3:labouree)
		Etat.jardin = {}
		for e in OS.get_environment("JARDIN").split(";"):
			var q := e.split(":")
			if q[1] == "labouree":
				Etat.jardin[q[0]] = {"etat": "labouree", "graine": "", "t": 0.0}
			else:
				var duree: float = Jardin.CULTURES[q[1]]["duree"]
				var n := Jardin.stades(q[1])
				var t := Jardin.maintenant() - duree * (1.0 if int(q[2]) >= n - 1 else (int(q[2]) + 0.5) / float(n - 1))
				Etat.jardin[q[0]] = {"etat": "plantee", "graine": q[1], "t": t}
	var monde = load(args[0]).instantiate()
	add_child(monde)
	for i in 4:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://captures")
	for nom in args[1].split(","):
		var ecran = monde.get_node_or_null(nom)
		if ecran == null:
			print("écran introuvable : ", nom)
			continue
		if OS.get_environment("PONT") != "" and nom == "Plume3b":
			# variable PONT=1 : pousse les 3 blocs pour montrer le pont fini
			var plan := [[Vector2i(17, 8), [Vector2i.UP, 2]], [Vector2i(14, 8), [Vector2i.RIGHT, 3, Vector2i.UP, 3]], [Vector2i(20, 9), [Vector2i.LEFT, 3, Vector2i.UP, 5]]]
			for etape in plan:
				for bloc in ecran._blocs:
					if bloc.case == etape[0]:
						for k in range(0, etape[1].size(), 2):
							for i in etape[1][k + 1]:
								await bloc.pousser(etape[1][k])
		if OS.get_environment("BOUTON") != "" and nom == "Plume5c":
			# variable BOUTON=1 : pousse le bloc de la 5c sur son bouton (3 cases vers la droite)
			for bloc in ecran._blocs:
				for i in 3:
					await bloc.pousser(Vector2i.RIGHT)
		monde._teleporter(ecran)
		if OS.get_environment("FEU") != "" and nom == "Plume2b":
			# variable FEU=1 : met le feu à la palissade de gauche (et on photographie pendant qu'elle flambe)
			ecran._barricades[Vector2i(7, 10)].allumer()
			_attente = 0.9
		if OS.get_environment("PORTE") != "":
			var pc := OS.get_environment("PORTE").split(",")
			ecran.ouvrir_porte(Vector2i(int(pc[0]), int(pc[1])), 6.0)
		if OS.get_environment("DIALOGUE") != "":   # DIALOGUE=Nom : ouvre une boîte de dialogue de ce personnage
			Etat.dialogue_demande.emit(OS.get_environment("DIALOGUE"), PackedStringArray(["Bonjour, mon petit ! Tu es prêt pour l'épreuve ?"]))
			_attente = 1.5
		monde._menu_dev = null
		for i in 8:
			await get_tree().process_frame
		await get_tree().create_timer(_attente).timeout
		get_tree().root.get_texture().get_image().save_png("user://captures/%s.png" % nom)
		print("capture ", nom)
	get_tree().quit(0)
