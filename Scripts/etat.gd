extends Node
# Mémoire de la partie (autoload "Etat" : accessible partout sous le nom Etat).
# Les "drapeaux" sont des mots (ex. "plume1") qu'on lève quand une énigme est résolue ;
# les portes écoutent ces drapeaux pour s'ouvrir.
# SAUVEGARDE : les drapeaux et la dernière position sûre du joueur sont écrits dans
# user://sauvegarde.json à chaque changement (sur le web, le navigateur les garde aussi).

signal drapeau_change(nom: String)   # un drapeau vient d'être levé
signal message(texte: String)        # un message à afficher à l'écran
signal secousse                      # l'écran tremble (une porte s'ouvre...)
signal dialogue_demande(nom: String, lignes: PackedStringArray)   # un habitant parle (boîte de dialogue)
signal passage(ecran: String, case: Vector2i)   # le joueur franchit une porte : il arrive dans l'écran `ecran`, sur la case `case`
signal dialogue_fini                 # la boîte de dialogue vient de se fermer
signal minijeu_demande(id: String)   # un habitant lance un mini-jeu (voir minijeu.gd)
signal repere(retour: Vector2)       # une sentinelle a vu le joueur : un garde le ramène à `retour`
signal chute(retour: Vector2)        # le joueur est tombé dans un trou : retour à `retour`
signal choix_demande(nom: String, lignes: PackedStringArray, options: PackedStringArray)   # dialogue qui finit par un CHOIX
signal choix_fait(index: int)        # le joueur a choisi l'option n° index (0 = la première)
signal stele_touchee(cote: String)   # le joueur s'approche d'une stèle-patte (parvis), "gauche" ou "droite" : world.gd lance le dépôt du symbole
signal rubis_change(total: int)      # le nombre de rubis a changé (HUD)
signal serment_demande               # le capitaine lance la scène du serment (serment.gd)
signal action_demandee(nom: String)  # une conversation lance une action spéciale (« livraison », « enquete »...) : voir quetes_village.gd
signal pique(retour: Vector2)        # le joueur a marché sur des pics sortis : retour à `retour`
signal coup_porte(noeud: Node)      # un coup d'épée vient de toucher `noeud` (l'aide guidée des énigmes suit ainsi la progression : aide_guidee.gd)

# PLUSIEURS PARTIES (profils 1 à NB_PROFILS) : chacune a sa sauvegarde AUTOMATIQUE et sa sauvegarde MANUELLE (menu pause).
const NB_PROFILS := 3
const FICHIER_PROFIL_ACTIF := "user://profil_actif.txt"       # dernier profil joué (repris au lancement, aussi en test direct d'une scène)
var profil := 1                       # le profil en cours (1 à NB_PROFILS)
const NOM_MAX := 12
var nom_joueur := ""                  # nom donné à la partie (écran titre) pour savoir à qui elle appartient
var temps_jeu := 0.0                  # secondes jouées dans ce profil (affiché sur l'écran de choix de partie)

var drapeaux := {}
var rubis := 0                        # monnaie du jeu (herbes, pots, coffres) : sert à acheter des décors pour la maison
var graines := {}                    # graines possédées : { "navet": 3, ... } (jardin de la propriété, voir jardin.gd)
var jardin := {}                     # parcelles du jardin : { "x,y": { "etat": "labouree" | "plantee", "graine": "navet", "t": temps unix } }
var peinture := {"murs": 0, "sol": 0}   # papier peint (indice dans Decors.PAPIERS) et sol (indice dans Decors.COULEURS_SOL) choisis pour la maison achetée
var papiers: Array = [0]            # papiers peints possédés (indices dans Decors.PAPIERS) : le 0 (crème) est offert avec la maison
var decors: Array = []                # meubles achetés pour la maison : [{ "id", "x", "y" }] (x = -1 : dans la malle), voir decors.gd
var en_menu := false                  # vrai dans la boutique ou le mode décoration : un appui tactile ne vaut pas « attack »
var records := {}                     # meilleurs scores des mini-jeux : { "tir": 14, "poules": 38.5 }
var en_dialogue := false              # vrai pendant une conversation (le joueur est figé)
var salle_courante := Vector2i.ZERO   # case de la grille où se trouve la caméra (mise à jour par world.gd)
var position_sauvee := Vector2.ZERO   # où reprendre la partie (Vector2.ZERO = nouvelle partie)
var arrivee_ecran := ""               # changement de scène (village <-> donjon) : nom de l'écran où poser le joueur dans la nouvelle scène
var arrivee_case := Vector2i.ZERO
var arrivee_texte := ""
var arrivee_direction := ""           # direction regardée à l'arrivée (ex. "haut" : on entre dans le bâtiment)
var passage_texte := ""               # message à afficher après le prochain passage (écrit par ecran.gd juste avant le signal)
var scene_sauvee := ""                # dans quelle scène (donjon ou village) reprendre la partie
var ecran_sauve := ""                 # SAUVEGARDE v2 : NOM de l'écran où reprendre (indépendant de la grille, donc la carte peut changer)
var decalage_sauve := Vector2.ZERO    # position en pixels DANS cet écran (0,0 = coin haut-gauche)
var visites := {}                     # écrans déjà visités (pour la CARTE) : "chemin de la scène|NomEcran" -> true (sauvegardé)
var en_pause := false                 # vrai pendant le menu pause (pause.gd) : les contrôles tactiles se taisent

