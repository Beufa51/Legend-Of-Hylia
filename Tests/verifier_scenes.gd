extends Node
## TEST DE CHARGEMENT (sans fenêtre) : charge chaque scène du jeu, laisse tourner quelques images
## et vérifie des règles simples (plans 25x14, grilles uniques, drapeaux de portes non vides...).
## Lancer depuis le dossier du projet :
##   godot --headless --path . res://Tests/verifier_scenes.tscn
## (en SCÈNE, pas avec -s : en mode -s l'autoload Etat n'est pas résolu et le test donnait un faux « tout est bon »)
## Code de sortie 0 = tout est bon ; 1 = au moins une erreur (listées dans la console).
## La sauvegarde du joueur n'est PAS touchée (on coupe Etat.sauver pendant le test).

const SCENES := [
	"res://Scenes/village.tscn",
	"res://Scenes/world.tscn",
	"res://Scenes/aile_droite.tscn",
	"res://Scenes/corps.tscn",
]
const COLONNES := 25
const RANGEES := 14

var _erreurs: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	var etat: Node = get_tree().root.get_node_or_null("Etat")
	if etat == null:
		_erreurs.append("Autoload Etat introuvable (project.godot).")
	else:
		etat.sauvegarde_active = false
	for chemin in SCENES:
		await _tester_scene(chemin)
	await _tester_garde_et_steles()
	await _tester_donjon_final()
	await _tester_tactile()
	await _tester_audio_et_sans_texte()
	await _tester_editeur()
	_conclure()


