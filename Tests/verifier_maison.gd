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
	_verifier(deco._grille != null and is_instance_valid(deco._grille), "la malle s'ouvre en grille d'images dès l'entrée dans le mode")
	deco._prendre_sorte("armoire")
	await get_tree().process_frame
	_verifier(deco._main == ia and deco._grille == null, "on choisit l'armoire dans la grille : elle est en main")
	_verifier(not maison.peut_poser(ia, Vector2i(20, 9)), "refusé : sur la malle")
	_verifier(not maison.peut_poser(ia, Vector2i(1, 6)), "refusé : dans le mur")
	_verifier(not maison.peut_poser(ia, Vector2i(12, 11)), "refusé : devant la porte")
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

	# --- tourner un meuble, et poser un petit objet SUR une table ---
	Etat.decors.append({"id": "table_ronde", "x": 14, "y": 8})
	Etat.decors.append({"id": "vase_fleurs", "x": -1, "y": -1})
	Etat.decors.append({"id": "chaise", "x": -1, "y": -1})
	var it := Etat.decors.size() - 3
	var iv := Etat.decors.size() - 2
	var ich := Etat.decors.size() - 1
	maison.poser_decors()
	_verifier(maison.peut_poser(iv, Vector2i(14, 8)) and maison.soulevement_pour("vase_fleurs", Vector2i(14, 8)) > 0, "un vase peut se poser sur la table ronde (il est soulevé)")
	_verifier(maison.peut_poser(ich, Vector2i(14, 8)) == false, "une chaise ne se pose pas sur une table")
	Etat.decors[iv]["x"] = 14
	Etat.decors[iv]["y"] = 8
	maison.poser_decors()
	_verifier(maison.hauteur_sur_table(iv) > 0 and maison.decor_en(Vector2i(14, 8)) == iv, "le vase est sur la table et se choisit avant elle")
	_verifier(not maison._cases_decors(-1).has(Vector2i(14, 7)), "un objet sur la table n'occupe pas le sol")
	_verifier(maison.objets_sur(it) == [iv], "la table sait ce qu'elle porte")
	Etat.decors[iv]["r"] = 1
	maison.poser_decors()
	_verifier(Decors.rot(Etat.decors[iv]) == 1 and Decors.vue(Etat.decors[iv]["id"], 1)["flip"], "le meuble peut être tourné (retourné)")
	Etat.decors.remove_at(ich)
	Etat.decors.remove_at(iv)
	Etat.decors.remove_at(it)
	maison.poser_decors()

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
	# ARROSAGE : une plante qui pousse s'arrose d'un coup de lance (avance de 15 %, terre humide)
	parcelle._attente = 0.0
	Etat.graines["navet"] = 1
	var cle_a: String = jardin.get_child(3).cle()
	var pa = jardin.get_child(3)
	pa.frapper()
	pa._attente = 0.0
	pa.frapper()
	await get_tree().process_frame
	var menu_a := _menu_ouvert()
	menu_a._choix = 0
	menu_a.valider()
	await get_tree().create_timer(0.3).timeout
	var progres0: float = pa.progres()
	pa._attente = 0.0
	pa.frapper()
	_verifier(pa.humide() and pa.progres() > progres0 + 0.1, "un coup de lance arrose : la terre est humide et la plante avance (%.2f -> %.2f)" % [progres0, pa.progres()])
	var arr: int = int(Etat.jardin[cle_a]["arr"])
	pa._attente = 0.0
	pa.frapper()
	_verifier(int(Etat.jardin[cle_a]["arr"]) == arr, "terre encore humide : pas de 2e arrosage (on voit le temps restant)")
	Etat.jardin[cle_a]["t"] = Jardin.maintenant() - 1000.0
	# RÉCOLTE EN ZONE : 3 voisines mûres cueillies d'un coup, légumes dans le SAC
	Etat.graines.clear()
	Etat.recoltes.clear()
	for k in [1, 6, 7]:
		Etat.jardin[jardin.get_child(k).cle()] = {"etat": "plantee", "graine": "carotte", "t": Jardin.maintenant() - 1000.0}
	Etat.jardin[jardin.get_child(6).cle()]["graine"] = "navet"
	var rubis_av := Etat.rubis
	parcelle._attente = 0.0
	Etat.jardin[cle] = {"etat": "plantee", "graine": "navet", "t": Jardin.maintenant() - 1000.0}
	parcelle.frapper()
	_verifier(Etat.rubis == rubis_av, "la récolte ne donne plus de rubis tout de suite")
	_verifier(int(Etat.recoltes.get("navet", 0)) >= 1 and Etat.recoltes.size() >= 1, "les légumes vont dans le sac (%s)" % str(Etat.recoltes))
	var total_sac := 0
	for id in Etat.recoltes:
		total_sac += int(Etat.recoltes[id])
	_verifier(total_sac >= 3, "une récolte en zone cueille plusieurs parcelles d'un coup (%d)" % total_sac)
	_verifier(Etat.jardin[cle]["etat"] == "labouree", "récolte : la parcelle redevient labourée")
	# une récolte garantie (rubis) ne disparaît pas
	var rubis_avant := Etat.rubis
	var b := Butin.creer(propriete, Vector2(100, 100), "vert", true)
	b._age = 100.0
	await get_tree().process_frame
	_verifier(is_instance_valid(b), "un butin garanti ne s'efface pas")
	b.queue_free()
	await get_tree().process_frame
	_verifier(Etat.rubis == rubis_avant + 1, "un butin garanti non ramassé est compté quand l'écran se décharge")
	# VENTE au rayon « Vendre mes récoltes »
	Etat.recoltes = {"navet": 2}
	Etat.rubis = 0
	Etat.minijeu_demande.emit("boutique")
	await get_tree().process_frame
	boutique._rayon = Boutique.RAYONS.size() - 1
	boutique._choix = 0
	_verifier(boutique._articles() == ["recolte:navet"], "le rayon vente montre le sac")
	boutique._acheter()
	_verifier(Etat.rubis == Jardin.CULTURES["navet"]["gain"] and int(Etat.recoltes.get("navet", 0)) == 1, "vendre un navet : +%d rubis, 1 reste dans le sac" % Jardin.CULTURES["navet"]["gain"])
	boutique.fermer()
	await get_tree().create_timer(0.3).timeout
	# COMMANDES : « a_navet_3 » et « prend: »
	Etat.recoltes = {"navet": 3}
	_verifier(Etat.est("a_navet_3") and not Etat.est("a_navet_4") and Etat.est("a_navet_3&!zzz") and not Etat.est("a_navet_3&zzz"), "conditions « a_x_n » et « & »")
	Etat.appliquer_pose("prend:navet:3,rubis:10")
	_verifier(Etat.recoltes.is_empty(), "livrer : les navets quittent le sac")
	# LIT : dormir rend les cœurs, sauve et arrose le jardin
	var cle_l: String = jardin.get_child(30).cle()
	Etat.jardin[cle_l] = {"etat": "plantee", "graine": "carotte", "t": Jardin.maintenant() - 10.0}
	var p_avant: float = jardin.get_child(30).progres()
	var heros_l := get_tree().get_first_node_in_group("joueur")
	heros_l.coeurs = 1
	maison._au_reveil()
	_verifier(heros_l.coeurs == heros_l.coeurs_max(), "dormir : tous les cœurs reviennent")
	_verifier(jardin.get_child(30).progres() > p_avant + 0.15 and jardin.get_child(30).humide(), "dormir : le jardin a bu pendant la nuit")
	Etat.decors.append({"id": "lit_bleu", "x": 8, "y": 7})
	maison.poser_decors()
	var lit_actif := maison._calque_decors.get_children().filter(func(n): return n is DecorActif)
	_verifier(lit_actif.size() == 1, "le lit posé réagit au coup de lance (DecorActif)")
	Etat.decors.pop_back()
	maison.poser_decors()
	# COMMANDES d'Odette (village ouest)
	var odette: Pnj = null
	for n in get_tree().get_nodes_in_group("pnj"):
		if n.nom_affiche == "Cuisinière Odette":
			odette = n
	_verifier(odette != null, "Odette existe au village ouest")
	if odette != null:
		Etat.recoltes = {}
		var v1: Dictionary = odette._version_courante()
		_verifier("odette1" == v1["pose"], "1re rencontre : elle passe sa commande (3 navets)")
		Etat.noter("odette1")
		_verifier("TROIS NAVETS" in odette._version_courante()["texte"][0], "sans navets : elle rappelle la commande")
		Etat.recoltes = {"navet": 3}
		_verifier("prend:navet:3" in odette._version_courante()["pose"], "avec 3 navets : elle les prend et paie")
		Etat.recoltes = {}
		Etat.drapeaux.erase("odette1")
	Etat.graines.clear()
	var parcelle2 = jardin.get_child(1)   # (déjà labourée par la récolte en zone)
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
	Etat.graines.clear()
	Etat.graines["rose"] = 1
	var parcelle3 = jardin.get_child(20)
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
	Etat.decors.append({"id": "fenetre_nue", "x": -1, "y": -1})
	var ifen := Etat.decors.size() - 1
	_verifier(maison.peut_poser(ifen, Vector2i(6, 2)), "une fenêtre se pose en haut du mur")
	_verifier(not maison.peut_poser(ifen, Vector2i(6, 3)), "une fenêtre ne se pose pas plus bas (sa base repose sur le lambris)")
	_verifier(not maison.peut_poser(ifen, Vector2i(6, 6)), "une fenêtre ne se pose pas au sol")
	Etat.decors[ifen]["x"] = 6
	Etat.decors[ifen]["y"] = 2
	Etat.decors.append({"id": "horloge", "x": -1, "y": -1})
	var ih := Etat.decors.size() - 1
	_verifier(maison.peut_poser(ih, Vector2i(8, 3)), "l'horloge s'accroche au mur du haut")
	_verifier(not maison.peut_poser(ih, Vector2i(8, 6)), "l'horloge ne se pose pas au milieu de la pièce")
	_verifier(not maison.peut_poser(ih, Vector2i(6, 3)), "pas sur une fenêtre")
	_verifier(not maison.peut_poser(ih, Vector2i(1, 3)), "pas dans l'angle du mur de côté")
	Etat.decors[ih]["x"] = 8
	Etat.decors[ih]["y"] = 3
	Etat.decors.append({"id": "carte", "x": -1, "y": -1})
	var ic2 := Etat.decors.size() - 1
	_verifier(not maison.peut_poser(ic2, Vector2i(7, 3)), "pas sur un autre décor mural")
	maison.poser_decors()
	_verifier(maison._calque_murs.get_child_count() >= 1, "le décor mural est dessiné sur le mur")
	# une vieille sauvegarde : tableau posé au sol -> rangé dans la malle
	Etat.decors.append({"id": "tableau_coq", "x": 10, "y": 8})
	maison._ranger_murs_mal_places()
	_verifier(Etat.decors[Etat.decors.size() - 1]["x"] == -1, "un décor mural posé au sol (ancienne sauvegarde) retourne dans la malle")
	Etat.decors.resize(Etat.decors.size() - 4)
	maison.poser_decors()

	# --- peinture et menu déco ---
	Etat.papiers = [0, 2]
	Etat.peinture = {"murs": 2, "sol": 2}
	maison.appliquer_peinture()
	_verifier(maison.style == "cosy" and maison._papier_haut != null and maison._papier_haut.texture == maison._image("v_papier_2"), "le papier peint change (mur du haut)")
	_verifier(maison._papiers_cotes.size() == 2 and maison._papiers_cotes[0].texture == maison._image("v_papier_cote_2"), "les murs de côté suivent le papier peint")
	_verifier(maison._sprites_sol.size() > 0 and maison._sprites_sol[0].material != null, "le sol est repeint")
	Etat.peinture = {"murs": 5, "sol": 0}   # (un papier qu'on ne possède pas : retour au crème)
	maison.appliquer_peinture()
	_verifier(maison._papier_haut.texture == maison._image("v_papier_0"), "un papier non possédé n'est pas posé")
	_verifier(maison._sprites_sol[0].material == null, "sol « parquet naturel » : plus de shader")
	Etat.peinture = {"murs": 0, "sol": 0}
	maison.appliquer_peinture()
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
	f.store_string(JSON.stringify({"drapeaux": [], "decors": [{"id": "chaise", "x": 9.0, "y": 9.0, "m": true}, {"id": "inconnu", "x": 1, "y": 1}], "graines": {"navet": 2.0, "inconnue": 3}, "jardin": {"3,4": {"etat": "plantee", "graine": "carotte", "t": 1000.5}}, "peinture": {"murs": 4.0, "sol": 1.0}, "papiers": [3.0, 99.0, 3.0], "version": 2}))
	f.close()
	Etat.charger("user://test_decors.json")
	DirAccess.remove_absolute("user://test_decors.json")
	_verifier(Etat.decors.size() == 1 and typeof(Etat.decors[0]["x"]) == TYPE_INT, "décors relus de la sauvegarde (entiers, inconnus ignorés)")
	_verifier(Etat.graines == {"navet": 2}, "graines relues de la sauvegarde (inconnues ignorées)")
	_verifier(Etat.jardin.has("3,4") and Etat.jardin["3,4"]["graine"] == "carotte" and Etat.peinture["murs"] == 4 and Etat.peinture["sol"] == 1, "jardin et peinture relus de la sauvegarde")

	_verifier(Decors.rot(Etat.decors[0]) == 1, "un meuble tourné (ancienne clé m) reste tourné après rechargement")
	_verifier(Etat.papiers == [0, 3], "papiers peints possédés relus (le crème d'office, inconnus et doublons ignorés)")

	await _tester_jardin_deco()
	await _tester_cosy()

	print("=== TOUT EST BON ===" if _erreurs == 0 else "=== %d ÉCHEC(S) ===" % _erreurs)
	get_tree().quit(1 if _erreurs > 0 else 0)


