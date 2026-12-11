extends Node
## Quête de l'ermite : les ronces du sentier se coupent, révèlent un coffre atteignable, qui donne l'insigne.
var _erreurs := 0
func _verifier(c: bool, t: String) -> void:
	print(("  ok : " if c else "  ECHEC : "), t)
	if not c: _erreurs += 1
func _ready() -> void:
	Etat.sauvegarde_active = false
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(0.5).timeout
	var ecran: Ecran = null
	for e in monde.get_children():
		if e is Ecran and e.name == "Sentier2": ecran = e
	var ronces = null
	for n in ecran.get_children():
		if n is SecretPierre: ronces = n
	_verifier(ronces != null, "les ronces sont dans Sentier2")
	var dedans: Array = ecran.get_children().filter(func(n): return n is Coffre)
	_verifier(dedans.is_empty(), "pas de coffre avant de couper")
	ronces.frapper()
	await get_tree().create_timer(0.3).timeout
	var coffres: Array = ecran.get_children().filter(func(n): return n is Coffre)
	_verifier(coffres.size() == 1, "un coffre apparaît après avoir coupé")
	if coffres.size() == 1:
		var c: Node2D = coffres[0]
		var case := Vector2i(c.position / 16.0)
		_verifier(case == Vector2i(1, 3), "il est en (1,3) : %s" % case)
		# la case du coffre doit être accessible depuis le sentier : on cherche un chemin libre (test_move du joueur)
		_verifier(not ecran.position_bloquee(c.position + Vector2(8, 24)), "la case devant le coffre est libre")
		c.frapper() if c.has_method("frapper") else null
		await get_tree().create_timer(1.5).timeout
		_verifier(Etat.est("insigne_er1"), "le coffre donne l'insigne de l'ermite")
	print("=== TOUT EST BON ===" if _erreurs == 0 else "=== %d ÉCHEC(S) ===" % _erreurs)
	get_tree().quit(1 if _erreurs > 0 else 0)
