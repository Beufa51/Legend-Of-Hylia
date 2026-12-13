extends Node
## BOT MARATHON : traverse une aile ENTIÈRE du donjon à pied (touches simulées, physique réelle) de l'entrée jusqu'au fragment,
## énigmes considérées comme résolues (drapeaux levés avant le chargement). Cherche : murs invisibles, ouvertures trop étroites,
## salles inaccessibles, objets à frapper hors de portée, passages qui ne se raccordent pas, joueur coincé, écran gris.
##   BOT_SCENE=res://Scenes/aile_droite.tscn xvfb-run -a godot --path . --rendering-driver opengl3 res://Tests/bot_marathon.tscn
## Sortie : lignes « !! » = anomalies ; code de sortie 1 s'il y en a.
const T := 16
var monde
var anomalies: Array[String] = []
var _cellules := {}      # case globale -> true si une salle existe
var _libre_cache := {}   # arête -> bool
var _compteur_pics := 0
var _saute_jusqu := -1


func _ready() -> void:
	_lancer.call_deferred()


func _bug(texte: String) -> void:
	anomalies.append(texte)
	print("!! ", texte)


func _lancer() -> void:
	Etat.sauvegarde_active = false
	var scene := OS.get_environment("BOT_SCENE")
	if scene == "":
		scene = "res://Scenes/world.tscn"
	# 1) première instance : on repère les drapeaux d'énigme à lever
	Etat.drapeaux.clear()
	monde = load(scene).instantiate()
	add_child(monde)
	await get_tree().process_frame
	var ponts := []
	var gemmes := {}
	for e in monde.get_children():
		if e is Ecran and "drapeau_gemme" in e and String(e.drapeau_gemme) != "":
			gemmes[String(e.drapeau_gemme)] = true
	for e in monde.get_children():
		if not (e is Ecran):
			continue
		for p in e.get_property_list():
			var n: String = p["name"]
			if n.begins_with("drapeau_") and n != "drapeau_plumes_gravees" and typeof(e.get(n)) == TYPE_STRING and String(e.get(n)) != "":
				var v := String(e.get(n))
				var plume_ou_fragment: bool = gemmes.has(v) or v.begins_with("fragment")
				if (not plume_ou_fragment or OS.get_environment("MARA_PLUMES") == "") and not v.begins_with("fragment") and n != "drapeau_cle":
					Etat.drapeaux[v] = true
		if e is Room and not e._eaux_a_combler.is_empty():
			var xs := []
			for c in e._eaux_a_combler.keys():
				xs.append(c.x)
			ponts.append("pont_%d_%d_%d" % [e.grille.x, e.grille.y, xs.min()])
	for p in ponts:
		Etat.drapeaux[p] = true
	monde.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	# 2) vraie instance, départ au vestibule
	for nom in ["discours_Choix"]:   # (la voix du choix ne doit pas figer le bot)
		Etat.drapeaux[nom] = true
	Etat.arrivee_ecran = "Vestibule"
	Etat.arrivee_case = Vector2i(12, 11)
	monde = load(scene).instantiate()
	add_child(monde)
	await get_tree().create_timer(2.5).timeout
	Etat.pique.connect(func(_r): _compteur_pics += 1)
	# les blocs de départ gênent (le test suppose les énigmes résolues) : on les retire
	for e in monde.get_children():
		if e is Room:
			for b in e._blocs.duplicate():
				b.hide()
				b._collision.set_deferred("disabled", true)
	# plots orange/bleu : énigme résolue = tous baissés ; sentinelles endormies (ce bot ne sait pas se cacher : les 4 salles ont leur bot « bruit / flamme »)
	Etat.drapeaux["bot_repos"] = true
	for e in monde.get_children():
		if e is Room:
			e.drapeau_repos = "bot_repos"
			var pile: Array = [e]
			while not pile.is_empty():
				var n: Node = pile.pop_back()
				for k in n.get_children():
					pile.append(k)
				if n is Plot:
					n.regler(false, true)
	await get_tree().create_timer(0.5).timeout
	await _marathon()
	print("=== MARATHON TERMINÉ : %d anomalie(s), %d contact(s) avec des pics ===" % [anomalies.size(), _compteur_pics])
	get_tree().quit(1 if not anomalies.is_empty() else 0)


func _ecrans() -> Array:
	var r := []
	for e in monde.get_children():
		if e is Ecran:
			r.append(e)
	return r


