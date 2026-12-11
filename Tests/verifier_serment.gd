extends Node
## Test de la scène du serment : on lève les drapeaux de fin, on lance la scène, on fait avancer les dialogues.
## Lancer : godot --headless --path . res://Tests/verifier_serment.tscn
var _erreurs := 0

func _verifier(c: bool, t: String) -> void:
	print(("  ok : " if c else "  ECHEC : "), t)
	if not c: _erreurs += 1

func _appui() -> void:
	var e := InputEventAction.new()
	e.action = "attack"
	e.pressed = true
	Input.parse_input_event(e)
	e = InputEventAction.new()
	e.action = "attack"
	e.pressed = false
	Input.parse_input_event(e)

func _ready() -> void:
	Etat.sauvegarde_active = false
	Etat.noter("epreuve_reussie")
	Etat.noter("fin_paix")
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(0.5).timeout
	Etat.serment_demande.emit()
	var t := 0.0
	while not Etat.est("serment_fait") and t < 60.0:
		await get_tree().create_timer(0.3).timeout
		t += 0.3
		if Etat.en_dialogue:
			_appui()
			await get_tree().create_timer(0.25).timeout
			_appui()
	_verifier(Etat.est("serment_fait"), "la scène du serment va jusqu'au bout (%.1f s)" % t)
	_verifier(Etat.est("armure_doree"), "le héros reçoit l'armure dorée")
	await get_tree().create_timer(4.0).timeout
	print("=== TOUT EST BON ===" if _erreurs == 0 else "=== %d ÉCHEC(S) ===" % _erreurs)
	get_tree().quit(1 if _erreurs > 0 else 0)
