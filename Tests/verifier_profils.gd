extends Node
## Plusieurs parties : chaque profil a ses fichiers, ses insignes, son temps ; effacer l'un ne touche pas les autres ;
## l'ancienne sauvegarde unique devient la Partie 1. (Le « user:// » de ce test est un dossier jetable : lancer avec HOME=/tmp/gh.)
var _erreurs := 0
func _verifier(c: bool, t: String) -> void:
	print(("  ok : " if c else "  ECHEC : "), t)
	if not c: _erreurs += 1
func _nettoyer() -> void:
	for n in range(1, 4):
		for f in [Etat.fichier_auto(n), Etat.fichier_manuel(n)]:
			if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
func _ready() -> void:
	Etat.sauvegarde_active = true
	_nettoyer()
	# Partie 1 : 2 insignes, 40 rubis
	Etat.choisir_profil(1)
	_verifier(not Etat.resume_profil(1)["existe"], "partie 1 vide au départ")
	Etat.drapeaux["insigne_a"] = true
	Etat.drapeaux["insigne_b"] = true
	Etat.rubis = 40
	Etat.temps_jeu = 3700.0
	Etat.scene_sauvee = "res://Scenes/village.tscn"
	Etat.sauver()
	# Partie 2 : une autre histoire
	Etat.choisir_profil(2)
	_verifier(Etat.rubis == 0 and not Etat.est("insigne_a"), "changer de partie vide la mémoire")
	Etat.drapeaux["fragment_gauche"] = true
	Etat.rubis = 7
	Etat.scene_sauvee = "res://Scenes/world.tscn"
	Etat.sauver()
	var r1: Dictionary = Etat.resume_profil(1)
	var r2: Dictionary = Etat.resume_profil(2)
	_verifier(r1["existe"] and r1["insignes"] == 2 and r1["rubis"] == 40 and r1["temps"] == 3700, "résumé partie 1 : %s" % r1)
	_verifier(r2["existe"] and r2["insignes"] == 0 and r2["aile_g"] and not r2["aile_d"], "résumé partie 2 : %s" % r2)
	_verifier(not Etat.resume_profil(3)["existe"], "partie 3 toujours vide")
	# la sauvegarde manuelle est propre à la partie
	_verifier(Etat.sauver_manuel() and Etat.a_sauvegarde_manuelle(), "sauvegarde manuelle de la partie 2")
	Etat.choisir_profil(1)
	_verifier(not Etat.a_sauvegarde_manuelle(), "la partie 1 n'a pas de sauvegarde manuelle")
	_verifier(Etat.rubis == 40 and Etat.est("insigne_b") and not Etat.est("fragment_gauche"), "partie 1 rechargée intacte")
	_verifier(is_equal_approx(Etat.temps_jeu, 3700.0), "temps de jeu rechargé")
	# effacer la partie 2 ne touche pas la 1
	Etat.supprimer_profil(2)
	_verifier(not Etat.resume_profil(2)["existe"] and Etat.resume_profil(1)["existe"], "effacer la 2 laisse la 1")
	_verifier(not FileAccess.file_exists(Etat.fichier_manuel(2)), "la sauvegarde manuelle de la 2 est effacée aussi")
	# migration de l'ancienne sauvegarde unique
	_nettoyer()
	var f := FileAccess.open("user://sauvegarde.json", FileAccess.WRITE)
	f.store_string('{"drapeaux":["insigne_x"],"rubis":9,"scene":"res://Scenes/village.tscn","version":2}')
	f.close()
	Etat._migrer_ancienne_sauvegarde()
	_verifier(Etat.resume_profil(1)["existe"] and Etat.resume_profil(1)["rubis"] == 9, "l'ancienne sauvegarde devient la partie 1")
	_verifier(not FileAccess.file_exists("user://sauvegarde.json"), "l'ancien fichier est renommé")
	_nettoyer()
	Etat.choisir_profil(1)
	print("=== TOUT EST BON ===" if _erreurs == 0 else "=== %d ÉCHEC(S) ===" % _erreurs)
	get_tree().quit(1 if _erreurs > 0 else 0)