func _pos_case(c: Vector2i) -> Vector2:
	return Vector2(c * T) + Vector2(8, 3)


func _case_de(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / T), floori((p.y - 3.0 + 8.0 - 0.0) / T))   # pieds au centre de la case (cf. _pos du bot_jeu)


## Une arête est libre si le corps du joueur peut aller de la case a à la case b sans rien heurter.
func _arete_libre(a: Vector2i, b: Vector2i) -> bool:
	var cle := [a, b]
	if _libre_cache.has(cle):
		return _libre_cache[cle]
	var depart := _pos_case(a)
	var ok: bool = not monde.joueur.test_move(Transform2D(0.0, depart), _pos_case(b) - depart)
	_libre_cache[cle] = ok
	return ok


func _bfs(depart: Vector2i) -> Dictionary:
	var pere := {depart: depart}
	var file := [depart]
	var i := 0
	while i < file.size():
		var c: Vector2i = file[i]
		i += 1
		for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var n: Vector2i = c + d
			if pere.has(n) or not _cellules.has(n):
				continue
			if _arete_libre(c, n):
				pere[n] = c
				file.append(n)
	return pere


func _marathon() -> void:
	var salles := {}
	for e in _ecrans():
		salles[e.grille] = e
		for y in 14:
			for x in 25:
				_cellules[Vector2i(e.grille.x * 25 + x, e.grille.y * 14 + y)] = true
	# case de départ = la case du joueur
	var depart := Vector2i(floori(monde.joueur.position.x / T), floori((monde.joueur.position.y - 3.0) / T))
	if not _arete_libre(depart, depart + Vector2i(0, -1)):
		print("(départ : case ", depart, " – note : voisin du haut bloqué)")
	var pere := _bfs(depart)
	print("cases atteignables : %d / %d (départ %s)" % [pere.size(), _cellules.size(), depart])
	# 1) salles : accessibles ? (compte les cases de sol accessibles par salle)
	var par_salle := {}
	for c in pere.keys():
		var g := Vector2i(floori(c.x / 25.0), floori(c.y / 14.0))
		par_salle[g] = par_salle.get(g, 0) + 1
	var cible := Vector2i(-9999, -9999)
	var nom_cible := ""
	for g in salles.keys():
		var e: Ecran = salles[g]
		if not par_salle.has(g) and OS.get_environment("MARA_PLUMES") == "":
			_bug("salle INACCESSIBLE depuis le vestibule : %s %s" % [e.name, g])
		if "layout" in e:
			for y in e.layout.size():
				var x: int = String(e.layout[y]).find("W")
				if x >= 0:
					cible = Vector2i(g.x * 25 + x, g.y * 14 + y)
					nom_cible = e.name
	# 2) objets à frapper : joignables ?
	if OS.get_environment("MARA_PLUMES") == "":
		for e in _ecrans():
			_verifier_objets(e, pere)
	# 3) marche réelle
	if OS.get_environment("MARA_PLUMES") != "":
		await _parcours_plumes()
		return
	# donjon final (corps.tscn) : étapes « Ecran x y ; Ecran x y » (ex. passer par la voie de la force, puis le carrefour)
	if OS.get_environment("BOT_ETAPES") != "":
		for etape in OS.get_environment("BOT_ETAPES").split(";"):
			var m := etape.strip_edges().split(" ")
			for e in _ecrans():
				if e.name == m[0]:
					var c := Vector2i(e.grille.x * 25 + int(m[1]), e.grille.y * 14 + int(m[2]))
					if not await _aller(c, etape):
						return
					print("étape atteinte : ", etape)
		return
	if cible.x == -9999:
		_bug("aucune lettre W (fragment) dans l'aile")
		return
	if not pere.has(cible):
		_bug("le fragment (%s, case %s) n'est PAS atteignable à pied depuis le vestibule" % [nom_cible, cible])
		cible = _plus_proche(pere, cible)
	await _aller(cible, nom_cible)


## Chemin BFS depuis la case courante du joueur jusqu'à `cible`, puis marche réelle.
func _aller(cible: Vector2i, nom_cible: String) -> bool:
	_libre_cache.clear()
	var j = monde.joueur
	var depart := Vector2i(floori(j.position.x / T), floori((j.position.y - 3.0) / T))
	var pere := _bfs(depart)
	if not pere.has(cible):
		_bug("%s (case %s) inatteignable depuis %s" % [nom_cible, cible, depart])
		return false
	var chemin: Array[Vector2i] = []
	var c := cible
	while c != depart:
		chemin.push_front(c)
		c = pere[c]
	print("chemin : %d cases jusqu'à %s" % [chemin.size(), nom_cible])
	await _marcher_chemin(chemin, pere)
	return true


