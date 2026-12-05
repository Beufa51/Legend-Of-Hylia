extends Node
## Éditeur de pièces (F2 dans une maison) : prendre / poser un décor et un meuble, refus (mur, porte, chevauchement, mural au sol),
## ajout depuis la liste, suppression, annulation, plans repris au chargement. Lancer : godot --headless --path . res://Tests/verifier_editeur_interieur.tscn

var _erreurs := 0


func _verifier(condition: bool, texte: String) -> void:
	if condition:
		print("  ok : ", texte)
	else:
		print("  ECHEC : ", texte)
		_erreurs += 1


func _ecran(monde: Node, nom: String) -> Ecran:
	for e in monde.get_children():
		if e is Ecran and e.name == nom:
			return e
	return null


func _ready() -> void:
	Etat.sauvegarde_active = false
	var avant := ""
	if FileAccess.file_exists(EditeurDecor.FICHIER):
		avant = FileAccess.get_file_as_string(EditeurDecor.FICHIER)
	EditeurDecor._ecrire({})
	EditeurDecor.sans_rechargement = true
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(0.5).timeout
	var editeur: EditeurInterieur = monde.get_children().filter(func(n): return n is EditeurInterieur)[0]
	monde._teleporter(_ecran(monde, "InterieurCaserne"))
	editeur._activer()
	_verifier(editeur.actif, "l'éditeur s'ouvre dans la caserne")
	var n0 := editeur._objets.size()
	_verifier(n0 > 8, "il connaît les objets de la pièce (%d)" % n0)

	# un décor (la colonne, en (21,5))
	var i := -1
	for k in editeur._objets.size():
		if editeur._objets[k]["id"] == "pk_colonne":
			i = k
	_verifier(i >= 0, "la caserne a une colonne")
	var colonne: Dictionary = editeur._objets[i]
	var cx: int = colonne["x"]
	var cy: int = colonne["y"]
	editeur._clic(Vector2i(cx, cy))
	_verifier(editeur._main.get("id", "") == "pk_colonne", "clic sur la colonne : elle est prise")
	_verifier(editeur._objets.size() == n0 - 1, "elle a quitté la liste")
	_verifier(editeur._refus(editeur._main, Vector2i(cx, cy)) == "", "on peut la reposer où elle était")
	_verifier(editeur._refus(editeur._main, Vector2i(0, 5)) != "", "refus : dans le mur de côté")
	_verifier(editeur._refus(editeur._main, Vector2i(12, 11)) != "", "refus : devant la porte")
	_verifier(editeur._refus(editeur._main, Vector2i(12, 12)) != "", "refus : sur la porte")
	_verifier(editeur._refus(editeur._main, Vector2i(3, 5)) != "", "refus : sur l'armoire")
	editeur._annuler_prise()
	_verifier(editeur._objets.size() == n0 and editeur._main.is_empty(), "annuler la prise remet la colonne")

	# la déplacer d'une case vers la gauche, puis vérifier l'écriture et la reconstruction
	_verifier(editeur._refus(colonne, Vector2i(cx - 2, cy)) == "", "case libre repérée en (%d,%d)" % [cx - 2, cy])
	editeur._case = Vector2i(cx, cy)
	editeur._clic(Vector2i(cx, cy))
	editeur._case = Vector2i(cx - 2, cy)
	editeur._clic(Vector2i(cx - 2, cy))
	_verifier(editeur._main.is_empty(), "la colonne est posée")
	var json: Dictionary = EditeurDecor._lire()
	var lignes: Array = json.get("village.tscn#decors", {}).get("InterieurCaserne", [])
	_verifier("pk_colonne %d %d" % [cx - 2, cy] in lignes, "le décor déplacé est écrit dans le json")
	var s := _ecran(monde, "InterieurCaserne")
	_verifier("pk_colonne %d %d" % [cx - 2, cy] in Array(s.decors_fixes), "la pièce l'a repris")

	# ajouter depuis la liste : une plante du nouveau pack, sur une case libre
	editeur._prendre_du_panneau("p16_plante")
	_verifier(editeur._main.get("id", "") == "p16_plante", "ajout : la plante est en main")
	var libre := Vector2i(-1, -1)
	for y in range(5, 12):
		for x in range(2, 22):
			if libre.x < 0 and editeur._refus(editeur._main, Vector2i(x, y)) == "":
				libre = Vector2i(x, y)
	_verifier(libre.x >= 0, "une case libre existe pour la plante")
	editeur._case = libre + editeur._prise
	editeur._clic(libre + editeur._prise)
	_verifier(editeur._objets.size() == n0 + 1, "la plante est posée (+1 objet)")
	# un décor mural ne se pose pas au sol
	editeur._prendre_du_panneau("p16_fenetre")
	_verifier(editeur._refus(editeur._main, Vector2i(10, 8)) != "", "refus : une fenêtre au milieu du sol")
	_verifier(editeur._refus(editeur._main, Vector2i(14, 2)) == "", "une fenêtre sur le mur du haut est permise")
	editeur._annuler_prise()
	# supprimer ce qui est sous la souris, puis annuler
	editeur._case = libre + editeur._prise
	var avant_sup := editeur._objets.size()
	editeur._supprimer()
	_verifier(editeur._objets.size() == avant_sup - 1, "Suppr retire l'objet sous la souris")
	editeur._annuler_dernier()
	_verifier(editeur._objets.size() == avant_sup, "Annuler le remet")
	# un meuble lettré (le coffre ou un autre) se déplace aussi : on le prend et on le repose à sa place
	var lettre := -1
	for k in editeur._objets.size():
		if editeur._objets[k]["genre"] == "lettre":
			lettre = k
	if lettre >= 0:
		var o: Dictionary = editeur._objets[lettre]
		editeur._clic(Vector2i(o["x"], o["y"]))
		_verifier(editeur._main.get("genre", "") == "lettre", "un meuble du plan se prend")
		editeur._annuler_prise()
	# plan repris au chargement
	editeur._desactiver()
	monde.queue_free()
	await get_tree().process_frame
	var monde2: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde2)
	await get_tree().create_timer(0.3).timeout
	var s2 := _ecran(monde2, "InterieurCaserne")
	_verifier("pk_colonne %d %d" % [cx - 2, cy] in Array(s2.decors_fixes), "après rechargement la colonne est à sa nouvelle place")
	_verifier("p16_plante %d %d" % [libre.x, libre.y] in Array(s2.decors_fixes), "après rechargement la plante est là")
	# restaurer le fichier
	EditeurDecor.sans_rechargement = false
	if avant == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(EditeurDecor.FICHIER))
	else:
		var f := FileAccess.open(EditeurDecor.FICHIER, FileAccess.WRITE)
		f.store_string(avant)
		f.close()
	print("=== TOUT EST BON ===" if _erreurs == 0 else "=== %d ÉCHEC(S) ===" % _erreurs)
	get_tree().quit(1 if _erreurs > 0 else 0)