# Anciennes sauvegardes (v1 = position en pixels sur l'ancienne grille du village) : ancienne case de grille -> nom d'écran.
# À compléter si la grille du village change encore (voir world.gd::_position_reprise).
const ANCIENNE_GRILLE_VILLAGE := {
	Vector2i(0, 2): "Ferme", Vector2i(1, 2): "VillageOuest", Vector2i(2, 2): "PlaceDuCoq",
	Vector2i(3, 2): "VillageEst", Vector2i(4, 2): "MaisonHeros", Vector2i(2, 1): "GrandChemin",
	Vector2i(2, 0): "Parvis", Vector2i(3, 0): "TempleDroit", Vector2i(1, 0): "TempleGauche",
	Vector2i(4, 5): "InterieurHeros", Vector2i(1, 5): "InterieurStand", Vector2i(3, 5): "InterieurCaserne",
}
const VILLAGE := "res://Scenes/village.tscn"


# Godot ne relie pas toujours la manette aux actions des menus (ui_accept, ui_up...) : on les ajoute nous-mêmes (A = valider, B = retour, croix / stick = naviguer).
# Sans ça, l'écran titre et tous les boutons du jeu restaient muets à la manette.
func _completer_manette() -> void:
	var boutons := {"ui_accept": [JOY_BUTTON_A], "ui_cancel": [JOY_BUTTON_B], "ui_up": [JOY_BUTTON_DPAD_UP], "ui_down": [JOY_BUTTON_DPAD_DOWN],
		"ui_left": [JOY_BUTTON_DPAD_LEFT], "ui_right": [JOY_BUTTON_DPAD_RIGHT]}
	for action in boutons:
		for b in boutons[action]:
			var present := false
			for e in InputMap.action_get_events(action):
				if e is InputEventJoypadButton and e.button_index == b:
					present = true
			if not present:
				var ev := InputEventJoypadButton.new()
				ev.button_index = b
				InputMap.action_add_event(action, ev)
	var axes := {"ui_up": [JOY_AXIS_LEFT_Y, -1.0], "ui_down": [JOY_AXIS_LEFT_Y, 1.0], "ui_left": [JOY_AXIS_LEFT_X, -1.0], "ui_right": [JOY_AXIS_LEFT_X, 1.0]}
	for action in axes:
		var present := false
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadMotion and e.axis == axes[action][0] and signf(e.axis_value) == signf(axes[action][1]):
				present = true
		if not present:
			var ev := InputEventJoypadMotion.new()
			ev.axis = axes[action][0]
			ev.axis_value = axes[action][1]
			InputMap.action_add_event(action, ev)


func _ready() -> void:
	_appliquer_police()
	_completer_manette()
	Reglages.demarrer()   # volumes du joueur (bus « Musique »)
	_migrer_ancienne_sauvegarde()
	profil = _lire_profil_actif()
	charger(fichier_auto())
	drapeau_change.connect(_equipement_obtenu)


## Police unique du jeu (Jersey 10, licence OFL). Les Labels la prennent seuls via `gui/theme/custom_font`
## (project.godot) ; ce qui est DESSINÉ en code (`draw_string` : carte, devinettes, résultats, boutons tactiles)
## passe par `ThemeDB.fallback_font`, qu'on aligne ici pour que tout le texte ait la même police.
const POLICE := "res://Assets/Polices/Jersey10-Regular.ttf"


func _appliquer_police() -> void:
	var police = load(POLICE)
	if police is Font:
		ThemeDB.fallback_font = police