# --- CLÔTURES ET HAIES DU JARDIN (propriété) : achat par lot, brouette, pose en série, raccords, portillon, chemins gardés ---
func _tester_jardin_deco() -> void:
	print("--- décors du jardin ---")
	Etat.decors = []
	Etat.poser("terrain_nettoye")
	Etat.poser(Decors.DRAPEAU_MAISON)
	Etat.rubis = 500
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(0.5).timeout
	var boutique: Boutique = null
	for n in monde.get_children():
		if n is Boutique:
			boutique = n
	boutique.ouvrir()
	boutique._rayon = Boutique.RAYONS.find(["Jardin", "jardin"])
	boutique._choix = boutique._articles().find("cloture_bois")
	boutique._acheter()
	_verifier(Decors.nombre("cloture_bois") == 5 and Etat.rubis == 490, "un lot de clôture = 5 morceaux pour 10 rubis")
	boutique._choix = boutique._articles().find("portillon")
	boutique._acheter()
	boutique.fermer()
	await get_tree().create_timer(0.3).timeout
	var prop: Exterieur = _ecran(monde, "Propriete")
	_verifier(prop.decors_jardin and prop._brouette != null, "la propriété a sa brouette à décors")
	var maison: Interieur = _ecran(monde, "InterieurMaisonOuest")
	_verifier(maison._malle != null and not maison.decor_ici(_index("cloture_bois")), "la maison ignore les décors du jardin")
	_verifier(prop._fixes.size() > 20 and prop._calque_jardin.get_child_count() > 20, "la clôture du jardin (lettre #) est dessinée (%d morceaux)" % prop._fixes.size())
	_verifier(prop._image_raccord("", Vector2i(4, 2), prop._fixes) == "v_cloture_h" and prop._image_raccord("", Vector2i(2, 5), prop._fixes) == "v_cloture_poteau", "les morceaux de la clôture du plan se raccordent")
	monde.joueur.global_position = prop.global_position + Vector2(20 * 16 + 8, 11 * 16 + 8)
	prop._brouette.frapper()
	await get_tree().process_frame
	var deco: Decoration = null
	for n in prop.get_children():
		if n is Decoration:
			deco = n
	_verifier(deco != null and deco._grille != null, "un coup de lance sur la brouette ouvre la pose, avec la malle en grille")
	if deco == null:
		return
	deco._prendre_sorte("cloture_bois")
	await get_tree().process_frame
	_verifier(not prop.peut_poser(deco._main, Vector2i(14, 7)), "pas de clôture sur le chemin")
	_verifier(not prop.peut_poser(deco._main, Vector2i(5, 5)), "pas de clôture sur les parcelles")
	for x in range(3, 8):
		deco._curseur = Vector2i(x, 1)
		deco._action()
	var posees := 0
	for d in Etat.decors:
		if d["id"] == "cloture_bois" and d["x"] >= 0:
			posees += 1
	_verifier(posees == 5, "5 morceaux posés d'affilée (pose en série) : %d" % posees)
	_verifier(prop._image_raccord("cloture_bois", Vector2i(3, 1), _familles(prop)) == "v_cloture_fin_g" and prop._image_raccord("cloture_bois", Vector2i(5, 1), _familles(prop)) == "v_cloture_h" and prop._image_raccord("cloture_bois", Vector2i(7, 1), _familles(prop)) == "v_cloture_fin_d", "les clôtures posées se raccordent (bouts, milieu)")
	_verifier(prop.position_bloquee(prop.position + Vector2(5 * 16 + 8, 1 * 16 + 8)), "une clôture posée bloque le passage")
	# boucher l'entrée du jardin (colonne 10, rangées 6 à 8) rendrait les parcelles inaccessibles : refusé
	_verifier(prop._tout_atteignable({}) and not prop._tout_atteignable({Vector2i(10, 6): true, Vector2i(10, 7): true, Vector2i(10, 8): true}), "on ne peut jamais fermer l'accès aux parcelles")
	var ig := _index("portillon")
	_verifier(prop.peut_poser(ig, Vector2i(10, 7)), "un portillon peut se poser sur le chemin, à l'entrée du jardin")
	Etat.decors[ig]["x"] = 10
	Etat.decors[ig]["y"] = 7
	prop.poser_decors()
	_verifier(prop._portillons.size() == 1, "le portillon est posé")
	deco._fermer()
	await get_tree().create_timer(0.3).timeout
	monde._teleporter(prop)
	monde.joueur.global_position = prop.global_position + Vector2(11 * 16 + 4, 7 * 16 + 8)
	await get_tree().create_timer(0.4).timeout
	_verifier(prop._portillons[0][2] and prop._portillons[0][0].scale.x < 0.5, "le portillon s'ouvre devant le héros")
	monde.joueur.global_position = prop.global_position + Vector2(16 * 16, 7 * 16 + 8)
	await get_tree().create_timer(0.4).timeout
	_verifier(not prop._portillons[0][2] and prop._portillons[0][0].scale.x > 0.9, "il se referme derrière lui")
	_verifier(not Etat.en_dialogue, "le mode décoration du jardin se referme")
	monde.queue_free()
	await get_tree().process_frame