## Mode « plumes » : les plumes dorées et le fragment ne sont PAS ramassés d'avance ; le bot les ramasse dans l'ordre (portes qui s'ouvrent,
## retour rapide dans l'épine, HUD...) : c'est le vrai déroulé de l'aile avec les énigmes résolues.
func _parcours_plumes() -> void:
	var cibles := []
	for e in _ecrans():
		var pile: Array = [e]
		while not pile.is_empty():
			var n: Node = pile.pop_back()
			for k in n.get_children():
				pile.append(k)
			if n is Ramassable:
				cibles.append({"pos": (n as Node2D).global_position, "drapeau": n.drapeau, "ordre": absi(e.grille.x) * 10 + (5 if String(n.drapeau).begins_with("fragment") else 0), "salle": e.name})
	cibles.sort_custom(func(a, b): return a["ordre"] < b["ordre"])
	print("objets à ramasser : ", cibles.map(func(c): return "%s@%s" % [c["drapeau"], c["salle"]]))
	for c in cibles:
		var case := Vector2i(floori(c["pos"].x / T), floori((c["pos"].y + 4.0) / T))   # (la plume flotte de +-2 px ; son coin haut-gauche = la case)
		if not await _aller(case, "%s (%s)" % [c["drapeau"], c["salle"]]):
			return
		await get_tree().create_timer(0.8).timeout
		if not Etat.est(c["drapeau"]):
			# la téléportation d'une salle de glace peut tomber pile sur l'objet sans « entrer » : on bouge de 2 pas pour distinguer artefact et vrai bug
			for touche in ["move_left", "move_right"]:
				Input.action_press(touche)
				await get_tree().create_timer(0.25).timeout
				Input.action_release(touche)
			await get_tree().create_timer(0.5).timeout
			if Etat.est(c["drapeau"]):
				print("  (%s : ramassé après un petit pas : artefact de la téléportation du bot, pas un bug du jeu)" % c["drapeau"])
		if not Etat.est(c["drapeau"]):
			# pas encore touché : on avance de quelques pas sur place
			_bug("%s : arrivé sur la case, mais le drapeau n'est pas levé (position %s, objet %s)" % [c["drapeau"], monde.joueur.position, c["pos"]])
		await get_tree().create_timer(9.0).timeout   # retour rapide / fondus / caméra qui visite la porte ouverte
		var s: Vector2i = monde._salle_du_joueur()
		print("  après %s : salle %s, en transition %s, joueur %s" % [c["drapeau"], s, monde.en_transition, monde.joueur.position])
		if monde.en_transition:
			_bug("après %s : le monde reste en transition (joueur bloqué ?)" % c["drapeau"])


func _plus_proche(pere: Dictionary, cible: Vector2i) -> Vector2i:
	var meilleur: Vector2i = pere.keys()[0]
	for c in pere.keys():
		if (c - cible).length_squared() < (meilleur - cible).length_squared():
			meilleur = c
	return meilleur


func _verifier_objets(e: Ecran, pere: Dictionary) -> void:
	var vus := 0
	var pile: Array = [e]
	while not pile.is_empty():
		var n: Node = pile.pop_back()
		for k in n.get_children():
			pile.append(k)
		if not (n is Node2D) or n == e:
			continue
		if not n.has_method("frapper") or n.is_in_group("cassable"):
			continue
		var p: Vector2 = (n as Node2D).global_position
		var ok := false
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var c := Vector2i(floori(p.x / T) + dx, floori(p.y / T) + dy)
				if pere.has(c) and (_pos_case(c) - p).length() <= 26.0:
					ok = true
		vus += 1
		if not ok:
			_bug("objet à frapper hors de portée : %s (%s) dans %s (%s)" % [n.name, n.get_script().get_global_name() if n.get_script() else n.get_class(), e.name, (p - e.position)])