func poser(nom: String) -> void:
	if nom == "" or drapeaux.get(nom, false):
		return
	drapeaux[nom] = true
	sauver()
	drapeau_change.emit(nom)


# Lève un drapeau EN SILENCE (pas de jingle, les portes ne sont pas prévenues) : pour se souvenir
# d'un événement déjà vu (ex. une cinématique).
func noter(nom: String) -> void:
	drapeaux[nom] = true
	sauver()


# --- ÉQUIPEMENT : trois récompenses qui changent vraiment le jeu (déduites des drapeaux, rien de plus à sauvegarder) ---
const INSIGNES_AIMANT := 5
func a_bottes() -> bool:     # aile gauche réussie : on court plus vite
	return est("fragment_gauche")
func a_lame() -> bool:       # aile droite réussie : l'épée porte plus loin et frappe 2 fois plus fort
	return est("fragment_droite")
func a_aimant() -> bool:     # 5 insignes : les rubis et les cœurs sont attirés de plus loin
	return nombre_insignes() >= INSIGNES_AIMANT
func degats() -> int:
	return 2 if a_lame() else 1


func _equipement_obtenu(nom: String) -> void:
	var texte := ""
	if nom == "fragment_gauche":
		texte = "Bottes de la garde obtenues ! Tu cours bien plus vite."
	elif nom == "fragment_droite":
		texte = "Lame aiguisée obtenue ! Elle porte plus loin et frappe deux fois plus fort."
	elif nom == "armure_doree":
		texte = "Armure dorée de la garde ! Casque et cimier d'or : te voilà digne du royaume."
	elif nom.begins_with("insigne_") and nombre_insignes() == INSIGNES_AIMANT:
		texte = "Aimant à rubis obtenu ! Les rubis viennent à toi de plus loin."
	if texte != "":
		await get_tree().create_timer(3.0).timeout   # après le jingle et le message de l'objet trouvé
		annoncer(texte)


func texte_equipement() -> String:
	var l := PackedStringArray()
	l.append("Bottes de la garde : " + ("oui" if a_bottes() else "aile gauche"))
	l.append("Lame aiguisée : " + ("oui" if a_lame() else "aile droite"))
	l.append("Armure dorée : " + ("oui" if est("armure_doree") else "boutique ou adoubement"))
	l.append("Aimant à rubis : " + ("oui" if a_aimant() else "%d insignes" % INSIGNES_AIMANT))
	return " // ".join(l)


# Combien d'INSIGNES de la Garde (trouvés dans les coffres du village, drapeaux « insigne_... ») ?
const TOTAL_INSIGNES := 18
func nombre_insignes() -> int:
	var n := 0
	for nom in drapeaux:
		if str(nom).begins_with("insigne_"):
			n += 1
	return n


# Applique la « pose » d'une conversation (voir ecran.gd) : une liste séparée par des virgules d'actions.
#   nom_de_drapeau   = lève ce drapeau en silence ; rubis:25 = donne 25 rubis ; graine:navet:2 = donne 2 graines de navet ;
#   un drapeau « insigne_... » donne un insigne de la Garde (message à part).
func appliquer_pose(pose: String) -> void:
	var gains := PackedStringArray()
	for action in pose.split(","):
		action = action.strip_edges()
		var m := action.split(":")
		if action == "":
			continue
		if m[0] == "rubis" and m.size() == 2:
			gagner_rubis(int(m[1]))
			gains.append("+%d rubis" % int(m[1]))
		elif action in ["livraison", "enquete"]:
			action_demandee.emit(action)
		elif action == "serment":
			serment_demande.emit()
		elif m[0] == "graine" and m.size() == 3:
			graines[m[1]] = int(graines.get(m[1], 0)) + int(m[2])
			gains.append("+%d graines de %s" % [int(m[2]), m[1]])
			sauver()
		else:
			if action.begins_with("insigne_"):
				poser(action)
			else:
				noter(action)
			if action.begins_with("insigne_"):
				gains.append("un insigne de la Garde ! (%d / %d)" % [nombre_insignes(), TOTAL_INSIGNES])
	if gains.size() > 0:
		annoncer("Récompense : " + ", ".join(gains))


func gagner_rubis(n: int) -> void:
	rubis = maxi(rubis + n, 0)
	rubis_change.emit(rubis)
	sauver()


# Dépense n rubis. Renvoie faux (sans rien changer) s'il n'y en a pas assez.
func depenser_rubis(n: int) -> bool:
	if rubis < n:
		return false
	gagner_rubis(-n)
	return true