func _familles(prop: Exterieur) -> Dictionary:
	var f: Dictionary = prop._fixes.duplicate()
	for i in Etat.decors.size():
		var d: Dictionary = Etat.decors[i]
		if d["x"] >= 0 and Decors.RACCORDS.has(d["id"]):
			f[Vector2i(d["x"], d["y"])] = Decors.RACCORDS[d["id"]]
	return f


# --- LA MAISON COSY : fenêtres de départ, papiers peints à acheter et à poser, murs de côté, ambiance ---
func _tester_cosy() -> void:
	print("--- maison cosy ---")
	Etat.decors = []
	Etat.drapeaux.erase("fenetres_init")
	Etat.drapeaux.erase("cadeau_maison")
	Etat.papiers = [0]
	Etat.peinture = {"murs": 0, "sol": 0}
	Decors.preparer()
	var fen := 0
	for d in Etat.decors:
		if d["id"] in Decors.FENETRES:
			fen += 1
	_verifier(fen == 2, "la maison a deux fenêtres au départ")
	Decors.preparer()
	_verifier(Etat.decors.size() == 2 + Decors.CADEAU_MAISON.size(), "les fenêtres et le cadeau de départ ne sont donnés qu'une fois")
	_verifier(Decors.nombre("fauteuil_osier") == 1 and Decors.nombre("tapis_petit") == 1, "le cadeau de bienvenue est dans la malle")
	Etat.poser("terrain_nettoye")
	Etat.poser(Decors.DRAPEAU_MAISON)
	Etat.rubis = 500
	var monde: Node = load("res://Scenes/village.tscn").instantiate()
	add_child(monde)
	await get_tree().create_timer(0.5).timeout
	var maison: Interieur = _ecran(monde, "InterieurMaisonOuest")
	_verifier(maison.style == "cosy", "la maison achetée est en style cosy")
	var g := maison._geometrie()
	_verifier(g["y_haut"] == 2 and g["y_sol"] == 5 and g["x_g"] == 1 and g["x_d"] == 23 and g["y_bas"] == 12, "géométrie lue dans le plan (murs 3 rangées, sol 21 x 7)")
	_verifier(maison._papier_haut != null and maison._papiers_cotes.size() == 2, "le mur du haut et les deux murs de côté sont dessinés")
	var pieces := 0
	for n in maison.get_children():
		if n is CPUParticles2D:
			pieces += 1
	_verifier(pieces >= 1, "la poussière dorée flotte dans la pièce")
	_verifier(maison._calque_murs.get_child_count() == 2, "les 2 fenêtres sont accrochées au mur")
	var rayons := 0
	for fenetre in maison._calque_murs.get_children():
		for e in fenetre.get_children():
			if e is Polygon2D:
				rayons += 1
	_verifier(rayons == 2, "chaque fenêtre laisse entrer un rayon de soleil")
	# le papier peint s'achète chez Rosine
	var boutique: Boutique = null
	for n in monde.get_children():
		if n is Boutique:
			boutique = n
	boutique.ouvrir()
	_verifier("papier:3" in boutique._tous() and not "papier:0" in boutique._tous(), "les papiers peints sont en vente (sauf le crème, offert)")
	var avant := Etat.rubis
	boutique._acheter("papier:3")
	_verifier(3 in Etat.papiers and Etat.rubis == avant - int(Decors.PAPIERS[3]["prix"]), "acheter un papier peint : payé et possédé")
	boutique._acheter("papier:3")
	_verifier(Etat.rubis == avant - int(Decors.PAPIERS[3]["prix"]), "un papier déjà possédé ne se rachète pas")
	boutique.fermer()
	await get_tree().create_timer(0.3).timeout
	# la grille du papier peint : essayer en direct, garder
	maison._menu_papier()
	await get_tree().process_frame
	var grille: GrilleDecors = null
	for n in maison.get_children():
		if n is GrilleDecors:
			grille = n
	_verifier(grille != null and grille.entrees.size() == 2, "la grille ne montre que les papiers possédés")
	if grille != null:
		grille.choisir(3)
		await get_tree().process_frame
		_verifier(Etat.peinture["murs"] == 3 and maison._papier_haut.texture == maison._image("v_papier_3"), "survoler un papier l'essaie en direct sur le mur")
		grille.ferme.emit()
		await get_tree().create_timer(0.6).timeout
		_verifier(Etat.peinture["murs"] == 0 and maison._papier_haut.texture == maison._image("v_papier_0"), "annuler remet l'ancien papier")
	maison._menu_papier()
	await get_tree().process_frame
	for n in maison.get_children():
		if n is GrilleDecors:
			grille = n
	grille.choisir(3)
	grille.confirme.emit(3)
	await get_tree().create_timer(0.6).timeout
	_verifier(Etat.peinture["murs"] == 3, "garder un papier : il reste posé")
	for n in maison.get_children():   # (ferme le menu déco rouvert)
		if n is MenuListe:
			n.fermer()
	await get_tree().create_timer(0.4).timeout
	Etat.en_dialogue = false
	Etat.en_menu = false
	await _tester_rotation(maison)
	await _tester_manette(maison)
	monde.queue_free()
	await get_tree().process_frame