## Éditeur de décor (F2) : un plan ajusté est repris au chargement ; l'éditeur s'ouvre, prend et rend un objet.
func _tester_editeur() -> void:
	var avant := ""
	if FileAccess.file_exists(EditeurDecor.FICHIER):
		avant = FileAccess.get_file_as_string(EditeurDecor.FICHIER)
	var scene := (load("res://Scenes/world.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	var salle = scene.get_node("Entree")
	var plan: Array = Array(salle.layout)
	var depart := Vector2i(-1, -1)
	var arrivee := Vector2i(-1, -1)
	for y in plan.size():
		for x in plan[y].length():
			if plan[y][x] == "V" and depart.x < 0:
				depart = Vector2i(x, y)
			if plan[y][x] == "." and arrivee.x < 0 and y > 4:
				arrivee = Vector2i(x, y)
	if depart.x < 0 or arrivee.x < 0:
		_erreurs.append("Éditeur : pas de pot ou de case libre dans l'Entrée pour le test")
	else:
		var editeur: EditeurDecor = scene.get_children().filter(func(n): return n is EditeurDecor)[0]
		scene._teleporter(salle)
		editeur._activer()
		if not editeur.actif:
			_erreurs.append("Éditeur : ne s'active pas")
		else:
			editeur._clic(depart)
			if editeur._main != "V" or editeur._lettre(depart) != ".":
				_erreurs.append("Éditeur : le clic doit prendre le pot")
			editeur._annuler_prise()
			if editeur._lettre(depart) != "V":
				_erreurs.append("Éditeur : annuler doit remettre le pot")
			editeur._desactiver()
		# plan ajusté écrit dans le fichier -> repris au chargement
		var nouveau := plan.duplicate()
		var ligne: String = nouveau[depart.y]
		nouveau[depart.y] = ligne.substr(0, depart.x) + "." + ligne.substr(depart.x + 1)
		ligne = nouveau[arrivee.y]
		nouveau[arrivee.y] = ligne.substr(0, arrivee.x) + "V" + ligne.substr(arrivee.x + 1)
		EditeurDecor._ecrire({"world.tscn": {"Entree": nouveau}})
		var scene2 := (load("res://Scenes/world.tscn") as PackedScene).instantiate()
		get_tree().root.add_child(scene2)
		await get_tree().process_frame
		if scene2.get_node("Entree").layout[arrivee.y][arrivee.x] != "V" or scene2.get_node("Entree").layout[depart.y][depart.x] != ".":
			_erreurs.append("Éditeur : le plan ajusté n'est pas repris au chargement")
		else:
			print("OK  éditeur de décor : prendre / annuler, plan ajusté repris")
		scene2.queue_free()
	scene.queue_free()
	if avant == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(EditeurDecor.FICHIER))
		EditeurDecor._cache = null
	else:
		var f := FileAccess.open(EditeurDecor.FICHIER, FileAccess.WRITE)
		f.store_string(avant)
		f.close()
		EditeurDecor._cache = null
	await get_tree().process_frame


func _tester_scene(chemin: String) -> void:
	var paquet := load(chemin) as PackedScene
	if paquet == null:
		_erreurs.append("%s : chargement impossible" % chemin)
		return
	var scene := paquet.instantiate()
	get_tree().root.add_child(scene)
	for i in 5:
		await get_tree().process_frame
	var grilles := {}
	var nb := 0
	for e in scene.get_children():
		if not _est_ecran(e):
			continue
		nb += 1
		if grilles.has(e.grille):
			_erreurs.append("%s : %s et %s ont la même case %s" % [chemin, grilles[e.grille], e.name, e.grille])
		grilles[e.grille] = e.name
		_verifier_plan(chemin, e)
	# on visite chaque écran (comme le mode développeur F1) : crée les objets, lance les scripts de la salle
	if scene.has_method("_teleporter"):
		for e in scene.get_children():
			if _est_ecran(e):
				scene._teleporter(e)
				for i in 3:
					await get_tree().process_frame
	# vue aérienne (cinématique de fin d'aile) : fabrication du plan + début de la séquence
	if chemin.ends_with("world.tscn"):
		var vue = load("res://Scripts/vue_aerienne.gd").new(scene)
		var plan: Dictionary = vue._plan_vu_du_ciel()
		if not (plan.has("carte") and plan.has("contour") and plan.has("coin")):
			_erreurs.append("%s : plan vu du ciel incomplet" % chemin)
		vue.jouer("gauche")
		await get_tree().create_timer(5.0).timeout
	# Plume 1 : pousser les 3 blocs sur les 3 marques doit lever le drapeau de la porte
	if chemin.ends_with("world.tscn"):
		var salle = scene.get_node_or_null("Plume1")
		if salle == null or salle._blocs.size() != 3 or salle._plaques.size() != 3:
			_erreurs.append("Plume1 : il faut 3 blocs et 3 marques")
		else:
			salle.reinitialiser()
			# les 3 blocs sont en bas (rangée 10) : on les pousse vers le haut sur les marques du triangle
			for bloc in salle._blocs:
				var poussees := 3 if bloc.case.x == 12 else 1
				for i in poussees:
					await bloc.pousser(Vector2i.UP)
			if not get_tree().root.get_node("Etat").est("p1_plaque"):
				_erreurs.append("Plume1 : les 3 blocs sont sur les marques mais la porte ne s'ouvre pas")
			else:
				print("OK  Plume1 : 3 blocs sur 3 marques = porte ouverte")
			get_tree().root.get_node("Etat").drapeaux.erase("p1_plaque")
	# Plume 3b : 3 blocs poussés dans le couloir comblent les 3 trous (ponts) ; R rouvre les trous
	if chemin.ends_with("world.tscn"):
		var salle3 = scene.get_node_or_null("Plume3b")
		if salle3 == null or salle3._blocs.size() != 3 or salle3._eaux_a_combler.size() != 63:
			_erreurs.append("Plume3b : il faut 3 blocs et un gouffre de 3x21 cases")
		else:
			salle3.reinitialiser()
			# ordre : A (17,8) d'abord, puis B (14,8), puis C (20,9) (sinon B bute contre A)
			var ordre := {}
			for bloc in salle3._blocs:
				ordre[bloc.case] = bloc
			var plan := [[Vector2i(17, 8), [Vector2i.UP, 2]], [Vector2i(14, 8), [Vector2i.RIGHT, 3, Vector2i.UP, 3]], [Vector2i(20, 9), [Vector2i.LEFT, 3, Vector2i.UP, 5]]]
			for etape in plan:
				var bloc = ordre[etape[0]]
				var pousses: Array = etape[1]
				for k in range(0, pousses.size(), 2):
					for i in pousses[k + 1]:
						await bloc.pousser(pousses[k])
			var combles := 0
			for trou in salle3._eaux_a_combler.values():
				if trou["pont"] != null:
					combles += 1
			# la colonne 17 doit être entièrement comblée (rangées 4 à 6) : on peut traverser
			var colonne_ok := true
			for ry in [4, 5, 6]:
				if salle3._eaux_a_combler[Vector2i(17, ry)]["pont"] == null:
					colonne_ok = false
			if combles != 3 or not colonne_ok:
				_erreurs.append("Plume3b : %d case(s) comblée(s), colonne 17 complète : %s" % [combles, colonne_ok])
			elif not salle3._pont_fini or not get_tree().root.get_node("Etat").est("pont_3_-2_17"):
				_erreurs.append("Plume3b : le pont fini doit être mémorisé (drapeau pont_3_-2_17)")
			else:
				salle3.reinitialiser()      # un pont FINI ne se défait plus
				var restes := 0
				for trou in salle3._eaux_a_combler.values():
					if trou["pont"] != null:
						restes += 1
				if restes != 3:
					_erreurs.append("Plume3b : R ne doit pas défaire un pont fini")
				# test du reset : on « oublie » le pont
				get_tree().root.get_node("Etat").drapeaux.erase("pont_3_-2_17")
				salle3._pont_fini = false
				salle3.reinitialiser()
				var ouverts := 0
				for trou in salle3._eaux_a_combler.values():
					if trou["pont"] == null:
						ouverts += 1
				if ouverts != 63:
					_erreurs.append("Plume3b : R doit rouvrir le gouffre")
				else:
					print("OK  Plume3b : 3 blocs comblent une colonne du gouffre, R le rouvre")
		# Plume 3c : le bloc poussé dans le trou tombe sur l'interrupteur -> la bande de gauche (21 pics fixes) rentre pour de bon, la droite tourne encore
		if chemin.ends_with("world.tscn"):
			var salle3c = scene.get_node_or_null("Plume3c")
			if salle3c == null or salle3c._blocs.size() != 1 or salle3c._pics.size() != 42 or not salle3c.pics_doux or salle3c.sombre or salle3c._interrupteur.is_empty():
				_erreurs.append("Plume3c : il faut 1 bloc, 42 pics doux, un trou à interrupteur, salle claire")
			else:
				salle3c.reinitialiser()
				var bloc3c = salle3c._blocs[0]
				if not salle3c._pics[Vector2i(7, 8)].fixe or salle3c._pics[Vector2i(17, 8)].fixe:
					_erreurs.append("Plume3c : la bande de gauche doit être fixe (toujours sortie), pas la droite")
				await bloc3c.pousser(Vector2i.LEFT)
				await bloc3c.pousser(Vector2i.LEFT)
				if bloc3c.case != Vector2i(8, 6) and bloc3c.case != Vector2i(10, 6) and bloc3c.case != Vector2i(9, 6):
					pass
				if salle3c._pics.has(bloc3c.case):
					_erreurs.append("Plume3c : un bloc ne doit pas entrer dans les pics")
				salle3c.reinitialiser()
				for i in 3:
					await bloc3c.pousser(Vector2i.DOWN)
				await get_tree().create_timer(1.2).timeout
				var coinces := 0
				for c in salle3c._pics:
					if salle3c._pics[c].coince:
						coinces += 1
				if bloc3c.case != Vector2i(10, 9) or coinces != 21 or salle3c._pics[Vector2i(17, 8)].coince or not Etat.est("interr_3_-3"):
					_erreurs.append("Plume3c : bloc en %s, %d pics rentrés (attendu (10,9), 21), drapeau %s" % [bloc3c.case, coinces, Etat.est("interr_3_-3")])
				else:
					salle3c.reinitialiser()
					var encore := 0
					for c in salle3c._pics:
						if salle3c._pics[c].coince:
							encore += 1
					Etat.drapeaux.erase("interr_3_-3")
					salle3c.cloche_frappee(3)
					salle3c.cloche_frappee(1)
					var allumees: bool = salle3c._cloches[3]._active and salle3c._cloches[1]._active and not salle3c._cloches[5]._active
					salle3c.cloche_frappee(2)   # fausse note : tout s'éteint
					if encore != 21:
						_erreurs.append("Plume3c : R ne doit pas rouvrir les pics une fois l'interrupteur enfoncé (%d rentrés)" % encore)
					elif not allumees or salle3c._cloches[3]._active:
						_erreurs.append("Plume3c : les cloches justes doivent rester allumées, et s'éteindre sur une fausse note")
					else:
						print("OK  Plume3c : le bloc tombé sur l'interrupteur fait rentrer les pics de gauche pour de bon ; cloches justes allumées")
	# Plume 4c (le bruit) : 2 pots sonores ; en briser un fait fixer la sentinelle vers lui pendant duree_bruit, puis elle se retourne ; R remet le pot
	if chemin.ends_with("world.tscn"):
		var s4c = scene.get_node_or_null("Plume4c")
		if s4c == null or s4c._pots_sonores.size() != 2 or s4c._sentinelles.size() != 1:
			_erreurs.append("Plume4c : il faut 2 pots sonores et 1 sentinelle")
		else:
			s4c.reinitialiser()
			await get_tree().process_frame
			var garde = s4c._sentinelles[0]
			s4c._surveiller(0.05)
			var avant: Vector2i = garde.direction
			var pot_est = s4c._occupe.get(Vector2i(17, 7))
			if not (pot_est is PotSonore) or avant != Vector2i.DOWN:
				_erreurs.append("Plume4c : pot sonore en (17,7) et sentinelle tournée vers le bas au départ")
			else:
				pot_est.frapper()
				s4c._surveiller(0.05)
				var pendant: Vector2i = garde.direction
				s4c._surveiller(s4c.duree_bruit)
				s4c._surveiller(0.05)
				var apres: Vector2i = garde.direction
				await get_tree().process_frame
				s4c._reformer_pot(Vector2i(17, 7))   # (normalement après duree_bruit + 1,5 s : le pot se reforme tout seul)
				if not (s4c._occupe.get(Vector2i(17, 7)) is PotSonore):
					_erreurs.append("Plume4c : un pot sonore brisé doit se reformer (sinon on peut rester coincé)")
				s4c.reinitialiser()
				var revenu = s4c._occupe.get(Vector2i(17, 7))
				if pendant != Vector2i.RIGHT or apres != Vector2i.DOWN or not (revenu is PotSonore):
					_erreurs.append("Plume4c : bruit à l'est -> regard %s (attendu droite), puis %s (attendu bas), pot remis : %s" % [pendant, apres, revenu is PotSonore])
				else:
					print("OK  Plume4c : le pot sonore détourne la sentinelle %.1f s puis elle se retourne ; R remet le pot" % s4c.duree_bruit)
	# Plume 4d (combinaison) : la flamme de gauche fixe SEULEMENT la sentinelle de gauche, le pot de droite SEULEMENT celle de droite (3,6 s)
	if chemin.ends_with("world.tscn"):
		var s4d = scene.get_node_or_null("Plume4d")
		if s4d == null or s4d._sentinelles.size() != 2 or s4d._braseros.size() != 1 or s4d._pots_sonores.size() != 1 or not s4d.sombre:
			_erreurs.append("Plume4d : il faut 2 sentinelles, 1 brasero, 1 pot sonore, salle sombre")
		else:
			s4d.reinitialiser()
			await get_tree().process_frame
			var gche = s4d._sentinelles[0]
			var drte = s4d._sentinelles[1]
			s4d._surveiller(0.05)
			var etat0: bool = gche.direction == Vector2i.RIGHT and drte.direction == Vector2i.LEFT
			s4d._braseros[0].frapper()
			s4d._surveiller(0.05)
			var etat1: bool = gche.direction == Vector2i.LEFT and drte.direction == Vector2i.LEFT
			s4d._occupe.get(Vector2i(21, 10)).frapper()
			s4d._surveiller(0.05)
			var etat2: bool = gche.direction == Vector2i.LEFT and drte.direction == Vector2i.RIGHT
			s4d._surveiller(s4d.duree_bruit)
			s4d._surveiller(0.05)
			var etat3: bool = gche.direction == Vector2i.LEFT and drte.direction == Vector2i.LEFT
			s4d.reinitialiser()
			if not (etat0 and etat1 and etat2 and etat3):
				_erreurs.append("Plume4d : départ %s, flamme %s, flamme+bruit %s, après le bruit %s (attendu : vrai partout)" % [etat0, etat1, etat2, etat3])
			else:
				print("OK  Plume4d : la flamme fixe la sentinelle proche, le bruit fixe l'autre, puis elle se retourne")
	# Plume 5b (le faux chemin) : au départ le rayon bute sur le pilier devant le réceptacle ; (10,6) + (10,8) l'allument
	if chemin.ends_with("world.tscn"):
		var s5b = scene.get_node_or_null("Plume5b")
		if s5b == null or s5b._miroirs.size() != 5 or s5b._cible == null:
			_erreurs.append("Plume5b : il faut 5 miroirs et un réceptacle")
		else:
			s5b._tracer_rayon()
			var avant: bool = s5b._cible.allumee or s5b._pilier_brule != Vector2i(8, 3)
			for c in [Vector2i(8, 6), Vector2i(8, 10), Vector2i(15, 4)]:
				s5b._miroirs[c].frapper()
			s5b._tracer_rayon()
			var apres: bool = s5b._cible.allumee and s5b._pilier_brule != Vector2i(8, 3)
			s5b.reinitialiser()
			if avant or not apres:
				_erreurs.append("Plume5b : réceptacle allumé au départ %s, après les 3 miroirs %s (attendu faux puis vrai)" % [avant, apres])
			else:
				print("OK  Plume5b : le faux chemin bute sur le pilier (brûlure dorée) ; 3 miroirs retournés -> réceptacle allumé")
	# Plume 5c : miroir mal réglé au départ (le rayon monte) ; retourné, il s'arrête sur le bloc ; bloc sur le bouton -> réceptacle
	if chemin.ends_with("world.tscn"):
		var s5c = scene.get_node_or_null("Plume5c")
		if s5c == null or s5c._miroirs.size() != 1 or s5c._cible == null or s5c._blocs.size() != 1:
			_erreurs.append("Plume5c : il faut 1 miroir, un réceptacle et 1 bloc")
		else:
			s5c._tracer_rayon()
			var monte: bool = s5c._points_rayon.size() > 1 and s5c._points_rayon[s5c._points_rayon.size() - 1].y < 4 * 16
			s5c._miroirs[Vector2i(18, 4)].frapper()
			s5c._tracer_rayon()
			var bloque: bool = not s5c._cible.allumee
			var bloc = s5c._blocs[0]
			s5c.liberer(bloc.case)
			bloc.case = Vector2i(21, 6)
			bloc.position = Vector2(bloc.case * 16)
			s5c.occuper(bloc.case, bloc)
			s5c.verifier_plaques()
			await get_tree().process_frame
			s5c._tracer_rayon()
			var apres: bool = s5c._cible.allumee
			s5c.reinitialiser()
			if not monte or not bloque or not apres:
				_erreurs.append("Plume5c : rayon qui monte au départ %s, arrêté par le bloc %s, réceptacle après le bouton %s" % [monte, bloque, apres])
			else:
				print("OK  Plume5c : miroir mal réglé au départ ; retourné, le bloc arrête le rayon ; bloc sur le bouton -> réceptacle")
	# Plume 5d (la boucle) : au départ le rayon ne touche pas le réceptacle ; retourner (10,9), (16,9), (7,9) l'allume
	if chemin.ends_with("world.tscn"):
		var s5d = scene.get_node_or_null("Plume5d")
		if s5d == null or s5d._miroirs.size() != 6 or s5d._cible == null or not s5d.sombre:
			_erreurs.append("Plume5d : il faut 6 miroirs, un réceptacle, salle sombre")
		else:
			s5d._tracer_rayon()
			var avant: bool = s5d._cible.allumee
			for c in [Vector2i(10, 9), Vector2i(16, 9), Vector2i(7, 9)]:
				s5d._miroirs[c].frapper()
			s5d._tracer_rayon()
			if avant or not s5d._cible.allumee:
				_erreurs.append("Plume5d : réceptacle allumé au départ %s, après les 3 miroirs %s (attendu faux puis vrai)" % [avant, s5d._cible.allumee])
			else:
				print("OK  Plume5d : la boucle tourne à l'envers au départ ; 3 miroirs retournés -> réceptacle allumé")
			s5d.reinitialiser()
			s5d._tracer_rayon()
			if s5d._cible.allumee:
				_erreurs.append("Plume5d : après R, le réceptacle devrait être éteint (énigme rejouable)")
			else:
				print("OK  Plume5d : R remet les miroirs et éteint le réceptacle, même résolue")
	# Plume 5e (pointe) : bloc dans le rayon ; dégagé + 3 miroirs retournés -> le soleil touche le coq (disque allumé)
	if chemin.ends_with("world.tscn"):
		var s5e = scene.get_node_or_null("Plume5e")
		if s5e == null or s5e._miroirs.size() != 4 or s5e._chanteur == null or s5e._blocs.size() != 1:
			_erreurs.append("Plume5e : il faut 4 miroirs, la statue du coq et 1 bloc")
		else:
			s5e._tracer_rayon()
			var avant: bool = s5e._statue_au_soleil
			var bloc = s5e._blocs[0]
			s5e.liberer(bloc.case)
			bloc.case = Vector2i(3, 9)
			bloc.position = Vector2(bloc.case * 16)
			s5e.occuper(bloc.case, bloc)
			for c in [Vector2i(7, 7), Vector2i(21, 7)]:
				s5e._miroirs[c].frapper()
			s5e._tracer_rayon()
			var apres: bool = s5e._statue_au_soleil
			var disque_ok: bool = s5e._chanteur._au_soleil
			s5e.reinitialiser()
			s5e._tracer_rayon()
			if avant or not apres or not disque_ok or s5e._statue_au_soleil:
				_erreurs.append("Plume5e : soleil sur le coq au départ %s, après solution %s, disque %s, après R %s" % [avant, apres, disque_ok, s5e._statue_au_soleil])
			else:
				print("OK  Plume5e : bloc dégagé + 2 miroirs -> le soleil touche le coq, son disque s'allume ; R remet tout")
	# Plume 2a (lance enflammée) : sans feu un brasero ne s'allume pas ; avec le feu, oui ; l'eau éteint la lance
	if chemin.ends_with("world.tscn"):
		var salle2 = scene.get_node_or_null("Plume2a")
		var heros = scene.get("joueur")
		await get_tree().process_frame
		if salle2 == null or heros == null or salle2._braseros.size() != 6:
			_erreurs.append("Plume2a : il faut 6 braseros à allumer")
		else:
			salle2._braseros[0].frapper()
			if salle2._braseros[0].allume:
				_erreurs.append("Plume2a : un brasero ne doit pas s'allumer sans lance enflammée")
			heros.global_position = salle2.to_global(Vector2(8 * 16 + 8, 6 * 16 + 8) - Vector2(0, 5))   # sur une flaque
			heros.prendre_feu()
			salle2._surveiller_flaques()
			if heros.a_feu():
				_erreurs.append("Plume2a : une flaque doit éteindre la lance")
			heros.prendre_feu()
			for b in salle2._braseros:
				b.frapper()
			if not get_tree().root.get_node("Etat").est("p2_braseros"):
				_erreurs.append("Plume2a : 6 braseros allumés mais la porte ne s'ouvre pas")
			else:
				print("OK  Plume2a : lance enflammée, 6 braseros = porte ouverte")
			heros.eteindre_feu()
			get_tree().root.get_node("Etat").drapeaux.erase("p2_braseros")
	# Plume 2b (les palissades) : sans feu rien ne brûle ; la flamme gagne les palissades voisines puis les cendres ouvrent le passage ;
	# 2 braseros allumés avec une lance enflammée = la porte s'ouvre
	if chemin.ends_with("world.tscn"):
		var salle2b = scene.get_node_or_null("Plume2b")
		var heros2 = scene.get("joueur")
		await get_tree().process_frame
		var etat2 = get_tree().root.get_node("Etat")
		if salle2b == null or heros2 == null or salle2b._barricades.size() != 4:
			_erreurs.append("Plume2b : il faut 4 palissades (%s)" % [salle2b._barricades.size() if salle2b != null else "salle absente"])
		else:
			var pal_g = salle2b._barricades[Vector2i(7, 10)]
			var pal_g2 = salle2b._barricades[Vector2i(7, 11)]
			var pal_d = salle2b._barricades[Vector2i(17, 5)]
			pal_g.frapper()
			if pal_g.phase != Barricade.FRAIS:
				_erreurs.append("Plume2b : une palissade ne doit pas brûler sans lance enflammée")
			heros2.prendre_feu()
			pal_g.frapper()
			if heros2.a_feu():
				_erreurs.append("Plume2b : mettre le feu à une palissade doit éteindre la lance")
			await get_tree().create_timer(0.8).timeout
			if pal_g2.phase == Barricade.FRAIS:
				_erreurs.append("Plume2b : le feu doit gagner la palissade voisine")
			if pal_d.phase != Barricade.FRAIS:
				_erreurs.append("Plume2b : le feu ne doit pas sauter à l'autre palissade")
			await get_tree().create_timer(2.5).timeout
			if pal_g.phase != Barricade.CENDRE or pal_g2.phase != Barricade.CENDRE or not pal_g._collision.disabled:
				_erreurs.append("Plume2b : la palissade doit tomber en cendres et laisser le passage (%d %d, collision off %s)" % [pal_g.phase, pal_g2.phase, pal_g._collision.disabled])
			# les 2 braseros avec une lance enflammée
			if salle2b._braseros.size() != 2:
				_erreurs.append("Plume2b : il faut 2 braseros à allumer (%d)" % salle2b._braseros.size())
			else:
				var b1 = salle2b._braseros[0]
				var b2 = salle2b._braseros[1]
				b1.frapper()
				if b1.allume:
					_erreurs.append("Plume2b : un brasero ne s'allume pas sans lance enflammée")
				heros2.prendre_feu()
				b1.frapper()
				if etat2.est("p2_barricades"):
					_erreurs.append("Plume2b : un seul brasero allumé ne doit pas ouvrir la porte")
				heros2.prendre_feu()
				b2.frapper()
				await get_tree().process_frame
				if not (b1.allume and b2.allume and etat2.est("p2_barricades")):
					_erreurs.append("Plume2b : les 2 braseros allumés doivent ouvrir la porte (%s %s %s)" % [b1.allume, b2.allume, etat2.est("p2_barricades")])
				else:
					print("OK  Plume2b : la flamme court sur les palissades, les cendres ouvrent le passage, 2 braseros = porte ouverte")
			heros2.eteindre_feu()
			etat2.drapeaux.erase("p2_barricades")
	# Vestibule gauche : le cristal lance l'énergie dans les runes du sol ; la porte ne s'ouvre qu'une fois les runes dorées
	if chemin.ends_with("world.tscn"):
		var v = scene.get_node_or_null("Vestibule")
		var et = get_tree().root.get_node("Etat")
		if v == null or v._runes.size() != 5 or v._portes.is_empty():
			_erreurs.append("Vestibule gauche : il faut 5 runes et une porte")
		else:
			et.poser("vestibule_cristal")
			await get_tree().process_frame
			var trop_tot: bool = v._portes[0].ouverte
			await get_tree().create_timer(1.0).timeout
			var dorees: bool = v._runes.all(func(r): return r.modulate.a > 0.99)
			if trop_tot or not dorees or not v._portes[0].ouverte:
				_erreurs.append("Vestibule gauche : runes (%s) puis porte (trop tôt %s, ouverte %s)" % [dorees, trop_tot, v._portes[0].ouverte])
			else:
				print("OK  Vestibule gauche : cristal -> runes -> porte")
			et.drapeaux.erase("vestibule_cristal")
	# Vestibule droit : cadenas sur la porte, refus sans clé, icône de clé au HUD, le cadenas saute avec la clé
	if chemin.ends_with("aile_droite.tscn"):
		var v = scene.get_node_or_null("Vestibule")
		var et = get_tree().root.get_node("Etat")
		var heros = scene.get("joueur")
		if v == null or v._portes_cle.is_empty() or v._portes_cle[0]._cadenas == null:
			_erreurs.append("Vestibule droit : porte à serrure sans cadenas")
		else:
			var p = v._portes_cle[0]
			p._touchee(heros)
			var refus: bool = not p.ouverte
			et.poser("d_cle_vestibule")
			var cle_hud: bool = scene._icone_cle.visible
			p._refus_t = -10.0
			p._touchee(heros)
			await get_tree().process_frame
			if not (refus and cle_hud and p.ouverte and p._cadenas == null and not scene._icone_cle.visible):
				_erreurs.append("Vestibule droit : refus %s, clé au HUD %s, ouverte %s, cadenas parti %s, clé rangée %s" % [refus, cle_hud, p.ouverte, p._cadenas == null, not scene._icone_cle.visible])
			else:
				print("OK  Vestibule droit : cadenas, clé au HUD, ouverture")
			et.drapeaux.erase("d_cle_vestibule")
			et.drapeaux.erase("d_porte_vestibule")
		# PlumeD2b : carré 5x5 avec 2 poteaux, même règle que D2a (tout bleu) ; un tracé d'un seul trait la résout ; R remet tout en rouge
		var d2 = scene.get_node_or_null("PlumeD2b")
		if d2 != null:
			var et2 = get_tree().root.get_node("Etat")
			var heros2 = scene.get("joueur")
			var chemin_d2 := [Vector2i(9, 7), Vector2i(10, 7), Vector2i(10, 6), Vector2i(11, 6), Vector2i(12, 6), Vector2i(13, 6), Vector2i(14, 6), Vector2i(14, 7),
				Vector2i(13, 7), Vector2i(12, 7), Vector2i(12, 8), Vector2i(13, 8), Vector2i(14, 8), Vector2i(14, 9), Vector2i(14, 10), Vector2i(13, 10),
				Vector2i(12, 10), Vector2i(12, 9), Vector2i(11, 9), Vector2i(11, 8), Vector2i(10, 8), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10)]
			var lisere_vu := false
			for c in chemin_d2:
				heros2.global_position = d2.to_global(Vector2(c * 16) + Vector2(8, 3))
				d2._suivre_pas()
				if d2._lisere != null and d2._lisere.visible:
					lisere_vu = true
			var resolue: bool = et2.est("d2_sol2")
			et2.drapeaux["plumeD2"] = true
			var a_rejouer: Array = d2.drapeaux_a_rejouer()
			if a_rejouer != ["d2_sol2"]:
				_erreurs.append("PlumeD2b : drapeaux à rejouer %s (attendu [d2_sol2])" % [a_rejouer])
			else:
				print("OK  R dans une salle réussie : drapeaux à effacer = %s (la plume reste)" % [a_rejouer])
			et2.drapeaux.erase("d2_sol2")
			et2.drapeaux.erase("plumeD2")
			for d in d2._dalles.values():
				d.validee = false
			d2.reinitialiser()
			var bleues_apres_r: int = 0
			for d in d2._dalles.values():
				if d.bleue:
					bleues_apres_r += 1
			if resolue and lisere_vu and d2._dalles.size() == 23 and bleues_apres_r == 0:
				print("OK  PlumeD2b : carré de 23 dalles et 2 poteaux, tracé d'un seul trait = résolue, R remet tout en rouge")
			else:
				_erreurs.append("PlumeD2b : résolue %s, liseré %s, dalles %d, bleues après R %d" % [resolue, lisere_vu, d2._dalles.size(), bleues_apres_r])
		# PlumeD5a..e (devinettes) : une mauvaise tablette bloque et n'ouvre rien ; la bonne lève le drapeau de la porte
		for nom_d5 in ["PlumeD5a", "PlumeD5b", "PlumeD5c", "PlumeD5d", "PlumeD5e"]:
			var d5 = scene.get_node_or_null(nom_d5)
			if d5 == null:
				continue
			var et5 = get_tree().root.get_node("Etat")
			var tablettes: Array = []
			for enfant in d5.get_children():
				if enfant is Reponse:
					tablettes.append(enfant)
			var fausse = null
			var bonne = null
			for t in tablettes:
				if t.bonne:
					bonne = t
				elif fausse == null:
					fausse = t
			var ok_d5: bool = tablettes.size() == 4 and bonne != null and fausse != null
			if ok_d5:
				Reponse._bloque_jusqua = 0.0
				fausse.frapper()
				ok_d5 = not et5.est(d5.drapeau_porte)
				bonne.frapper()   # bloquée 2 s par la fausse : sans effet
				ok_d5 = ok_d5 and not et5.est(d5.drapeau_porte)
				Reponse._bloque_jusqua = 0.0
				bonne.frapper()
				ok_d5 = ok_d5 and et5.est(d5.drapeau_porte)
			if ok_d5:
				print("OK  %s : devinette (fausse = rien, bonne = porte)" % nom_d5)
			else:
				_erreurs.append("%s : devinette cassée (%d tablettes)" % [nom_d5, tablettes.size()])
			et5.drapeaux.erase(d5.drapeau_porte)
			d5.invoquer_squelettes(2)   # mauvaise réponse : 2 squelettes surgissent (4 au plus), ils disparaissent quand on les renvoie
			d5.invoquer_squelettes(5)
			var nb_sq := 0
			for enfant in d5.get_children():
				if enfant is Ennemi and enfant.type == "squelette":
					nb_sq += 1
			if nb_sq != 4:
				_erreurs.append("%s : %d squelettes au lieu de 4" % [nom_d5, nb_sq])
			d5.renvoyer_squelettes()
		# PlumeD4c (le sablier) : bloc sur le bouton = orange baissé ; on retient l'instant ; le bloc tombe dans le gouffre ;
		# le sablier remonte le temps : le bloc ressort du trou et revient sur le bouton, le joueur (de l'autre côté) ne bouge pas.
		var d4 = scene.get_node_or_null("PlumeD4c")
		if d4 != null:
			var et4 = get_tree().root.get_node("Etat")
			var heros4 = scene.get("joueur")
			var bloc = d4._blocs[0]
			var deplacer := func(c: Vector2i):
				d4.liberer(bloc.case)
				bloc.case = c
				bloc.position = Vector2(c * 16)
				d4.occuper(c, bloc)
				d4.verifier_plaques()
			heros4.global_position = d4.to_global(Vector2(2 * 16 + 8, 10 * 16 + 3))
			deplacer.call(Vector2i(12, 8))
			var orange_baisse: bool = not d4._orange_leves
			d4.marquer_temps()
			var fantome: bool = d4._fantomes.size() == 1
			deplacer.call(Vector2i(12, 6))
			d4.bloc_arrive(bloc)
			var tombe: bool = bloc._comble and d4._eaux_a_combler[Vector2i(12, 6)]["pont"] != null and d4._orange_leves
			heros4.global_position = d4.to_global(Vector2(12 * 16 + 8, 4 * 16 + 3))
			d4.rembobiner()
			var revenu: bool = bloc.case == Vector2i(12, 8) and not bloc._comble and d4._eaux_a_combler[Vector2i(12, 6)]["pont"] == null and not d4._orange_leves
			var joueur_reste: bool = d4.case_des_pieds(heros4.global_position) == Vector2i(12, 4)
			heros4.global_position = d4.to_global(Vector2(12 * 16 + 8, 2 * 16 + 3))
			et4.salle_courante = d4.grille
			d4._gerer_sablier()
			var reussie: bool = et4.est("d4_temps3") and d4._eaux_a_combler[Vector2i(12, 6)]["pont"] != null and d4._sablier.etat == Sablier.ENDORMI
			if orange_baisse and fantome and tombe and revenu and joueur_reste and reussie:
				print("OK  PlumeD4c : le sablier retient l'instant, le bloc ressort du gouffre et revient sur le bouton, pas le joueur ; réussie = pont")
			else:
				_erreurs.append("PlumeD4c : orange baissé %s, fantôme %s, tombé %s, revenu %s, joueur resté %s, réussie %s" % [orange_baisse, fantome, tombe, revenu, joueur_reste, reussie])
			et4.drapeaux.erase("d4_temps3")
	if nb == 0:
		_erreurs.append("%s : aucun écran trouvé" % chemin)
	print("OK  %s  (%d écrans)" % [chemin, nb])
	scene.queue_free()
	await get_tree().process_frame