func est(nom: String) -> bool:
	if "&" in nom:   # « a&!b » : toutes les parties doivent être vraies
		for partie in nom.split("&"):
			var p := partie.strip_edges()
			if p.begins_with("!"):
				if est(p.substr(1)):
					return false
			elif not est(p):
				return false
		return true
	return nom != "" and drapeaux.get(nom, false)


# « Annuler / retour » dans un menu : Échap, la touche Pause, ou le bouton B de la manette (Godot ne le relie pas toujours à ui_cancel).
static func annule(event: InputEvent) -> bool:
	return event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B)


func annoncer(texte: String) -> void:
	message.emit(texte)


# Retient l'endroit où reprendre la partie (appelé quand le joueur entre dans une salle).
func memoriser_position(pos: Vector2) -> void:
	var scene := get_tree().current_scene
	if scene == null:   # (tests automatiques : pas de scène courante)
		return
	position_sauvee = pos
	scene_sauvee = scene.scene_file_path
	# on retient aussi le NOM de l'écran et la position dans l'écran (sauvegarde v2)
	var grille := Vector2i(floori(pos.x / Ecran.TAILLE_SALLE.x), floori(pos.y / Ecran.TAILLE_SALLE.y))
	for e in get_tree().current_scene.get_children():
		if e is Ecran and e.grille == grille:
			ecran_sauve = e.name
			decalage_sauve = pos - e.position
			visites[scene_sauvee + "|" + e.name] = true   # la carte retient cet écran
			break
	sauver()


var sauvegarde_active := true         # faux pendant les tests automatiques (Tests/verifier_scenes.gd) : on ne touche pas au fichier


func fichier_auto(p: int = 0) -> String:
	return "user://partie_%d.json" % (p if p > 0 else profil)


func fichier_manuel(p: int = 0) -> String:
	return "user://partie_%d_manuelle.json" % (p if p > 0 else profil)


func sauver() -> void:
	_ecrire(fichier_auto())


## Avant les profils il n'y avait qu'une partie (sauvegarde.json) : elle devient la Partie 1 (rien n'est perdu).
func _migrer_ancienne_sauvegarde() -> void:
	for paire in [["user://sauvegarde.json", fichier_auto(1)], ["user://sauvegarde_manuelle.json", fichier_manuel(1)]]:
		if FileAccess.file_exists(paire[0]) and not FileAccess.file_exists(paire[1]):
			DirAccess.rename_absolute(paire[0], paire[1])


func _lire_profil_actif() -> int:
	if FileAccess.file_exists(FICHIER_PROFIL_ACTIF):
		return clampi(int(FileAccess.get_file_as_string(FICHIER_PROFIL_ACTIF)), 1, NB_PROFILS)
	return 1


func _noter_profil_actif() -> void:
	if not sauvegarde_active:
		return
	var f := FileAccess.open(FICHIER_PROFIL_ACTIF, FileAccess.WRITE)
	if f != null:
		f.store_string(str(profil))


## Choisit la partie (1 à NB_PROFILS) : l'état en mémoire est vidé puis rempli avec sa sauvegarde automatique (vide si elle n'existe pas).
func choisir_profil(n: int) -> void:
	profil = clampi(n, 1, NB_PROFILS)
	_noter_profil_actif()
	_vider()
	charger(fichier_auto())


## Un coup d'œil sur une partie SANS la charger : renvoie { "existe", "insignes", "rubis", "temps", "aile_g", "aile_d", "fin" }.
func resume_profil(n: int) -> Dictionary:
	var r := {"existe": false, "nom": "", "insignes": 0, "rubis": 0, "temps": 0, "aile_g": false, "aile_d": false, "fin": false}
	var chemin := fichier_auto(n)
	if not FileAccess.file_exists(chemin):
		return r
	var donnees = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	if not donnees is Dictionary:
		return r
	var noms: Array = donnees.get("drapeaux", [])
	r["existe"] = donnees.get("scene", "") != "" or not noms.is_empty()
	var n_ins := 0
	for nom in noms:
		if str(nom).begins_with("insigne_"):
			n_ins += 1
	r["insignes"] = n_ins
	r["nom"] = str(donnees.get("nom", ""))
	r["rubis"] = int(donnees.get("rubis", 0))
	r["temps"] = int(donnees.get("temps", 0))
	r["aile_g"] = noms.has("fragment_gauche")
	r["aile_d"] = noms.has("fragment_droite")
	r["fin"] = noms.has("serment_fait")
	return r