# --- ROTATION dans tous les sens : tapis qui pivotent, meubles à plusieurs vues, repli en miroir ---
func _tester_rotation(maison: Interieur) -> void:
	print("--- rotation ---")
	_verifier(Decors.orientations("tapis_grand") == [0, 1, 2, 3], "un tapis a 4 orientations")
	_verifier(Decors.vue("tapis_grand", 1)["emprise"] == Vector2i(3, 6) and Decors.vue("tapis_grand", 1)["rot"] == 90.0, "un tapis tourné d'un quart de tour : emprise 3x6, image pivotée")
	_verifier(Decors.vue("tapis_grand", 2)["emprise"] == Vector2i(6, 3) and Decors.vue("tapis_grand", 3)["rot"] == 270.0, "de dos = même emprise, côté gauche = 270°")
	_verifier(Decors.orientations("canape") == [0, 1, 2, 3], "le canapé a ses 4 côtés (images de la planche)")
	_verifier(Decors.vue("canape", 1)["image"] == "v_canape_r1" and Decors.vue("canape", 1)["emprise"] == Vector2i(2, 4), "canapé de côté : l'image du côté et l'emprise retournée (2x4)")
	_verifier(Decors.vue("canape", 2)["emprise"] == Vector2i(4, 2), "canapé de dos : même emprise")
	_verifier(Decors.orientations("fauteuil_osier") == [0, 1, 3], "le fauteuil n'a pas de dos : face, côté, côté retourné")
	_verifier(Decors.orientations("chaise") == [0, 1], "un meuble sans autres vues : de face ou en miroir")
	_verifier(Decors.orientations("lit_bleu") == [0, 1, 2, 3] and Decors.vue("lit_bleu", 1)["emprise"] == Vector2i(3, 2), "le lit a 4 côtés, de côté il occupe 3x2")
	Decors._vues_existantes["v_mannequin_r1"] = true   # (on fait comme si l'image du côté d'un mannequin existait)
	Decors._vues_existantes["v_mannequin_r3"] = true
	_verifier(Decors.orientations("mannequin") == [0, 1, 3] and Decors.vue("mannequin", 1)["emprise"] == Vector2i(1, 1), "meuble avec 2 images de côté : face, côté, côté (emprise retournée)")
	_verifier(Decors.orientation_suivante("mannequin", 0, -1) == 3 and Decors.orientation_suivante("mannequin", 3, 1) == 0, "tourner dans les 2 sens fait le tour")
	Decors._vues_existantes.erase("v_mannequin_r1")
	Decors._vues_existantes.erase("v_mannequin_r3")
	# un tapis posé : tourné, il occupe d'autres cases
	Etat.decors = [{"id": "tapis_moyen", "x": 8, "y": 6, "r": 1}]
	maison.poser_decors()
	var cases := maison.cases_de("tapis_moyen", Vector2i(8, 6), 1)
	_verifier(cases.size() == 10 and Vector2i(9, 10) in cases and not Vector2i(12, 6) in cases, "un tapis tourné couvre 2 x 5 cases")
	_verifier(maison.decor_en(Vector2i(9, 10)) == 0 and maison.decor_en(Vector2i(12, 6)) == -1, "le curseur retrouve le tapis tourné")
	_verifier(maison._calque_tapis.get_child_count() == 1 and absf(maison._calque_tapis.get_child(0).rotation_degrees - 90.0) < 0.1, "l'image du tapis est pivotée")
	maison.appliquer_peinture()
	Etat.decors = []
	maison.poser_decors()


