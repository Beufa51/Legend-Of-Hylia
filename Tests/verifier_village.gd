extends Node
## Test du village : herbes et pots à rubis, butin, poules en colère -> KO -> réveil dans le lit.
## Lancer : godot --headless --path . res://Tests/verifier_village.tscn   (code de sortie 0 = tout est bon)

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
	Etat.rubis = 0
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(0.5).timeout
	var joueur = monde.joueur
	_verifier(monde.get_children().any(func(n): return n is HudVillage), "le HUD du village (cœurs + rubis) existe")

	# --- herbes et pots ---
	var herbes := get_tree().get_nodes_in_group("cassable").filter(func(n): return n is Herbe)
	var pots := get_tree().get_nodes_in_group("cassable").filter(func(n): return n is Pot and n.butin)
	_verifier(herbes.size() > 30, "des herbes à couper dans le village (%d)" % herbes.size())
	_verifier(pots.size() > 6, "des pots à rubis dans le village (%d)" % pots.size())

	# --- couper une herbe laisse parfois du butin, un rubis ramassé augmente le compteur ---
	var place := _ecran(monde, "PlaceDuCoq")
	var herbe: Herbe = herbes[0]
	herbe.chance_rubis = 1.0
	herbe.chance_coeur = 0.0
	var pos: Vector2 = herbe.global_position + Vector2(8, 8)
	var parent := herbe.get_parent()
	herbe.couper()
	await get_tree().process_frame
	var butins := parent.get_children().filter(func(n): return n is Butin)
	_verifier(butins.size() == 1, "une herbe coupée (100 %%) laisse un rubis (%d)" % butins.size())
	joueur.global_position = pos + Vector2(0, 2)
	await get_tree().create_timer(1.2).timeout
	_verifier(Etat.rubis >= 1, "le rubis est ramassé : compteur = %d" % Etat.rubis)
	var avant_rubis := Etat.rubis
	_verifier(Etat.depenser_rubis(avant_rubis + 5) == false and Etat.rubis == avant_rubis, "dépenser plus que ce qu'on a est refusé")

	# --- les poules en colère assomment le héros, qui se réveille dans son lit ---
	joueur.global_position = place.global_position + Vector2(200, 150)
	await get_tree().create_timer(1.0).timeout
	var poule: Animal = null
	for p in place.get_children():
		if p is Animal and p.is_in_group("poules"):
			poule = p
			break
	_verifier(poule != null, "une poule sur la place")
	poule.global_position = joueur.global_position + Vector2(30, 0)
	poule._declencher_colere()
	await get_tree().create_timer(3.0).timeout
	_verifier(joueur.coeurs < joueur.coeurs_max(), "les coups de bec font perdre des cœurs (%d/%d)" % [joueur.coeurs, joueur.coeurs_max()])
	# (une poule ne pique que BECS_MAX fois : on achève le dernier cœur à la main pour tester l'évanouissement)
	await get_tree().create_timer(1.5).timeout
	if joueur.coeurs > 0:
		joueur.coeurs = 1
		joueur._invulnerable = 0.0
		joueur.blesser(poule.global_position, 1)
	await get_tree().create_timer(12.0).timeout
	var lit := _ecran(monde, "InterieurHeros")
	_verifier(monde._ko == false and not monde.en_transition, "la séquence d'évanouissement est terminée")
	_verifier(joueur.coeurs == joueur.coeurs_max(), "cœurs rendus au réveil (%d)" % joueur.coeurs)
	_verifier(lit != null and Rect2(lit.global_position, Vector2(Ecran.TAILLE_SALLE)).has_point(joueur.global_position), "le héros est dans la maison (son lit)")

	# --- une poule qui n'est plus dans l'écran du joueur se calme ---
	await get_tree().create_timer(1.0).timeout
	_verifier(poule._colere <= 0.0, "la poule s'est calmée quand le héros a quitté l'écran")
	# --- l'herbe haute ne bloque jamais : on la traverse, et jamais sur les marches d'un escalier ---
	var mal_placees := 0
	for e in monde.get_children():
		if e is Exterieur:
			for ligne in e.escaliers:
				var m: PackedStringArray = ligne.split(" ", false)
				for j in 5:
					for i in 2:
						if e._places_herbes.has(Vector2i(int(m[0]) + i, int(m[1]) + j)):
							mal_placees += 1
	_verifier(mal_placees == 0, "aucune herbe sur un escalier ni à son pied (%d)" % mal_placees)
	_verifier(herbes[1].collision_layer == 2, "l'herbe haute est traversable (couche 2, la lance la touche quand même)")
	var place_herbes: int = place.touffes_dans(Rect2i(0, 0, 25, 14)).size()
	for h in place.touffes_dans(Rect2i(0, 0, 25, 14)).slice(0, 3):
		h.couper()
	await get_tree().process_frame
	_verifier(place._chaumes.size() >= 3, "une touffe coupée laisse du chaume (%d)" % place._chaumes.size())
	place.repousser_herbes()
	await get_tree().process_frame
	_verifier(place._chaumes.is_empty(), "le chaume disparaît quand l'herbe repousse")
	_verifier(place.touffes_dans(Rect2i(0, 0, 25, 14)).size() == place_herbes, "l'herbe coupée repousse (%d touffes)" % place_herbes)

	# --- mini-jeu du GRAND CHAMP ---
	var champ := _ecran(monde, "Champ")
	_verifier(champ != null, "l'écran du grand champ existe")
	joueur.global_position = champ.global_position + Vector2(20 * 16 + 8, 7 * 16 + 3)
	await get_tree().create_timer(1.5).timeout
	var jeu: MiniChamp = null
	for n in champ.get_children():
		if n is MiniChamp:
			jeu = n
	_verifier(jeu != null, "le mini-jeu du champ est posé")
	_verifier(not jeu._ouvert and jeu._portail != null, "la barrière du champ est fermée tant qu'on n'a pas accepté le jeu")
	Etat.minijeu_demande.emit("champ")
	await get_tree().process_frame
	_verifier(jeu._ouvert, "Léon ouvre la barrière quand le joueur accepte")
	joueur.global_position = champ.global_position + Vector2(8 * 16, 7 * 16)   # le joueur entre dans le champ : le chrono démarre
	await get_tree().create_timer(0.3).timeout
	_verifier(jeu._entre, "le chrono démarre quand le joueur franchit la clôture")
	_verifier(jeu.en_cours and jeu._touffes.size() > 100, "la partie commence, le champ a repoussé (%d touffes)" % jeu._touffes.size())
	var cachette: Herbe = jeu._cachette
	var pos_c: Vector2 = cachette.global_position + Vector2(8, 8)
	cachette.couper()
	await get_tree().process_frame
	_verifier(champ.get_children().any(func(n): return n is Butin and n._genre == "violet"), "la touffe qui scintille cache le rubis violet")
	var avant_champ := Etat.rubis
	joueur.global_position = pos_c + Vector2(0, 2)
	await get_tree().create_timer(1.2).timeout
	_verifier(Etat.rubis >= avant_champ + 50 and jeu._score >= 50, "le rubis violet vaut 50 et compte dans le score (%d)" % jeu._score)
	jeu._temps = MiniChamp.DUREE - 0.05
	await get_tree().create_timer(0.3).timeout
	_verifier(not jeu.en_cours and Etat.records.has("champ"), "fin de partie : score noté au tableau d'honneur")
	_verifier(not jeu._ouvert, "la barrière se referme à la fin (coup de sifflet)")
	_verifier(Etat.est("ruban_champ_argent"), "50 rubis = ruban d'argent")
	_verifier(jeu.get_children().any(func(n): return n is ResultatMiniJeu), "un panneau de résultat s'affiche à la fin du mini-jeu")
	_verifier(Etat.rubis >= avant_champ + 50 + MiniJeu.PRIMES[1], "le ruban d'argent offre une prime de %d rubis (la 1re fois)" % MiniJeu.PRIMES[1])
	_verifier(MiniJeu.texte_record("champ") != "" and MiniJeu.texte_record("inconnu") == "", "le record est rappelé pour un jeu déjà joué")
	var leon: Pnj = null
	for n in get_tree().get_nodes_in_group("pnj"):
		if n is Pnj and n.minijeu == "champ":
			leon = n
	_verifier(leon != null, "Léon lance le mini-jeu du champ")
	if leon != null:
		var rejouer := {"choix": false}
		Etat.choix_demande.connect(func(_n, _l, _o): rejouer["choix"] = true, CONNECT_ONE_SHOT)
		leon.parler(joueur)
		await get_tree().process_frame
		_verifier(rejouer["choix"] and not jeu.en_cours, "reparler à Léon propose « Rejouer ? » sans relancer le jeu d'office")
		Etat.choix_fait.emit(1)   # « Pas maintenant »
		Etat.en_dialogue = false   # (la vraie boîte de choix du monde s'était ouverte : on la ferme à la main)
		await get_tree().process_frame
		_verifier(not jeu.en_cours, "« Pas maintenant » ne relance pas le jeu")

	# --- CONCOURS D'ŒUFS (ferme) : les poules pondent, on ramasse en marchant dessus, fin de partie avec ruban ---
	var ferme := _ecran(monde, "Ferme")
	_verifier(ferme != null, "l'écran de la ferme existe")
	joueur.global_position = ferme.global_position + Vector2(18 * 16, 9 * 16)
	await get_tree().create_timer(0.3).timeout
	var oeufs: MiniOeufs = null
	for n in ferme.get_children():
		if n is MiniOeufs:
			oeufs = n
	_verifier(oeufs != null, "le mini-jeu des œufs est posé à la ferme")
	Etat.minijeu_demande.emit("oeufs")
	await get_tree().create_timer(2.2).timeout
	_verifier(oeufs.en_cours and oeufs._poules.size() == 5, "la partie commence avec 5 poules (%s, %d)" % [oeufs.en_cours, oeufs._poules.size()])
	_verifier(oeufs._oeufs.size() >= 1, "une poule a pondu un œuf (%d)" % oeufs._oeufs.size())
	var oeuf: Array = oeufs._oeufs[0]
	joueur.global_position = ferme.to_global(oeuf[0].position)
	await get_tree().create_timer(0.2).timeout
	_verifier(oeufs._score >= 1, "marcher sur un œuf le ramasse (score %d)" % oeufs._score)
	oeufs._score = 25   # on triche pour tester la fin : 25 points = ruban d'argent
	oeufs._temps = MiniOeufs.DUREE - 0.05
	await get_tree().create_timer(0.4).timeout
	_verifier(not oeufs.en_cours and Etat.records.has("oeufs"), "fin de partie : score noté au tableau d'honneur")
	_verifier(Etat.est("ruban_oeufs_argent"), "25 points = ruban d'argent")
	_verifier(get_tree().get_nodes_in_group("poules_oeufs").is_empty(), "les poules du jeu disparaissent à la fin")

	# QUÊTES : récompenses de conversation et objet perdu
	var rubis0 := Etat.rubis
	var graines0 := int(Etat.graines.get("rose", 0))
	var ins0 := Etat.nombre_insignes()
	Etat.appliquer_pose("q_test_rendu,rubis:25,graine:rose:2,insigne_q_test")
	_verifier(Etat.est("q_test_rendu") and Etat.rubis == rubis0 + 25, "pose : drapeau + 25 rubis")
	_verifier(int(Etat.graines.get("rose", 0)) == graines0 + 2, "pose : 2 graines de rose")
	_verifier(Etat.nombre_insignes() == ins0 + 1, "pose : un insigne")
	var riv = monde.get_node("Riviere")
	var perdu: Trouvaille = null
	for n in riv.get_children():
		if n is Trouvaille:
			perdu = n
	_verifier(perdu != null, "la rivière cache le seau d'Anselme")
	if perdu != null:
		await get_tree().process_frame
		_verifier(not perdu.visible, "le seau est invisible tant que la quête n'est pas prise")
		Etat.noter("q_seau_pris")
		await get_tree().process_frame
		_verifier(not perdu.visible, "le seau reste caché tant que la jarre n'est pas retrouvée")
		Etat.noter("q_jarre_trouve")
		await get_tree().process_frame
		_verifier(perdu.visible, "le seau apparaît une fois la jarre retrouvée")
		perdu._sur_corps(joueur)
		_verifier(Etat.est("q_seau_trouve"), "ramasser le seau lève q_seau_trouve")

	# ÉQUIPEMENT et ENNEMIS ANIMÉS
	_verifier(not Etat.a_bottes() and not Etat.a_lame() and Etat.degats() == 1, "au départ : pas de bottes, pas de lame")
	Etat.noter("fragment_droite")
	_verifier(Etat.a_lame() and Etat.degats() == 2, "aile droite = lame aiguisée (2 dégâts)")
	var pro = monde.get_node("Propriete")
	var gob: Ennemi = Ennemi.creer(pro, "gobelin", Vector2(200, 100))
	await get_tree().process_frame
	var pv0 := gob.pv
	gob.frapper()
	_verifier(gob.pv == pv0 - 2, "la lame aiguisée enlève 2 PV (%d -> %d)" % [pv0, gob.pv])
	var gob2: Ennemi = Ennemi.creer(pro, "gobelin", Vector2(300, 100))
	Etat.salle_courante = pro.grille
	joueur.global_position = pro.global_position + Vector2(300, 100 + 12)
	gob2._atk_attente = 0.0
	await get_tree().create_timer(0.3).timeout
	_verifier(gob2._atk > 0.0 or gob2._atk_attente > 0.0, "un gobelin proche lève son arme (attaque annoncée)")
	var n_butin := 0
	gob2._immunite = 0.0
	gob2.pv = 1
	gob2.frapper()
	await get_tree().create_timer(0.3).timeout
	_verifier(gob2._mort and is_instance_valid(gob2), "le gobelin joue sa mort (encore là 0,3 s après)")
	var ancienne = joueur.sprite.sprite_frames
	Etat.poser("armure_doree")
	await get_tree().process_frame
	_verifier(joueur._mystic or joueur._rogue or (joueur.sprite.sprite_frames != ancienne and Ecran.existe("res://Assets/HD/heros_tiny_or_hd.png")), "l'armure dorée change la tenue du héros (pas de tenue dorée pour le héros d'essai Mystic Woods)")
	for i in 5: Etat.poser("insigne_test_%d" % i)
	_verifier(Etat.a_aimant(), "5 insignes = aimant à rubis")

	print("=== TOUT EST BON ===" if _erreurs == 0 else "=== %d ÉCHEC(S) ===" % _erreurs)
	get_tree().quit(1 if _erreurs > 0 else 0)