## Efface une partie (ses deux fichiers). Si c'est la partie en cours, la mémoire est vidée aussi.
func supprimer_profil(n: int) -> void:
	for chemin in [fichier_auto(n), fichier_manuel(n)]:
		if FileAccess.file_exists(chemin):
			DirAccess.remove_absolute(chemin)
	if n == profil:
		_vider()


## SAUVEGARDE MANUELLE (menu pause) : une copie de l'état actuel dans un fichier à part, que la sauvegarde automatique n'écrase pas.
## Renvoie faux si l'écriture a échoué.
func sauver_manuel() -> bool:
	return _ecrire(fichier_manuel())


func a_sauvegarde_manuelle() -> bool:
	return FileAccess.file_exists(fichier_manuel())


func _ecrire(chemin: String) -> bool:
	if not sauvegarde_active:
		return true
	var fichier := FileAccess.open(chemin, FileAccess.WRITE)
	if fichier == null:
		push_warning("Sauvegarde impossible : " + chemin)
		return false
	fichier.store_string(JSON.stringify({
		"drapeaux": drapeaux.keys(),
		"visites": visites.keys(),
		"records": records,
		"rubis": rubis,
		"decors": decors,
		"graines": graines,
		"jardin": jardin,
		"peinture": peinture,
		"papiers": papiers,
		"version": 2,
		"nom": nom_joueur,
		"temps": int(temps_jeu),
		"scene": scene_sauvee,
		"ecran": ecran_sauve,
		"case": [int(decalage_sauve.x / Ecran.TUILE), int(decalage_sauve.y / Ecran.TUILE)],
		"decalage": [decalage_sauve.x, decalage_sauve.y],
		"x": position_sauvee.x,   # (gardés pour les scènes dont la grille n'a pas changé)
		"y": position_sauvee.y,
	}))
	return true


func charger(chemin := "") -> void:
	if chemin == "":
		chemin = fichier_auto()
	if not FileAccess.file_exists(chemin):
		return
	var donnees = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	if not donnees is Dictionary:
		return
	for nom in donnees.get("drapeaux", []):
		drapeaux[nom] = true
	records = donnees.get("records", {})
	rubis = int(donnees.get("rubis", 0))
	temps_jeu = float(donnees.get("temps", 0))
	nom_joueur = str(donnees.get("nom", ""))
	decors = []
	for d in donnees.get("decors", []):   # (le JSON rend des nombres à virgule : on les remet en entiers)
		if d is Dictionary and Decors.CATALOGUE.has(str(d.get("id", ""))):
			var ligne := {"id": str(d["id"]), "x": int(d.get("x", -1)), "y": int(d.get("y", -1))}
			var r := Decors.rot(d)   # (orientation du meuble : 0 = de face, 1 à 3 = tourné ; l'ancien « m » = 1)
			if r != 0:
				ligne["r"] = r
			decors.append(ligne)
	graines = {}
	for id in donnees.get("graines", {}):
		if Jardin.CULTURES.has(str(id)):
			graines[str(id)] = int(donnees["graines"][id])
	jardin = {}
	for cle in donnees.get("jardin", {}):
		var p = donnees["jardin"][cle]
		if p is Dictionary:
			jardin[str(cle)] = {"etat": str(p.get("etat", "labouree")), "graine": str(p.get("graine", "")), "t": float(p.get("t", 0.0)), "eau": float(p.get("eau", 0.0)), "arr": int(p.get("arr", 0))}
	var pe = donnees.get("peinture", {})
	peinture = {"murs": int(pe.get("murs", 0)) if pe is Dictionary else 0, "sol": int(pe.get("sol", 0)) if pe is Dictionary else 0}
	papiers = [0]
	for n in donnees.get("papiers", []):
		if int(n) >= 0 and int(n) < Decors.PAPIERS.size() and not int(n) in papiers:
			papiers.append(int(n))
	for cle in donnees.get("visites", []):
		visites[cle] = true
	position_sauvee = Vector2(donnees.get("x", 0.0), donnees.get("y", 0.0))
	# (les premières sauvegardes n'avaient pas de scène : elles venaient forcément du donjon)
	scene_sauvee = donnees.get("scene", "res://Scenes/world.tscn" if position_sauvee != Vector2.ZERO else "")
	if int(donnees.get("version", 1)) >= 2:
		ecran_sauve = donnees.get("ecran", "")
		var d = donnees.get("decalage", [0, 0])
		decalage_sauve = Vector2(d[0], d[1])
	elif scene_sauvee == VILLAGE and position_sauvee != Vector2.ZERO:
		# MIGRATION v1 -> v2 : l'ancienne position en pixels est traduite en (nom d'écran, position dans l'écran)
		var g := Vector2i(floori(position_sauvee.x / Ecran.TAILLE_SALLE.x), floori(position_sauvee.y / Ecran.TAILLE_SALLE.y))
		if ANCIENNE_GRILLE_VILLAGE.has(g):
			ecran_sauve = ANCIENNE_GRILLE_VILLAGE[g]
			decalage_sauve = position_sauvee - Vector2(g * Ecran.TAILLE_SALLE)
		sauver()   # réécrit en v2


