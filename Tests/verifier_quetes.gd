extends Node
## Test des quêtes du village : livraison chronométrée (le gratin refroidit) et enquête des pommes.
var _erreurs := 0

func _verifier(c: bool, t: String) -> void:
	print(("  ok : " if c else "  ECHEC : "), t)
	if not c: _erreurs += 1

func _ready() -> void:
	Etat.sauvegarde_active = false
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(0.5).timeout
	var q: QuetesVillage = null
	for n in monde.get_children():
		if n is QuetesVillage: q = n
	_verifier(q != null, "le gestionnaire de quêtes existe")
	# livraison : prise puis trop lente
	Etat.appliquer_pose("q_plat_pris,livraison")
	_verifier(q._reste > 80.0, "le chrono de la livraison démarre (%.0f s)" % q._reste)
	q._reste = 0.3
	await get_tree().create_timer(0.8).timeout
	_verifier(not Etat.est("q_plat_pris"), "gratin refroidi : la quête peut recommencer")
	# enquête : mauvais choix puis bon choix
	Etat.noter("q_pommes_pris")
	q._sur_choix(0)
	Etat.dialogue_fini.emit()
	await get_tree().create_timer(0.3).timeout
	_verifier(not Etat.est("q_pommes_rendu"), "mauvais suspect : rien")
	q._sur_choix(1)
	Etat.dialogue_fini.emit()
	await get_tree().create_timer(0.2).timeout
	Etat.dialogue_fini.emit()
	await get_tree().create_timer(0.3).timeout
	_verifier(Etat.est("q_pommes_rendu"), "bon suspect (Bastien) : quête rendue")
	print("=== TOUT EST BON ===" if _erreurs == 0 else "=== %d ÉCHEC(S) ===" % _erreurs)
	get_tree().quit(1 if _erreurs > 0 else 0)