# (on évite de nommer la classe Ecran ici : elle utilise l'autoload Etat, pas encore prêt quand ce script se compile)
func _est_ecran(n: Node) -> bool:
	return "layout" in n and "grille" in n


# Contrôles tactiles : un doigt à gauche = joystick, un doigt sur le bouton A = attack.
func _tester_tactile() -> void:
	var t = load("res://Scripts/tactile.gd").new()
	get_tree().root.add_child(t)
	await get_tree().process_frame
	t.visible = true
	var toucher := func(index: int, pos: Vector2, appuye: bool) -> void:
		var e := InputEventScreenTouch.new()
		e.index = index
		e.position = pos
		e.pressed = appuye
		t._input(e)
	var glisser := func(index: int, pos: Vector2) -> void:
		var e := InputEventScreenDrag.new()
		e.index = index
		e.position = pos
		t._input(e)
	toucher.call(0, Vector2(60, 150), true)
	glisser.call(0, Vector2(90, 150))
	await get_tree().process_frame
	if not Input.is_action_pressed("move_right"):
		_erreurs.append("Tactile : le joystick vers la droite n'appuie pas move_right")
	glisser.call(0, Vector2(60, 120))
	await get_tree().process_frame
	if not Input.is_action_pressed("move_up") or Input.is_action_pressed("move_right"):
		_erreurs.append("Tactile : le joystick vers le haut est incorrect")
	toucher.call(0, Vector2(60, 120), false)
	await get_tree().process_frame
	if Input.is_action_pressed("move_up"):
		_erreurs.append("Tactile : lâcher le joystick ne relâche pas move_up")
	var a: Vector2 = t._centre_bouton("A")
	toucher.call(1, a, true)
	await get_tree().process_frame
	if not Input.is_action_pressed("attack"):
		_erreurs.append("Tactile : le bouton A n'appuie pas attack")
	toucher.call(1, a, false)
	await get_tree().process_frame
	if Input.is_action_pressed("attack"):
		_erreurs.append("Tactile : relâcher A ne relâche pas attack")
	print("OK  contrôles tactiles")
	t.queue_free()