## Recharge la sauvegarde MANUELLE à la place de la partie en cours (menu pause). La sauvegarde automatique prend aussitôt cet état.
## Renvoie faux s'il n'y a aucune sauvegarde manuelle (rien n'est changé). C'est à l'appelant de recharger la scène (demarrage.tscn).
func charger_manuel() -> bool:
	if not a_sauvegarde_manuelle():
		return false
	_vider()
	charger(fichier_manuel())
	sauver()
	return true


## Remet tout à zéro en mémoire (les fichiers ne sont pas touchés).
func _vider() -> void:
	drapeaux.clear()
	records.clear()
	rubis = 0
	temps_jeu = 0.0
	nom_joueur = ""
	decors = []
	graines = {}
	jardin = {}
	peinture = {"murs": 0, "sol": 0}
	papiers = [0]
	visites.clear()
	position_sauvee = Vector2.ZERO
	scene_sauvee = ""
	ecran_sauve = ""
	decalage_sauve = Vector2.ZERO
	arrivee_ecran = ""
	arrivee_texte = ""
	arrivee_direction = ""
	en_dialogue = false


# Nouvelle partie : tout oublier dans la partie EN COURS (ses deux fichiers sont effacés ; les autres parties ne bougent pas).
func effacer() -> void:
	_vider()
	for chemin in [fichier_auto(), fichier_manuel()]:
		if FileAccess.file_exists(chemin):
			DirAccess.remove_absolute(chemin)


func _process(delta: float) -> void:
	if not get_tree().paused:
		temps_jeu += delta


# Enregistre un score de mini-jeu. Renvoie vrai s'il bat le record (ou s'il n'y en avait pas).
# `plus_grand` : vrai si un score plus grand est meilleur (points), faux pour un temps.
func noter_record(id: String, valeur: float, plus_grand: bool) -> bool:
	var ancien = records.get(id)
	if ancien == null or (valeur > ancien if plus_grand else valeur < ancien):
		records[id] = valeur
		sauver()
		return true
	return false


# Le « tableau d'honneur » : records et rubans des mini-jeux (affiché dans la maison du héros).
func texte_records() -> String:
	var lignes := PackedStringArray()
	for jeu in [["tir", "Tir à l'épée", "pots", "tir"], ["oeufs", "Concours d'œufs", "points", "oeufs"], ["champ", "Grand champ", "rubis", "champ"]]:
		var ruban := "aucun ruban"
		for niveau in [["or", "ruban d'or"], ["argent", "ruban d'argent"], ["bronze", "ruban de bronze"]]:
			if est("ruban_%s_%s" % [jeu[3], niveau[0]]):
				ruban = niveau[1]
				break
		var record = records.get(jeu[0])
		var valeur := "jamais joué" if record == null else "%s %s" % [str(int(record)) if is_equal_approx(record, roundf(record)) else "%.1f" % record, jeu[2]]
		lignes.append("%s : %s (%s)" % [jeu[1], valeur, ruban])
	lignes.append("Insignes de la Garde : %d / %d (un cœur de plus tous les 3)" % [nombre_insignes(), TOTAL_INSIGNES])
	lignes.append(texte_equipement())
	return "Tableau d'honneur. " + " // ".join(lignes)


# Mode développeur : écrit une VIEILLE sauvegarde (v1, position en pixels) pour tester la migration.
func simuler_ancienne_sauvegarde() -> void:
	var f := FileAccess.open(fichier_auto(), FileAccess.WRITE)
	# ancienne grille : VillageEst (3,2), case (13,9)
	f.store_string(JSON.stringify({"drapeaux": drapeaux.keys(), "records": records,
		"x": 3 * 400 + 13 * 16 + 8.0, "y": 2 * 224 + 9 * 16 + 3.0, "scene": VILLAGE}))
	f.close()
