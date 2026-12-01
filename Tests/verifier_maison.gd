extends Node
## Test de la BOUTIQUE de Rosine et de la MAISON À DÉCORER (malle, menu déco, peinture, jardin, graines, sauvegarde).
## Lancer : godot --headless --path . res://Tests/verifier_maison.tscn   (code de sortie 0 = tout est bon)

var _erreurs := 0


func _menu_ouvert() -> MenuListe:
	for n in get_tree().current_scene.get_children():
		if n is MenuListe:
			return n
	return null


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


func _index(id: String) -> int:
	for i in Etat.decors.size():
		if Etat.decors[i]["id"] == id:
			return i
	return -1


func _ready() -> void:
	Etat.sauvegarde_active = false
	Etat.decors = []
	Etat.drapeaux.erase("decors_init")
	Etat.drapeaux.erase("maison_agrandie")
	Etat.drapeaux.erase(Decors.DRAPEAU_MAISON)
	Etat.drapeaux.erase("terrain_nettoye")
	Etat.rubis = 100
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(0.5).timeout
	var joueur = monde.joueur
	# --- la maison à vendre : refus faute de rubis, puis achat ---
	var achat: AchatMaison = null
	for n in monde.get_children():
		if n is AchatMaison:
			achat = n
	_verifier(achat != null, "l'achat de la maison existe dans le monde")
	var etat_choix := {"demande": false}
	var propriete: Ecran = _ecran(monde, "Propriete")
	var monstres: Array = propriete.get_children().filter(func(n): return n is Ennemi)
	_verifier(monstres.size() == 6, "6 monstres squattent la propriété (%d)" % monstres.size())
	Etat.choix_demande.connect(func(_n, _l, _o): etat_choix["demande"] = true)
	# 1) le terrain est infesté : le vendeur ne vend pas encore
	Etat.rubis = 250
	Etat.minijeu_demande.emit("maison")
	_verifier(not etat_choix["demande"], "monstres encore là : le vendeur ne propose rien (prix absurde)")
	# 2) un monstre : 2 coups de lance (le 2e après l'immunité), il lâche des rubis
	var premier: Ennemi = monstres[0]
	var pv0 := premier.pv
	premier.frapper()
	_verifier(premier.pv == pv0 - 1, "un coup de lance blesse le monstre (%d -> %d)" % [pv0, premier.pv])
	# 3) on les bat tous : le terrain est nettoyé
	for m in monstres:
		if is_instance_valid(m):
			for k in 4:
				m._immunite = 0.0
				m.frapper()
	await get_tree().create_timer(0.5).timeout
	_verifier(Etat.est("terrain_nettoye"), "tous les monstres battus : le terrain est nettoyé")
	var butins := propriete.get_children().filter(func(n): return n is Butin)
	_verifier(butins.size() >= 6, "les monstres lâchent des rubis (%d)" % butins.size())
	# 4) refus faute de rubis, puis achat
	Etat.rubis = 100
	Etat.en_dialogue = false
	Etat.minijeu_demande.emit("maison")
	_verifier(etat_choix["demande"], "terrain nettoyé : le vendeur propose la maison")
	Etat.choix_fait.emit(0)
	Etat.dialogue_fini.emit()
	await get_tree().create_timer(0.2).timeout
	_verifier(not Etat.est(Decors.DRAPEAU_MAISON) and Etat.rubis == 100, "100 rubis : trop peu, la maison n'est pas achetée")
	Etat.rubis = 250
	Etat.en_dialogue = false   # (la vraie boîte de choix du monde s'était ouverte : on la ferme à la main)
	Etat.decors = [{"id": "chaise", "x": 9, "y": 9}, {"id": "tonneau", "x": 16, "y": 7}, {"id": "pot", "x": 13, "y": 5}, {"id": "table_ronde", "x": 7, "y": 8}]
	Etat.minijeu_demande.emit("maison")
	Etat.choix_fait.emit(0)
	Etat.dialogue_fini.emit()
	await get_tree().create_timer(0.5).timeout
	_verifier(Etat.est(Decors.DRAPEAU_MAISON) and Etat.rubis == 250 - Decors.PRIX_MAISON, "250 rubis : la maison est achetée (%d rubis restants)" % Etat.rubis)
	for d in Etat.decors:
		_verifier(d["x"] == -1, "les anciens meubles sont rangés dans la malle")
	Etat.decors = [{"id": "chaise", "x": 9, "y": 9}, {"id": "tonneau", "x": 16, "y": 7}, {"id": "pot", "x": 13, "y": 5}, {"id": "table_ronde", "x": 7, "y": 8}]
	Etat.rubis = 400
	var maison: Interieur = _ecran(monde, "InterieurMaisonOuest")
	maison.poser_decors()
	_verifier(maison != null and maison.decorable, "la maison achetée est décorable")
	_verifier(maison._malle != null, "la malle à décors existe")
	var heros_maison: Interieur = _ecran(monde, "InterieurHeros")
	_verifier(heros_maison != null and not heros_maison.decorable and heros_maison._malle == null, "la maison du héros n'est plus décorable (ni malle)")
	_verifier(maison._calque_decors.get_child_count() > 0, "les décors sont dessinés")

	# --- boutique ---
	var boutique: Boutique = null
	for n in monde.get_children():
		if n is Boutique:
			boutique = n
	_verifier(boutique != null, "la boutique existe au village")
	Etat.minijeu_demande.emit("boutique")
	await get_tree().process_frame
	_verifier(boutique._ouverte and Etat.en_dialogue and Etat.en_menu, "Rosine ouvre la boutique (joueur figé)")
	boutique._choix = boutique._articles().find("armoire")
	boutique._acheter()
	_verifier(Etat.rubis == 400 - Decors.CATALOGUE["armoire"]["prix"] and Decors.nombre("armoire") == 1, "acheter l'armoire : rubis payés (%d), armoire dans la malle" % Etat.rubis)
	var avant := Etat.rubis
	boutique._acheter()
	_verifier(Etat.rubis == avant and Decors.nombre("armoire") == 1, "une 2e armoire est refusée (maximum atteint)")
	Etat.rubis = 3
	boutique._choix = boutique._articles().find("lit_bleu")
	boutique._acheter()
	_verifier(Etat.rubis == 3 and Decors.nombre("lit_bleu") == 0, "trop cher : refusé")
	boutique.fermer()
	await get_tree().create_timer(0.3).timeout
	_verifier(not Etat.en_dialogue and not Etat.en_menu, "on quitte la boutique, le joueur reprend la main")

	# --- mode décoration ---
	joueur.global_position = maison.global_position + Vector2(12 * 16 + 8, 9 * 16 + 3)
	await get_tree().create_timer(0.3).timeout
	maison.ouvrir_decoration()
	await get_tree().process_frame
	var deco: Decoration = null
	for n in maison.get_children():
		if n is Decoration:
			deco = n
	_verifier(deco != null and Etat.en_menu, "un coup de lance sur la malle ouvre le mode décoration")
	var ia := _index("armoire")
	_verifier(deco._main == ia, "on a en main l'armoire qui attendait dans la malle")
	_verifier(not maison.peut_poser(ia, Vector2i(20, 9)), "refusé : sur la malle")
	_verifier(not maison.peut_poser(ia, Vector2i(3, 6)), "refusé : dans le mur")
	_verifier(not maison.peut_poser(ia, Vector2i(12, 8)), "refusé : devant la porte")
	deco._curseur = Vector2i(12, 6)
	_verifier(maison.peut_poser(ia, deco._curseur), "permis : au milieu de la pièce")
	deco._action()
	_verifier(Etat.decors[ia]["x"] == 12 and Etat.decors[ia]["y"] == 6 and deco._main == -1, "l'armoire est posée")
	var corps := maison._calque_decors.get_children().filter(func(n): return n is StaticBody2D)
	_verifier(corps.size() >= 4, "les meubles posés bloquent le passage (%d corps)" % corps.size())
	var ic := _index("chaise")
	deco._curseur = Vector2i(9, 9)
	deco._action()
	_verifier(deco._main == ic and Etat.decors[ic]["x"] == -1, "on prend la chaise sous le curseur")
	deco._curseur = Vector2i(13, 9)
	deco._fermer()
	await get_tree().create_timer(0.3).timeout
	_verifier(Etat.decors[ic]["x"] == 9 and Etat.decors[ic]["y"] == 9, "en quittant, la chaise tenue retourne à sa place")
	_verifier(not Etat.en_dialogue and not Etat.en_menu, "le joueur reprend la main")

	# --- on ne s'enferme jamais : un mur de meubles entre la porte et le reste est refusé ---
	var mur := {Vector2i(11, 10): true, Vector2i(12, 10): true, Vector2i(13, 10): true, Vector2i(11, 11): true, Vector2i(13, 11): true}
	_verifier(not maison._vitales_atteignables(mur), "un mur de meubles autour de la porte est détecté (on ne s'enferme pas)")
	_verifier(maison._vitales_atteignables({}), "maison vide : tout est atteignable")

	# --- graines (boutique) ---
	Etat.rubis = 50
	Etat.minijeu_demande.emit("boutique")
	await get_tree().process_frame
	boutique._choix = boutique._articles().find("graine:navet")
	boutique._acheter()
	boutique._acheter()
	boutique.fermer()
	await get_tree().create_timer(0.3).timeout
	_verifier(int(Etat.graines.get("navet", 0)) == 2 and Etat.rubis == 50 - 2 * Jardin.CULTURES["navet"]["prix"], "2 graines de navet achetées (%d rubis restants)" % Etat.rubis)

	# --- le jardin de la propriété ---
	var jardin: Jardin = null
	for n in propriete.get_children():
		if n is Jardin:
			jardin = n
	_verifier(jardin != null and jardin.get_child_count() == 42, "le jardin a 42 parcelles")
	var parcelle = jardin.get_child(0)
	var cle: String = parcelle.cle()
	parcelle.frapper()
	_verifier(Etat.jardin.has(cle) and Etat.jardin[cle]["etat"] == "labouree", "un coup de lance laboure la parcelle")
	parcelle._attente = 0.0
	parcelle.frapper()
	await get_tree().process_frame
	var menu_terre := _menu_ouvert()
	_verifier(menu_terre != null and menu_terre.entrees.size() == 3, "un coup de lance sur la terre labourée ouvre un MENU (planter / herbe / laisser)")
	_verifier(Etat.jardin[cle]["etat"] == "labouree" and int(Etat.graines.get("navet", 0)) == 2, "rien n'est planté tant qu'on n'a pas choisi")
	menu_terre._choix = 0
	menu_terre.valider()
	await get_tree().create_timer(0.3).timeout
	_verifier(Etat.jardin[cle]["etat"] == "plantee" and int(Etat.graines.get("navet", 0)) == 1, "une graine est plantée (il en reste 1)")
	_verifier(not parcelle.mure() and parcelle.progres() >= 0.0, "la plante vient d'être plantée : pas mûre")
	Etat.jardin[cle]["t"] = Jardin.maintenant() - 1000.0   # le temps passe (même jeu fermé)
	_verifier(parcelle.mure(), "après assez de temps la plante est mûre")
	parcelle._attente = 0.0
	var rubis_avant := Etat.rubis
	parcelle.frapper()
	_verifier(Etat.jardin[cle]["etat"] == "labouree", "récolte : la parcelle redevient labourée")
	var recoltes := propriete.get_children().filter(func(n): return n is Butin and n._garanti)
	_verifier(recoltes.size() > 0, "la récolte fait jaillir des rubis qui ne disparaissent pas (%d)" % recoltes.size())
	var valeur := 0
	for b in recoltes:
		valeur += Butin.GEMMES[b._genre][1]
	_verifier(valeur == Jardin.CULTURES["navet"]["gain"], "la récolte vaut bien %d rubis (%d)" % [Jardin.CULTURES["navet"]["gain"], valeur])
	for b in recoltes:
		b._age = 100.0   # bien plus que la vie d'un rubis ordinaire
	await get_tree().process_frame
	_verifier(recoltes.all(func(b): return is_instance_valid(b)), "une récolte laissée par terre ne s'efface pas")
	for b in recoltes:
		b.queue_free()   # l'écran se décharge avant le ramassage : le rubis est compté quand même
	await get_tree().process_frame
	_verifier(Etat.rubis == rubis_avant + valeur, "une récolte non ramassée est comptée quand l'écran se décharge (%d -> %d)" % [rubis_avant, Etat.rubis])
	Etat.graines.clear()
	var parcelle2 = jardin.get_child(1)
	parcelle2.frapper()
	parcelle2._attente = 0.0
	parcelle2.frapper()
	await get_tree().process_frame
	var menu_herbe := _menu_ouvert()
	_verifier(menu_herbe != null and menu_herbe.entrees.size() == 2, "sans graines : le menu ne propose que « remettre en herbe » et « laisser »")
	menu_herbe._choix = 0
	menu_herbe.valider()
	await get_tree().create_timer(0.3).timeout
	_verifier(not Etat.jardin.has(parcelle2.cle()), "« remettre en herbe » : la parcelle redevient de l'herbe")
	# --- les FLEURS de décor ---
	Etat.graines["rose"] = 1
	var parcelle3 = jardin.get_child(2)
	parcelle3.frapper()
	parcelle3._attente = 0.0
	parcelle3.frapper()
	await get_tree().process_frame
	var menu_rose := _menu_ouvert()
	_verifier(menu_rose != null and menu_rose.entrees.size() == 3, "graine de rose possédée : menu de la terre")
	menu_rose._choix = 0
	menu_rose.valider()
	await get_tree().create_timer(0.3).timeout
	_verifier(Etat.jardin[parcelle3.cle()]["graine"] == "rose" and Etat.graines.get("rose", 0) == 0, "la rose est plantée")
	Etat.jardin[parcelle3.cle()]["t"] = Jardin.maintenant() - 1000.0
	parcelle3._attente = 0.0
	var vases := Decors.nombre("vase_fleurs")
	parcelle3.frapper()
	await get_tree().process_frame
	var menu_fleur := _menu_ouvert()
	_verifier(menu_fleur != null and menu_fleur.entrees.size() == 3, "une fleur épanouie ne se récolte pas toute seule : menu (cueillir / arracher / laisser)")
	_verifier(Etat.jardin[parcelle3.cle()]["etat"] == "plantee", "la fleur reste fleurie tant qu'on ne choisit pas")
	menu_fleur._choix = 0
	menu_fleur.valider()
	await get_tree().create_timer(0.3).timeout
	_verifier(Decors.nombre("vase_fleurs") == vases + 1, "un bouquet est dans la malle")
	_verifier(Etat.jardin[parcelle3.cle()]["etat"] == "labouree", "la terre est libre après la cueillette")
	for id in Jardin.ORDRE_FLEURS:
		_verifier(Jardin.est_fleur(id) and Ecran.existe("res://Assets/HD/jardin_%s_%d.png" % [id, Jardin.stades(id) - 1]), "image de la fleur %s" % id)

	# --- les décors MURAUX (accrochés au mur, jamais au sol) ---
	Etat.decors.append({"id": "horloge", "x": -1, "y": -1})
	var ih := Etat.decors.size() - 1
	_verifier(maison.peut_poser(ih, Vector2i(8, 3)), "l'horloge s'accroche au mur du haut")
	_verifier(not maison.peut_poser(ih, Vector2i(8, 6)), "l'horloge ne se pose pas au milieu de la pièce")
	_verifier(not maison.peut_poser(ih, Vector2i(6, 3)), "pas sur une fenêtre")
	_verifier(not maison.peut_poser(ih, Vector2i(3, 3)), "pas dans l'angle du mur de côté")
	Etat.decors[ih]["x"] = 8
	Etat.decors[ih]["y"] = 3
	Etat.decors.append({"id": "carte", "x": -1, "y": -1})
	var ic2 := Etat.decors.size() - 1
	_verifier(not maison.peut_poser(ic2, Vector2i(7, 3)), "pas sur un autre décor mural")
	maison.poser_decors()
	_verifier(maison._calque_murs.get_child_count() == 1, "le décor mural est dessiné sur le mur")
	# une vieille sauvegarde : tableau posé au sol -> rangé dans la malle
	Etat.decors.append({"id": "tableau_coq", "x": 10, "y": 8})
	maison._ranger_murs_mal_places()
	_verifier(Etat.decors[Etat.decors.size() - 1]["x"] == -1, "un décor mural posé au sol (ancienne sauvegarde) retourne dans la malle")
	Etat.decors.resize(Etat.decors.size() - 3)
	maison.poser_decors()

	# --- peinture et menu déco ---
	Etat.peinture = {"murs": 3, "sol": 2}
	maison.appliquer_peinture()
	_verifier(maison._sprites_murs.size() > 0 and maison._sprites_murs[0].material != null, "les murs sont repeints (shader)")
	_verifier(maison._sprites_sol.size() > 0 and maison._sprites_sol[0].material != null, "le sol est repeint")
	Etat.peinture = {"murs": 0, "sol": 0}
	maison.appliquer_peinture()
	_verifier(maison._sprites_murs[0].material == null, "peinture « bois naturel » : plus de shader")
	maison.ouvrir_menu_deco()
	await get_tree().process_frame
	var menu: MenuListe = null
	for n in maison.get_children():
		if n is MenuListe:
			menu = n
	_verifier(menu != null and menu.entrees.size() == 4, "le menu déco propose 4 choix")
	if menu != null:
		menu.fermer()
	await get_tree().create_timer(0.4).timeout
	_verifier(not Etat.en_dialogue, "le menu déco se referme")

	# --- sauvegarde : les décors reviennent en entiers ---
	var f := FileAccess.open("user://test_decors.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"drapeaux": [], "decors": [{"id": "chaise", "x": 9.0, "y": 9.0}, {"id": "inconnu", "x": 1, "y": 1}], "graines": {"navet": 2.0, "inconnue": 3}, "jardin": {"3,4": {"etat": "plantee", "graine": "carotte", "t": 1000.5}}, "peinture": {"murs": 4.0, "sol": 1.0}, "version": 2}))
	f.close()
	Etat.charger("user://test_decors.json")
	DirAccess.remove_absolute("user://test_decors.json")
	_verifier(Etat.decors.size() == 1 and typeof(Etat.decors[0]["x"]) == TYPE_INT, "décors relus de la sauvegarde (entiers, inconnus ignorés)")
	_verifier(Etat.graines == {"navet": 2}, "graines relues de la sauvegarde (inconnues ignorées)")
	_verifier(Etat.jardin.has("3,4") and Etat.jardin["3,4"]["graine"] == "carotte" and Etat.peinture["murs"] == 4 and Etat.peinture["sol"] == 1, "jardin et peinture relus de la sauvegarde")

	print("=== TOUT EST BON ===" if _erreurs == 0 else "=== %d ÉCHEC(S) ===" % _erreurs)
	get_tree().quit(1 if _erreurs > 0 else 0)