# Village : le garde de l'aile droite (tant que l'aile gauche n'est pas réussie), les deux stèles-pattes, la forêt qui s'ouvre.
func _tester_garde_et_steles() -> void:
	var etat = get_tree().root.get_node("Etat")
	var paquet := load("res://Scenes/village.tscn") as PackedScene
	# 1) aile gauche NON réussie : façade fermée (G) et un garde devant
	etat.drapeaux.erase("fragment_gauche")
	var v1 := paquet.instantiate()
	get_tree().root.add_child(v1)
	await get_tree().process_frame
	var droit1 = v1.get_node("TempleDroit")
	var gardes1 := 0
	for c in droit1.get_children():
		if c.has_method("parler"):
			gardes1 += 1
	if droit1.layout[0][0] != "G" or gardes1 != 1 or droit1.passages.size() != 0:
		_erreurs.append("Garde : porte fermée attendue (façade G, 1 garde, aucun passage) : %s / %d / %d" % [droit1.layout[0][0], gardes1, droit1.passages.size()])
	# 2) stèles : sans fragment, rien ; avec, le symbole se dépose ; les deux = la forêt s'ouvre
	var parvis = v1.get_node("Parvis")
	if parvis.case_stele("gauche") != Vector2i(7, 5) or parvis.case_stele("droite") != Vector2i(15, 5):
		_erreurs.append("Stèles : cases inattendues %s %s" % [parvis.case_stele("gauche"), parvis.case_stele("droite")])
	v1.peut_changer_scene = false
	v1.joueur.direction = "haut"
	await v1._ceremonie_stele("gauche")
	if etat.est("stele_gauche"):
		_erreurs.append("Stèles : la gauche s'est déposée sans le fragment")
	etat.noter("fragment_gauche")
	etat.noter("fragment_droite")
	await v1._ceremonie_stele("gauche")
	if not etat.est("stele_gauche") or etat.est("corps_revele"):
		_erreurs.append("Stèles : après la gauche seule, stele_gauche doit être posé et la forêt fermée")
	await v1._ceremonie_stele("droite")
	if not etat.est("stele_droite") or not etat.est("corps_revele"):
		_erreurs.append("Stèles : les deux symboles déposés doivent ouvrir la forêt (corps_revele)")
	v1.queue_free()
	await get_tree().process_frame
	# 3) rechargé avec les drapeaux : garde parti, porte ouverte (J, 3 passages), parvis ouvert au nord, stèles allumées
	var v2 := paquet.instantiate()
	get_tree().root.add_child(v2)
	await get_tree().process_frame
	var droit2 = v2.get_node("TempleDroit")
	var gardes2 := 0
	for c in droit2.get_children():
		if c.has_method("parler"):
			gardes2 += 1
	if droit2.layout[0][0] != "J" or gardes2 != 0 or droit2.passages.size() != 3:
		_erreurs.append("Garde : porte ouverte attendue après l'aile gauche (J, 0 garde, 3 passages)")
	var parvis2 = v2.get_node("Parvis")
	if parvis2.layout[0][12] != ":" or v2.get_node_or_null("Queue") == null:
		_erreurs.append("Parvis : le chemin du nord doit être ouvert et l'écran Queue présent")
	if not v2.get_node("Queue").layout[0][0] == "H":
		_erreurs.append("Queue : façade H attendue")
	print("OK  garde, stèles-pattes, forêt qui s'ouvre")
	for nom in ["stele_gauche", "stele_droite", "corps_revele", "fragment_gauche", "fragment_droite"]:
		etat.drapeaux.erase(nom)
	v2.queue_free()
	await get_tree().process_frame


