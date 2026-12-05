extends Node
## Éditeur de décor (F2) AU VILLAGE : prendre un arbre par n'importe quelle case de son emprise, le reposer,
## refus (objet, bâtiment, passage bouché), plan ajusté repris au chargement (aussi l'état « révélé »).
## Lancer : godot --headless --path . res://Tests/verifier_editeur_village.tscn   (code de sortie 0 = tout est bon)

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
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(0.5).timeout
	var editeur: EditeurDecor = monde.get_children().filter(func(n): return n is EditeurDecor)[0]
	var verger := _ecran(monde, "Verger")
	monde._teleporter(verger)
	editeur._activer()
	_verifier(editeur.actif, "l'éditeur s'ouvre dans un écran du village")
	_verifier(editeur._est_village(), "il reconnaît un écran extérieur")

	# un arbre (3x3) : on le saisit par une case du MILIEU de son emprise
	var arbre := Vector2i(-1, -1)
	var lettre := ""
	for y in editeur._plan.size():
		for x in editeur._plan[y].length():
			if arbre.x < 0 and editeur._plan[y][x] in ["A", "a", "P"] and y >= 2 and y < 10:
				arbre = Vector2i(x, y)
				lettre = editeur._plan[y][x]
	_verifier(arbre.x >= 0, "le Verger a un arbre à déplacer (%s)" % str(arbre))
	editeur._clic(arbre + Vector2i(1, 1))
	_verifier(editeur._main == lettre and editeur._prise == Vector2i(1, 1), "clic au milieu de l'emprise : l'arbre est pris (case saisie 1,1)")
	_verifier(editeur._lettre(arbre) == ".", "l'arbre a quitté le plan")
	_verifier(editeur._refus(arbre) == "", "on peut le reposer où il était")
	_verifier(editeur._refus(Vector2i(-1, 0)) != "", "refus : ça dépasse de l'écran")
	# case occupée par un autre objet : on cherche un autre arbre
	var autre := Vector2i(-1, -1)
	for y in editeur._plan.size():
		for x in editeur._plan[y].length():
			if autre.x < 0 and editeur._plan[y][x] in ["A", "a", "P"] and Vector2i(x, y) != arbre:
				autre = Vector2i(x, y)
	if autre.x >= 0:
		_verifier(editeur._refus(autre) != "", "refus : pas sur un autre arbre")
	editeur._annuler_prise()
	_verifier(editeur._lettre(arbre) == lettre and editeur._main == "", "annuler remet l'arbre")

	# un bâtiment ne se prend pas ; le sol (chemin) non plus
	var place := _ecran(monde, "VillageEst")
	editeur._desactiver()
	monde._teleporter(place)
	editeur._activer()
	var maison := Vector2i(-1, -1)
	for y in editeur._plan.size():
		for x in editeur._plan[y].length():
			if maison.x < 0 and editeur._plan[y][x] in ["K", "M", "N", "T", "R", "S", "L"]:
				maison = Vector2i(x, y)
	if maison.x >= 0:
		editeur._clic(maison)
		_verifier(editeur._main == "", "un bâtiment ne se déplace pas")

	# coupure de passage : un mur sur toute la largeur sépare les bords
	var solides := {}
	for y in 14:
		solides[Vector2i(12, y)] = true
	var points := editeur._points_cles()
	var libre: int = editeur._zones({}, points)
	var coupe: int = editeur._zones(solides, points)
	_verifier(coupe > libre, "le test de passage voit qu'un mur sépare l'écran en deux (%d -> %d zones)" % [libre, coupe])
	editeur._desactiver()

	# une sortie ne peut pas être entièrement bouchée, mais un arbre au bord (hors sortie) est permis
	monde._teleporter(verger)
	editeur._activer()
	var sorties: Array = editeur._sorties(verger._solides)
	_verifier(sorties.size() > 0, "le Verger a des sorties (%d)" % sorties.size())
	editeur._main = "A"
	editeur._anciennes = []
	editeur._ancien_solide = false
	editeur._origine = Vector2i(-1, -1)
	var bouchee := false
	for sortie in sorties:
		if sortie.size() <= 3 and sortie[0].y == 0:
			editeur._main = "A"
			bouchee = editeur._coupe_un_passage(sortie[0])
	_verifier(bouchee, "boucher toute une sortie est refusé")
	# chemin : un buisson peut se poser sur un chemin qui ne bloque rien d'essentiel, et le chemin reste dessous
	editeur._main = "b"
	var sur_chemin := Vector2i(-1, -1)
	for y in range(3, 11):
		for x in range(3, 22):
			var c := Vector2i(x, y)
			if sur_chemin.x < 0 and editeur._lettre(c) == ":" and editeur._refus(c) == "":
				sur_chemin = c
	_verifier(sur_chemin.x >= 0, "un objet peut se poser sur un chemin libre (%s)" % str(sur_chemin))
	if sur_chemin.x >= 0:
		verger.sol_dessous[sur_chemin] = ":"
		_verifier(verger._est_chemin(sur_chemin.x, sur_chemin.y), "le chemin reste sous l'objet (sol_dessous)")
		verger.sol_dessous.erase(sur_chemin)
	editeur._main = ""

	# herbes à couper : ajouter, retirer, enregistrer
	var vide := Vector2i(-1, -1)
	for y in range(10, 2, -1):   # (de l'autre côté du plan que le buisson posé plus bas)
		for x in range(21, 2, -1):
			var c := Vector2i(x, y)
			if vide.x < 0 and verger.peut_herbe(c) and not verger.a_herbe(c):
				vide = c
	_verifier(vide.x >= 0, "une case d'herbe nue existe (%s)" % str(vide))
	if vide.x >= 0:
		_verifier(verger.ajouter_herbe(vide) and verger.a_herbe(vide), "ajouter une touffe")
		_verifier(not verger.ajouter_herbe(vide), "pas deux touffes sur la même case")
		editeur._ecrire_herbes()
		var enreg = EditeurDecor._lire().get("village.tscn#herbes", {}).get("Verger", {})
		_verifier(enreg.get("plus", []).size() == 1, "l'ajout est écrit dans le fichier")
		_verifier(verger.retirer_herbe(vide) and not verger.a_herbe(vide), "retirer une touffe")
		editeur._ecrire_herbes()
		_verifier(EditeurDecor._lire().get("village.tscn#herbes", {}).get("Verger", {}).get("plus", []).is_empty(), "le retrait annule l'ajout")
		verger.ajouter_herbe(vide)
	var touffe := Vector2i(-1, -1)
	for c in verger._places_herbes:
		if touffe.x < 0 and c != vide and verger.a_herbe(c):
			touffe = c
	var herbe_cas := vide
	editeur._desactiver()

	# un plan ajusté est repris au chargement (état normal) ...
	var plan: Array = Array(verger.layout)
	var libre_case := Vector2i(-1, -1)
	for y in range(3, 10):
		for x in range(3, 22):
			if libre_case.x < 0 and plan[y][x] == "." and not verger._couvertes.has(Vector2i(x, y)):
				libre_case = Vector2i(x, y)
	var nouveau := plan.duplicate()
	var ligne: String = nouveau[libre_case.y]
	nouveau[libre_case.y] = ligne.substr(0, libre_case.x) + "b" + ligne.substr(libre_case.x + 1)
	# ... et l'état « révélé » du Parvis a sa propre clé
	var parvis := _ecran(monde, "Parvis")
	var plan_rev: Array = Array(parvis.layout_revele)
	var nouveau_rev := plan_rev.duplicate()
	var cle_rev := Vector2i(-1, -1)
	for y in range(5, 12):
		for x in range(3, 22):
			if cle_rev.x < 0 and plan_rev[y][x] == ".":
				cle_rev = Vector2i(x, y)
	if cle_rev.x >= 0:
		ligne = nouveau_rev[cle_rev.y]
		nouveau_rev[cle_rev.y] = ligne.substr(0, cle_rev.x) + "b" + ligne.substr(cle_rev.x + 1)
	var herbes_json := {"Verger": {"plus": [[herbe_cas.x, herbe_cas.y]], "moins": []}}
	if touffe.x >= 0:
		herbes_json["Verger"]["moins"] = [[touffe.x, touffe.y]]
	EditeurDecor._ecrire({"village.tscn": {"Verger": nouveau, "Parvis#revele": nouveau_rev}, "village.tscn#herbes": herbes_json})
	monde.queue_free()
	await get_tree().process_frame
	Etat.noter("corps_revele")
	var monde2: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde2)
	await get_tree().create_timer(0.5).timeout
	var verger2 := _ecran(monde2, "Verger")
	_verifier(verger2.layout[libre_case.y][libre_case.x] == "b", "plan ajusté du village repris au chargement")
	if herbe_cas.x >= 0:
		_verifier(verger2.a_herbe(herbe_cas), "une touffe ajoutée à la main est reprise au chargement")
	if touffe.x >= 0:
		_verifier(not verger2.a_herbe(touffe), "une touffe retirée à la main n'est pas replantée")
	var parvis2 := _ecran(monde2, "Parvis")
	_verifier(parvis2.revele_actif, "le Parvis est révélé (drapeau levé)")
	if cle_rev.x >= 0:
		_verifier(parvis2.layout[cle_rev.y][cle_rev.x] == "b", "plan « révélé » ajusté repris (clé Parvis#revele)")
	Etat.drapeaux.erase("corps_revele")

	monde2.queue_free()
	if avant == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(EditeurDecor.FICHIER))
		EditeurDecor._cache = null
	else:
		var f := FileAccess.open(EditeurDecor.FICHIER, FileAccess.WRITE)
		f.store_string(avant)
		f.close()
		EditeurDecor._cache = null
	print("=== TOUT EST BON ===" if _erreurs == 0 else "=== %d ÉCHEC(S) ===" % _erreurs)
	get_tree().quit(1 if _erreurs > 0 else 0)