# --- MANETTE dans le mode décoration : A prendre / poser, B ranger (ou quitter), Y / RB malle, X / LB tourner, LB / RB rayons de la grille ---
func _bouton(index: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = index
	e.pressed = true
	return e


func _tester_manette(maison: Interieur) -> void:
	print("--- manette ---")
	_verifier(InputMap.event_is_action(_bouton(JOY_BUTTON_A), "ui_accept") and InputMap.event_is_action(_bouton(JOY_BUTTON_B), "ui_cancel") and InputMap.event_is_action(_bouton(JOY_BUTTON_DPAD_DOWN), "ui_down"), "la manette pilote les boutons des menus (A valider, B retour, croix) : l'écran titre répond")
	Etat.decors = [{"id": "canape", "x": -1, "y": -1}, {"id": "fauteuil_osier", "x": 10, "y": 8}]
	maison.poser_decors()
	maison.ouvrir_decoration()
	await get_tree().process_frame
	var deco: Decoration = null
	for n in maison.get_children():
		if n is Decoration:
			deco = n
	_verifier(deco != null and deco._grille != null, "la malle s'ouvre toute seule (un canapé y attend)")
	deco._grille.choisir("canape")
	var rayon_avant: int = deco._grille._rayon
	deco._grille._input(_bouton(JOY_BUTTON_RIGHT_SHOULDER))
	_verifier(deco._grille._rayon == rayon_avant + 1, "RB : rayon suivant dans la grille")
	deco._grille._input(_bouton(JOY_BUTTON_LEFT_SHOULDER))
	_verifier(deco._grille._rayon == rayon_avant, "LB : rayon précédent dans la grille")
	deco._grille._input(_bouton(JOY_BUTTON_B))
	await get_tree().process_frame
	_verifier(deco._grille == null or not is_instance_valid(deco._grille), "B : ferme la grille (le mode décoration reste ouvert)")
	_verifier(not deco._fini, "le mode décoration est toujours là")
	deco._curseur = Vector2i(10, 8)
	var i_fauteuil := 1
	deco._input(_bouton(JOY_BUTTON_X))
	_verifier(Decors.rot(Etat.decors[i_fauteuil]) == 1, "X : tourne le meuble sous le curseur")
	deco._input(_bouton(JOY_BUTTON_LEFT_SHOULDER))
	_verifier(Decors.rot(Etat.decors[i_fauteuil]) == 0, "LB : tourne dans l autre sens")
	_verifier(deco._pad and deco._aide.text.contains("A : prendre"), "l'aide du haut passe aux touches de la manette")
	deco._input(_bouton(JOY_BUTTON_B))
	_verifier(Etat.decors[i_fauteuil]["x"] == -1, "B : range le meuble sous le curseur dans la malle")
	deco._input(_bouton(JOY_BUTTON_Y))
	await get_tree().process_frame
	_verifier(deco._grille != null and is_instance_valid(deco._grille), "Y : ouvre la malle")
	deco._grille.choisir("canape")
	deco._grille.confirme.emit("canape")
	await get_tree().process_frame
	_verifier(deco._main == 0, "le canapé est en main")
	deco._curseur = Vector2i(12, 6)
	deco._input(_bouton(JOY_BUTTON_A))
	_verifier(Etat.decors[0]["x"] == 12 and deco._main == -1, "A : pose le canapé")
	deco._curseur = Vector2i(20, 6)   # rien sous le curseur, main vide
	deco._input(_bouton(JOY_BUTTON_B))
	await get_tree().create_timer(0.4).timeout
	_verifier(not is_instance_valid(deco) or deco._fini, "B, main vide et rien sous le curseur : on quitte le mode décoration")
	Etat.en_dialogue = false
	Etat.en_menu = false