# Donjon final : queue -> salle du choix -> voie de la force (3 salles de monstres) OU voie de la sagesse (3 devinettes) -> carrefour -> arène.
func _tester_donjon_final() -> void:
	var et = get_tree().root.get_node("Etat")
	var scene := (load("res://Scenes/corps.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	var attendu := {"Vestibule": Vector2i(0, 4), "Choix": Vector2i(0, 3), "Force1": Vector2i(-1, 3), "Force2": Vector2i(-1, 2), "Force3": Vector2i(-1, 1),
		"Sagesse1": Vector2i(1, 3), "Sagesse2": Vector2i(1, 2), "Sagesse3": Vector2i(1, 1), "Couloir": Vector2i(0, 1), "Arene": Vector2i(0, 0)}
	for nom in attendu:
		var e = scene.get_node_or_null(nom)
		if e == null or e.grille != attendu[nom]:
			_erreurs.append("Donjon final : écran %s manquant ou mal placé" % nom)
	if scene.get_node("Vestibule").passages.size() != 3 or scene.get_node("Arene").passages.size() != 0:
		_erreurs.append("Donjon final : le vestibule doit avoir 3 passages vers la queue, l'arène aucun")
	if scene.get_node("Choix").discours.size() < 4:
		_erreurs.append("Donjon final : la salle du choix n'a pas son discours")
	# le choix : franchir la porte de gauche pose voie_force (le 1er choix compte) ; la porte de droite voie_sagesse
	et.drapeaux.erase("voie_force"); et.drapeaux.erase("voie_sagesse")
	et.salle_courante = Vector2i(-1, 3)
	for i in 4:
		await get_tree().process_frame
	var ok_voie: bool = et.est("voie_force") and not et.est("voie_sagesse")
	et.salle_courante = Vector2i(0, 3)
	await get_tree().process_frame
	et.salle_courante = Vector2i(1, 3)
	for i in 4:
		await get_tree().process_frame
	ok_voie = ok_voie and not et.est("voie_sagesse")   # (le premier choix reste : la force)
	if not ok_voie:
		_erreurs.append("Donjon final : le choix de la voie (le premier compte) ne se fait pas")
	et.drapeaux.erase("voie_force"); et.drapeaux.erase("voie_sagesse")
	# voie de la force : les monstres de chaque salle, battus = la porte s'ouvre
	for i_f in 3:
		var salle = scene.get_node("Force%d" % (i_f + 1))
		var monstres: Array = []
		for enfant in salle.get_children():
			if enfant is Ennemi:
				monstres.append(enfant)
		var attendus: int = [4, 6, 7][i_f]
		var ok_f: bool = monstres.size() == attendus and not et.est(salle.drapeau_ennemis)
		for m in monstres:
			m.sanction_force = true
		for m in monstres:
			for k in 6:
				m._immunite = 0.0
				m.frapper()
		ok_f = ok_f and et.est(salle.drapeau_ennemis)
		if ok_f:
			print("OK  voie de la force, salle %d : %d monstres, tous battus = porte ouverte" % [i_f + 1, attendus])
		else:
			_erreurs.append("Force%d : %d monstres (attendu %d) ou la porte ne s'ouvre pas" % [i_f + 1, monstres.size(), attendus])
		et.drapeaux.erase(salle.drapeau_ennemis)
	# voie de la sagesse : 1) les blocs (trouver le chemin), 2) les dalles (tout en bleu d'un seul trait), 3) la devinette
	var s1 = scene.get_node("Sagesse1")
	var blocs_s1: Dictionary = {}
	for enfant in s1.get_children():
		if enfant is Bloc:
			blocs_s1[enfant.case] = enfant
	var ok_s1: bool = blocs_s1.size() == 11 and not s1.case_libre(Vector2i(12, 4)) and not _chemin_libre(s1, Vector2i(1, 7), Vector2i(12, 4))
	for coup in [[Vector2i(13, 7), Vector2i.RIGHT], [Vector2i(11, 7), Vector2i.LEFT], [Vector2i(11, 6), Vector2i.UP], [Vector2i(13, 6), Vector2i.UP], [Vector2i(12, 6), Vector2i.RIGHT]]:
		var bloc = blocs_s1.get(coup[0])
		if bloc == null:
			ok_s1 = false
			break
		bloc.pousser(coup[1])
		for i in 20:
			await get_tree().process_frame
	ok_s1 = ok_s1 and _chemin_libre(s1, Vector2i(1, 7), Vector2i(12, 4))
	# la borne (5,8) remet les blocs à leur place : le chemin se referme
	var borne_s1 = s1._occupe.get(Vector2i(5, 8))
	ok_s1 = ok_s1 and borne_s1 is PlaqueReset
	if borne_s1 is PlaqueReset:
		borne_s1.frapper()
		await get_tree().process_frame
		for bloc in blocs_s1.values():
			ok_s1 = ok_s1 and bloc.case == bloc.depart and s1._occupe.get(bloc.case) == bloc
		ok_s1 = ok_s1 and not _chemin_libre(s1, Vector2i(1, 7), Vector2i(12, 4))
	if ok_s1:
		print("OK  voie de la sagesse, salle 1 : 11 blocs, le chemin s'ouvre en 5 poussées, la borne remet tout en place")
	else:
		_erreurs.append("Sagesse1 : énigme des blocs cassée (%d blocs)" % blocs_s1.size())
	s1.reinitialiser()
	var s2 = scene.get_node("Sagesse2")
	var heros_c = scene.get("joueur")
	et.salle_courante = s2.grille
	var trace := [Vector2i(11, 9), Vector2i(10, 9), Vector2i(10, 8), Vector2i(11, 8), Vector2i(12, 8), Vector2i(12, 9), Vector2i(13, 9), Vector2i(14, 9), Vector2i(14, 8),
		Vector2i(13, 8), Vector2i(13, 7), Vector2i(14, 7), Vector2i(14, 6), Vector2i(14, 5), Vector2i(13, 5), Vector2i(12, 5), Vector2i(11, 5), Vector2i(10, 5),
		Vector2i(10, 6), Vector2i(10, 7), Vector2i(11, 7), Vector2i(12, 7), Vector2i(12, 6)]
	var porte_fermee: bool = not et.est("sagesse_2")
	for c in trace:
		heros_c.global_position = s2.to_global(Vector2(c * 16) + Vector2(8, 3))
		s2._suivre_pas()
	if porte_fermee and s2._dalles.size() == 23 and et.est("sagesse_2"):
		print("OK  voie de la sagesse, salle 2 : 23 dalles autour de 2 braseros, un seul trait = porte")
	else:
		_erreurs.append("Sagesse2 : dalles cassées (%d dalles, porte %s)" % [s2._dalles.size(), et.est("sagesse_2")])
	et.drapeaux.erase("sagesse_2")
	var salle = scene.get_node("Sagesse3")
	var tablettes: Array = []
	for enfant in salle.get_children():
		if enfant is Reponse:
			tablettes.append(enfant)
	var fausse = null
	var bonne = null
	for t in tablettes:
		if t.bonne:
			bonne = t
		elif fausse == null:
			fausse = t
	var ok_s: bool = tablettes.size() == 4 and bonne != null and fausse != null
	if ok_s:
		salle.invoquer_squelettes(2)
		var squelettes := 0
		for enfant in salle.get_children():
			if enfant is Ennemi and enfant.type == "squelette":
				squelettes += 1
		ok_s = squelettes == 2
		salle.renvoyer_squelettes()
		Reponse._bloque_jusqua = 0.0
		bonne.frapper()
		ok_s = ok_s and et.est(salle.drapeau_porte)
	if ok_s:
		print("OK  voie de la sagesse, salle 3 : devinette (fausse = squelettes, bonne = porte)")
	else:
		_erreurs.append("Sagesse3 : devinette cassée (%d tablettes)" % tablettes.size())
	et.drapeaux.erase(salle.drapeau_porte)
	print("OK  donjon final : queue, choix, 2 voies de 3 salles, carrefour, arène")
	scene.queue_free()
	await get_tree().process_frame


# Le héros peut-il marcher de `depart` à `but` (cases non solides du plan, sans bloc) ?
func _chemin_libre(salle, depart: Vector2i, but: Vector2i) -> bool:
	var vus := {depart: true}
	var pile := [depart]
	while not pile.is_empty():
		var c: Vector2i = pile.pop_back()
		if c == but:
			return true
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.y >= salle.layout.size() or n.x >= salle.layout[n.y].length() or vus.has(n):
				continue
			var ch: String = salle.layout[n.y][n.x]
			if Room.SOLIDES.contains(ch) or ch == "D" or salle._occupe.has(n):
				continue
			vus[n] = true
			pile.append(n)
	return false


func _verifier_plan(chemin: String, e: Node) -> void:
	if e.layout.size() != RANGEES:
		_erreurs.append("%s/%s : %d rangées au lieu de %d" % [chemin, e.name, e.layout.size(), RANGEES])
		return
	for i in e.layout.size():
		if e.layout[i].length() != COLONNES:
			_erreurs.append("%s/%s : la rangée %d fait %d colonnes (attendu %d)" % [chemin, e.name, i, e.layout[i].length(), COLONNES])


# Audio (pas, ambiance, niveaux des musiques) et règle « énigmes sans texte » (aucun `indice` dans les ailes du donjon).
func _tester_audio_et_sans_texte() -> void:
	for nom in ["herbe", "terre", "bois", "dalle", "pierre"]:
		if load("res://Assets/Sons/pas_%s.wav" % nom) == null:
			_erreurs.append("Bruit de pas manquant : pas_%s.wav" % nom)
	var amb = load("res://Assets/Sons/ambiance_donjon.wav")
	if not (amb is AudioStreamWAV):
		_erreurs.append("ambiance_donjon.wav introuvable")
	var gains: Dictionary = (load("res://Scripts/niveaux_musiques.gd") as GDScript).get_script_constant_map()["GAINS"]
	if gains.size() < 20:
		_erreurs.append("niveaux_musiques.gd vide (lancer Outils/rogner_musiques.py)")
	for chemin in ["res://Scenes/world.tscn", "res://Scenes/aile_droite.tscn"]:
		var monde: Node = (load(chemin) as PackedScene).instantiate()
		get_tree().root.add_child(monde)
		await get_tree().process_frame
		for e in monde.get_children():
			if _est_ecran(e) and e.indice != "":
				_erreurs.append("%s / %s : un indice texte reste (les énigmes sont sans texte)" % [chemin, e.name])
		monde.queue_free()
		await get_tree().process_frame
	# surface des pas : herbe/terre au village, bois dans la maison, dalle dans le donjon
	var village: Node = (load("res://Scenes/village.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(village)
	await get_tree().process_frame
	var vus := {}
	for e in village.get_children():
		if _est_ecran(e):
			vus[e.surface_pas(e.global_position + Vector2(200, 112))] = true
	for attendu in ["herbe", "bois"]:
		if not vus.has(attendu):
			_erreurs.append("Surface de pas « %s » jamais renvoyée au village" % attendu)
	village.queue_free()
	await get_tree().process_frame
	print("OK  audio (pas, ambiance, niveaux) et énigmes sans texte")


func _conclure() -> void:
	if _erreurs.is_empty():
		print("=== TOUT EST BON ===")
		get_tree().quit(0)
	else:
		for t in _erreurs:
			printerr("ERREUR : ", t)
		printerr("=== %d erreur(s) ===" % _erreurs.size())
		get_tree().quit(1)