func _marcher_chemin(chemin: Array[Vector2i], pere: Dictionary) -> void:
	_saute_jusqu = -1
	var touches := {Vector2i(0, -1): "move_up", Vector2i(0, 1): "move_down", Vector2i(-1, 0): "move_left", Vector2i(1, 0): "move_right"}
	var courante := ""
	var dernier_nom := ""
	var coince := 0
	for etape in chemin.size():
		if etape <= _saute_jusqu:
			continue
		var cible_c := chemin[etape]
		var j = monde.joueur
		# salle de glace : on ne peut pas y marcher normalement -> on traverse par téléportation (les bots de glace jouent la vraie solution)
		var sol: Ecran = _ecran_de(cible_c)
		if sol is Room and (sol as Room).a_de_la_glace() and (sol as Room)._salle_de_glace():
			# repère le dernier pas dans cette salle
			var k := etape
			while k + 1 < chemin.size() and _ecran_de(chemin[k + 1]) == sol:
				k += 1
			if k > etape:
				print("  (salle de glace %s : traversée par téléportation)" % sol.name)
				j.position = _pos_case(chemin[k])
				_saute_jusqu = k
				await get_tree().create_timer(0.4).timeout
				continue
		var nom := String(sol.name) if sol != null else "?"
		if nom != dernier_nom:
			dernier_nom = nom
			print("  salle %-10s (image %d, %d pics)" % [nom, Engine.get_process_frames(), _compteur_pics])
		await _attendre_pics(sol, cible_c, chemin[etape - 1] if etape > 0 else cible_c)
		var but := _pos_case(cible_c)
		var t := 0.0
		var avant: Vector2 = j.position
		while (j.position - but).length() > 2.5 and t < 4.0:
			while monde.en_transition or Etat.en_dialogue:
				await get_tree().physics_frame
			var d: Vector2 = but - j.position
			Input.action_release("move_up"); Input.action_release("move_down"); Input.action_release("move_left"); Input.action_release("move_right")
			if absf(d.x) > absf(d.y) and absf(d.x) > 1.5:
				Input.action_press("move_right" if d.x > 0 else "move_left")
			elif absf(d.y) > 1.5:
				Input.action_press("move_down" if d.y > 0 else "move_up")
			elif absf(d.x) > 1.5:
				Input.action_press("move_right" if d.x > 0 else "move_left")
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			if j.position.distance_to(but) > 60.0 and t > 0.3 and (j.position - avant).length() > 80.0:
				# téléporté (retour pics / sentinelle...) : on recalcule depuis ici
				print("  (joueur déplacé de force vers %s : on recalcule)" % j.position)
				_recalculer(chemin, etape)
				break
		for a in touches.values():
			Input.action_release(a)
		if (j.position - but).length() > 2.5 and t >= 4.0:
			coince += 1
			_bug("COINCÉ en marchant vers la case %s (salle %s) : joueur %s, but %s" % [cible_c, nom, j.position, but])
			if coince >= 3:
				return
	# vérifications finales
	var s: Vector2i = monde._salle_du_joueur()
	print("arrivée : salle de la grille ", s, " joueur ", monde.joueur.position)
	if not monde._ecran_existe_en(s):
		_bug("le joueur est dans une case de grille sans écran (écran gris)")


## Comme un joueur : on ne s'engage sur une case de pics qu'au moment où ils viennent de rentrer (marge suffisante), sauf si l'on est déjà dans les pics.
func _attendre_pics(sol: Ecran, cible_c: Vector2i, courante: Vector2i) -> void:
	if not (sol is Room) or (sol as Room)._pics.is_empty():
		return
	var salle: Room = sol
	var loc := cible_c - salle.grille * Vector2i(25, 14)
	var loc_ici := courante - salle.grille * Vector2i(25, 14)
	if not salle._pics.has(loc) or salle._pics.has(loc_ici):
		return
	var p = salle._pics[loc]
	if p.fixe or p.coince:
		_bug("pics FIXES sur le chemin (%s, case %s) : seul un bloc peut les écraser" % [salle.name, loc])
		return
	var attente := 0.0
	while attente < 6.0:
		var t: float = fposmod(p._temps / p.periode - p.decalage, 1.0)
		var adj: float = t - 1.0 if t >= 0.95 else t
		if adj > -0.05 and (0.45 - adj) * p.periode >= 0.55:
			return
		await get_tree().physics_frame
		attente += get_physics_process_delta_time()
	_bug("pics : jamais de fenêtre sûre en 6 s (%s, %s)" % [salle.name, loc])


func _recalculer(chemin: Array[Vector2i], etape: int) -> void:
	pass


func _ecran_de(c: Vector2i) -> Ecran:
	var g := Vector2i(floori(c.x / 25.0), floori(c.y / 14.0))
	for e in _ecrans():
		if e.grille == g:
			return e
	return null
