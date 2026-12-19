extends Node2D
# Gère la caméra : écran fixe par salle, avec glissement quand le joueur
# passe dans une salle voisine.

const TAILLE_SALLE := Vector2i(400, 224)
const DUREE_GLISSEMENT := 0.6  # secondes
# Musique du donjon (pack Ninja Adventure, libre de droits). Autres choix : "12 - Temple.ogg", "30 - Ruins.ogg", "32 - Manor.ogg"
# Scène qui utilise ce script : le donjon (world.tscn) ou l'extérieur (village.tscn), réglé dans la scène
@export var musique := "res://Assets/Ninja_adventure/Audio/Musics/21 - Dungeon.ogg"
@export var donjon := true   # faux à l'extérieur : pas de plumes à l'écran, pas de sortie du donjon
# Quelle aile du donjon : "gauche" (world.tscn) ou "droite" (aile_droite.tscn). L'aile droite est le
# MIROIR de la gauche : l'épine part vers l'ouest (grille x négative) et ses drapeaux ont d'autres noms
# (plumeD1..plumeD4, fragment_droite) : voir _plume().
@export var cote := "gauche"
# Scènes du jeu, pour les passages "@nom:Ecran" (voir _changer_de_scene)
const SCENES := {
	"donjon": "res://Scenes/world.tscn",
	"aile_droite": "res://Scenes/aile_droite.tscn",
	"village": "res://Scenes/village.tscn",
	"corps": "res://Scenes/corps.tscn",
}
const VOLUME_MUSIQUE_DB := -8.0
# Jingles (pack Ninja Adventure) : une énigme résolue / une plume récupérée
const JINGLE_ENIGME := "res://Assets/Ninja_adventure/Audio/Jingles/Success2.wav"
const JINGLE_PLUME := "res://Assets/Ninja_adventure/Audio/Jingles/LevelUp2.wav"

@onready var joueur: CharacterBody2D = $Player
@onready var camera: Camera2D = $Camera2D

var salle_actuelle := Vector2i.ZERO  # case de la grille où se trouve la caméra
var en_transition := false


func _ready() -> void:
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS   # (sécurité : l'écran redevient 400x224 mis à l'échelle, même si une cinématique HD a été interrompue)
	if Etat.position_sauvee != Vector2.ZERO and Etat.scene_sauvee == scene_file_path:
		joueur.position = _position_reprise()   # partie sauvegardée : on reprend là où on était
	if Etat.arrivee_ecran != "":   # on arrive d'une autre scène (village <-> donjon)
		for e in get_children():
			if e is Ecran and e.name == Etat.arrivee_ecran:
				joueur.position = e.position + Vector2(Etat.arrivee_case * Ecran.TUILE) + Vector2(8, 3)
	_lancer_musique()
	if donjon and (cote == "gauche" or cote == "droite"):
		_lancer_ambiance_donjon()
	_creer_messages()
	Etat.drapeau_change.connect(_jouer_jingle)
	salle_actuelle = _salle_du_joueur()
	camera.position = _centre_salle(salle_actuelle)
	Etat.salle_courante = salle_actuelle
	_modulation = CanvasModulate.new()
	add_child(_modulation)
	_regler_obscurite(salle_actuelle)
	Etat.secousse.connect(_secouer)
	Etat.repere.connect(_raccompagner)
	Etat.chute.connect(_raccompagner.bind("chute"))
	Etat.pique.connect(_raccompagner.bind("pics"))
	Etat.stele_touchee.connect(_ceremonie_stele)
	Etat.passage.connect(func(ecran, case):
		if not donjon and str(ecran).begins_with("Interieur"):
			joueur.soigner()   # à l'abri dans une maison : tous les cœurs reviennent
		_passer_porte(ecran, case, Etat.passage_texte))
	Etat.drapeau_change.connect(_sur_drapeau)
	Etat.drapeau_change.connect(func(_nom): _inactif = 0.0)
	_creer_hud()
	if OS.is_debug_build():
		add_child(EditeurDecor.creer(self))   # éditeur de décor (F2) : déplacer les objets à la souris
		add_child(EditeurInterieur.creer(self))   # le même dans les maisons du village
	add_child(Dialogue.new())   # boîte de dialogue des habitants
	add_child(Tactile.new())    # joystick + boutons (visibles seulement sur écran tactile)
	add_child(Pause.creer(self))   # menu pause (Échap / P / Start) : reprendre, carte, commandes
	if not donjon:
		add_child(Boutique.new())   # la boutique de Rosine (meubles pour la maison)
		add_child(AchatMaison.new())   # la maison à vendre du village ouest
		add_child(QuetesVillage.new())   # livraison chronométrée et enquête des pommes
		add_child(Serment.new())   # scène de l'adoubement (serment sur le bouclier royal)
	if donjon and cote == "corps":
		_hud_corps = HudVillage.new()   # voie de la force : les cœurs du héros, comme au village
		add_child(_hud_corps)
		_hud_corps.demarrer(joueur)
		_hud_corps.visible = Etat.est("voie_force")
		joueur.coeurs_change.connect(_sur_coeurs_corps)
	if not donjon:
		var hud_village := HudVillage.new()   # cœurs + rubis
		add_child(hud_village)
		hud_village.demarrer(joueur)
		joueur.coeurs_change.connect(_sur_coeurs_village)
		var ambiance := Ambiance.new()   # vent, feuilles, nuages, papillons, oiseaux (extérieur seulement)
		ambiance.camera = camera
		add_child(ambiance)
		_ambiance = ambiance
		_regler_obscurite(salle_actuelle)   # (si on reprend la partie dans une maison)
	Etat.memoriser_position(joueur.position)   # la sauvegarde retient la scène où l'on est
	if Etat.arrivee_ecran != "":   # fondu d'arrivée + message
		if Etat.arrivee_direction != "":
			joueur.direction = Etat.arrivee_direction
			joueur.sprite.play("repos_" + joueur.direction)
			Etat.arrivee_direction = ""
		var texte := Etat.arrivee_texte
		Etat.arrivee_ecran = ""
		Etat.arrivee_texte = ""
		_fondu.modulate.a = 1.0
		create_tween().tween_property(_fondu, "modulate:a", 0.0, 0.8)
		if texte != "":
			get_tree().create_timer(1.0).timeout.connect(func(): Etat.annoncer(texte))


var _hud_corps: CanvasLayer = null


func _sur_coeurs_corps(coeurs: int, _maxi: int) -> void:
	if coeurs > 0:
		return
	for e in get_children():
		if e is Room and e.grille == salle_actuelle and e.monstres_blessent:
			e.ko_dans_la_salle(joueur)


# --- KO au village (poules en colère...) : plus de cœurs -> évanouissement, réveil dans son lit, cœurs rendus ---
var _ko := false


func _sur_coeurs_village(coeurs: int, _maxi: int) -> void:
	if coeurs > 0 or _ko:
		return
	_ko = true
	_evanouir()


func _evanouir() -> void:
	en_transition = true
	joueur.set_physics_process(false)
	joueur.velocity = Vector2.ZERO
	_jouer_son("res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Hit3.wav", -2.0)
	Etat.annoncer("Tu t'évanouis...")
	var chute := create_tween()
	chute.tween_property(joueur.sprite, "rotation", PI / 2.0, 0.35)
	chute.parallel().tween_property(joueur.sprite, "modulate", Color(0.6, 0.6, 0.7), 0.35)
	await get_tree().create_timer(1.5).timeout
	var t := create_tween()
	t.tween_property(_fondu, "modulate:a", 1.0, 0.6)
	await t.finished
	for enfant in get_children():
		if enfant is Ecran and enfant.name == "InterieurHeros":
			joueur.arreter_glissade()
			joueur.position = enfant.position + Vector2(Vector2i(7, 6) * Ecran.TUILE) + Vector2(8, 3)
	joueur.velocity = Vector2.ZERO
	joueur.sprite.rotation = 0.0
	joueur.sprite.modulate = Color.WHITE
	joueur.direction = "bas"
	joueur.sprite.play("repos_bas")
	joueur.soigner()
	_placer_camera()
	Etat.memoriser_position(joueur.position)
	await get_tree().create_timer(1.0).timeout
	t = create_tween()
	t.tween_property(_fondu, "modulate:a", 0.0, 0.8)
	await t.finished
	joueur.set_physics_process(true)
	en_transition = false
	_ko = false
	Etat.annoncer("Tu te réveilles dans ton lit. Les poules, ce n'est pas à prendre à la légère...")


# Où reprendre la partie ? On cherche l'écran par son NOM (la grille a pu changer depuis la sauvegarde) ;
# si la case est devenue bloquée, on prend le point d'arrivée de l'écran ; si l'écran n'existe plus, un écran de repli.
func _position_reprise() -> Vector2:
	var ecrans := {}
	for e in get_children():
		if e is Ecran:
			ecrans[e.name] = e
	if Etat.ecran_sauve == "":
		return Etat.position_sauvee   # (donjons : grille inchangée)
	if ecrans.has(Etat.ecran_sauve):
		var e: Ecran = ecrans[Etat.ecran_sauve]
		var p: Vector2 = e.position + Etat.decalage_sauve
		var dedans := Rect2(Vector2.ZERO, Vector2(Ecran.TAILLE_SALLE)).has_point(Etat.decalage_sauve)
		if dedans and not e.position_bloquee(p):
			return p
		return e.point_arrivee()
	for nom in ["InterieurHeros" if not Etat.est("capitaine_vu") else "PlaceDuCoq", "PlaceDuCoq"]:
		if ecrans.has(nom):
			return ecrans[nom].point_arrivee()
	return Etat.position_sauvee


func _process(delta: float) -> void:
	if en_transition:
		return
	_surveiller_aide(delta)
	_fondu_tunnel()
	if _hud_corps != null:
		_hud_corps.visible = Etat.est("voie_force")
	var nouvelle := _salle_du_joueur()
	if donjon and nouvelle == SORTIE_DONJON and Etat.est("fragment_" + cote):
		if not Etat.est("vue_aerienne_" + cote):
			if VUE_AERIENNE_A_LA_SORTIE:
				_vue = VueAerienne.new(self)
				_vue.jouer(cote)   # on sort du donjon avec l'aile : vue du ciel
			else:   # (désactivée : la vision de la fin v2 la remplace par l'assemblage au parvis, voir CLAUDE.md)
				Etat.noter("vue_aerienne_" + cote)
				_ramener("@village:" + _temple(), Vector2i(12, 12), "Tu ressors de la Forteresse avec le symbole de l'aile. Les stèles du parvis l'attendent !")
		else:
			_ramener("@village:" + _temple(), Vector2i(12, 12), "")   # sorties suivantes : on retourne directement au village
		return
	if nouvelle != salle_actuelle:
		if not _ecran_existe_en(nouvelle):
			# Le joueur sortirait du monde (écran GRIS : rien n'est dessiné là) : on le retient au bord de la salle où il est.
			var origine := Vector2(salle_actuelle * TAILLE_SALLE)
			joueur.position = joueur.position.clamp(origine + Vector2(2, 2), origine + Vector2(TAILLE_SALLE) - Vector2(2, 2))
			joueur.velocity = Vector2.ZERO
			return
		_glisser_vers(nouvelle)


# Y a-t-il un écran (salle, extérieur, intérieur) à cette case de la grille ?
# Passages de côté des salles peintes de la Forteresse : le héros s'efface dans l'ombre de l'arche en s'y enfonçant
# (et réapparaît de même de l'autre côté), au lieu de marcher sur le mur peint.
var _salle_tunnel: Node = null
var _dans_tunnel := false
func _fondu_tunnel() -> void:
	if _salle_tunnel == null or not is_instance_valid(_salle_tunnel) or _salle_tunnel.grille != salle_actuelle:
		_salle_tunnel = null
		for e in get_children():
			if e is Ecran and e.grille == salle_actuelle:
				_salle_tunnel = e
	var a := 1.0
	if _salle_tunnel != null and _salle_tunnel.has_method("opacite_tunnel"):
		a = _salle_tunnel.opacite_tunnel(joueur.position - _salle_tunnel.position)
	if a >= 1.0 and not _dans_tunnel:
		return
	_dans_tunnel = a < 1.0
	var l := lerpf(0.25, 1.0, a)
	joueur.modulate = Color(l, l, minf(l * 1.08, 1.0), a)


func _ecran_existe_en(salle: Vector2i) -> bool:
	for e in get_children():
		if e is Ecran and e.grille == salle:
			return true
	return false


# Dans quelle case de la grille se trouve le joueur ?
func _salle_du_joueur() -> Vector2i:
	return Vector2i(
		floori(joueur.position.x / TAILLE_SALLE.x),
		floori(joueur.position.y / TAILLE_SALLE.y))


func _centre_salle(salle: Vector2i) -> Vector2:
	return Vector2(salle * TAILLE_SALLE) + Vector2(TAILLE_SALLE) / 2.0


# Fait glisser la caméra vers la nouvelle salle ; le joueur est figé pendant ce temps.
func _glisser_vers(salle: Vector2i) -> void:
	en_transition = true
	salle_actuelle = salle
	Etat.salle_courante = salle
	_regler_obscurite(salle)
	_montrer_indice(salle)
	joueur.set_physics_process(false)
	var tween := create_tween()
	tween.tween_property(camera, "position", _centre_salle(salle), DUREE_GLISSEMENT)
	await tween.finished
	Etat.memoriser_position(joueur.position)   # sauvegarde : on reprendra à l'entrée de cette salle
	joueur.set_physics_process(true)
	en_transition = false
	_dire_discours(salle)


# --- Aide VISUELLE (les énigmes n'ont pas de texte) --------------------------------------------------
# Si le joueur reste 50 s dans une salle du donjon sans rien déclencher (aucun coup d'épée, aucun drapeau, pas de changement de salle),
# ou s'il demande « Un indice » dans le menu pause, l'AIDE GUIDÉE de la salle (aide_guidee.gd) affiche un marqueur doré sur le PROCHAIN GESTE à faire
# (frapper tel objet, pousser tel bloc, aller à telle case...) et s'éteint dès qu'il est réussi (le suivant se redemande ; l'aide automatique ne vient qu'une fois par salle). Les salles sans plan d'aide gardent l'ancien anneau
# doré sur les objets à frapper ; les devinettes (stèles-réponses) n'ont AUCUNE aide, volontairement.
const DELAI_AIDE := 50.0
const REPETITION_AIDE := 25.0
var _inactif := 0.0


func _surveiller_aide(delta: float) -> void:
	if not donjon or (cote != "gauche" and cote != "droite") or Etat.en_dialogue:
		_inactif = 0.0
		return
	if Input.is_action_just_pressed("attack"):
		_inactif = 0.0
	_inactif += delta
	if _inactif >= DELAI_AIDE:
		_inactif = DELAI_AIDE - REPETITION_AIDE
		_aide_visuelle()


# `a_la_demande` : le joueur a demandé un indice (menu pause) : en plus des objets à frapper, on entoure aussi les PORTES encore fermées
# de la salle (= ce qu'il faut ouvrir). Utile dans les salles sans objet à frapper (glace, reflet...) où l'aide automatique ne montrait rien.
func _aide_visuelle(a_la_demande := false) -> void:
	var ecran: Ecran = null
	for enfant in get_children():
		if enfant is Ecran and enfant.grille == salle_actuelle:
			ecran = enfant
	if ecran == null:
		return
	if ecran is Room:
		var salle_aidee := ecran as Room
		if not salle_aidee.reponses.is_empty():
			return   # devinette : on ne donne pas la réponse
		if salle_aidee.aide != null and salle_aidee.aide.possede_etapes():
			salle_aidee.aide.activer(a_la_demande)   # UN seul geste montré ; le suivant se redemande
			return
	if "drapeau_porte" in ecran and ecran.drapeau_porte != "" and Etat.est(ecran.drapeau_porte):
		return   # la salle est déjà résolue
	var dalles: bool = ecran is Room and (ecran as Room).aide_dalles()
	if dalles and not a_la_demande:
		return   # salle de dalles : ce sont les dalles encore rouges qui pulsent (pas les pots)
	var cibles: Array[Node2D] = []
	if not dalles:
		for n in get_tree().get_nodes_in_group("frappable"):
			if n is Node2D and ecran.is_ancestor_of(n):
				cibles.append(n)
		for n in cibles:
			if n is Chanteur:   # salle des cloches : le chanteur seul
				cibles = [n]
				break
		for n in cibles:
			_anneau_aide(n)
	if a_la_demande:
		for n in ecran.get_children():
			if n is Porte and not n.ouverte:
				_anneau_aide(n, n.taille() / 2.0, maxf(n.taille().x, n.taille().y) / 18.0)   # (anneau centré sur la porte, à sa taille)


## « Un indice » du menu pause (Pause.gd) : fait pulser ce qu'il faut frapper et les portes à ouvrir dans la salle où l'on est.
func demander_indice() -> void:
	if en_transition or Etat.en_dialogue or not donjon:
		return
	_inactif = 0.0
	_aide_visuelle(true)


func _anneau_aide(cible: Node2D, decalage := Vector2(8, 0), taille := 1.0) -> void:
	var anneau := Line2D.new()
	var points := PackedVector2Array()
	for i in 25:
		points.append(Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)) * 9.0)
	anneau.points = points
	anneau.width = 1.5
	anneau.default_color = Color(1.0, 0.85, 0.35, 0.9)
	anneau.z_index = 50
	anneau.position = cible.position + decalage
	cible.get_parent().add_child(anneau)
	var t := anneau.create_tween().set_loops(2)
	t.tween_property(anneau, "scale", Vector2(2.4, 2.4) * taille, 1.0).from(Vector2(0.5, 0.5) * taille)
	t.parallel().tween_property(anneau, "modulate:a", 0.0, 1.0).from(1.0)
	await get_tree().create_timer(2.2).timeout
	if is_instance_valid(anneau):
		anneau.queue_free()


# Indice d'une salle (export `indice` de Room) : affiché une seule fois, à la première visite.
var _indices_vus := {}


# Parole d'une salle (export `discours`, ex. la salle du choix de la Forteresse) : prononcée une seule fois par partie, à la 1re visite.
func _dire_discours(salle: Vector2i) -> void:
	for enfant in get_children():
		if enfant is Room and enfant.grille == salle and not enfant.discours.is_empty():
			var drapeau := "discours_%s" % enfant.name
			if Etat.est(drapeau):
				return
			Etat.noter(drapeau)
			Etat.dialogue_demande.emit(enfant.nom_discours, enfant.discours)
			return


func _montrer_indice(salle: Vector2i) -> void:
	_inactif = 0.0
	for enfant in get_children():
		if enfant is Ecran and enfant.grille == salle and enfant.indice != "" and not _indices_vus.has(salle):
			_indices_vus[salle] = true
			Etat.annoncer(enfant.indice)


# Sur quel sol marche le joueur (bruit de pas) : demandé à l'écran où il se trouve.
func surface_pas(pos: Vector2) -> String:
	for enfant in get_children():
		if enfant is Ecran and enfant.grille == salle_actuelle:
			return enfant.surface_pas(pos)
	return "dalle"


# Ambiance sonore des ailes du donjon : grondement grave, souffle et gouttes lointaines, en boucle sous la musique.
func _lancer_ambiance_donjon() -> void:
	var flux = load("res://Assets/Sons/ambiance_donjon.wav")
	if not (flux is AudioStreamWAV):
		return
	flux.loop_mode = AudioStreamWAV.LOOP_FORWARD
	flux.loop_begin = 0
	flux.loop_end = flux.data.size() / 2   # 16 bits, mono
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -19.0
	Reglages.vers_musique(lecteur)
	add_child(lecteur)
	lecteur.play()


# Joue la musique en boucle (volume baissé pour ne pas couvrir les futurs bruitages).
const MUSIQUE_INTERIEUR := "res://Assets/Ninja_adventure/Audio/Musics/27 - Chill.ogg"
var _piste_courante := ""


const MUSIQUE_MINIJEU := "res://Assets/Musique/the_ticking_gold_key.mp3"
var _piste_ecran := ""
var _minijeu_musique := false


# Mini-jeu : sa musique remplace celle de l'écran le temps de la partie, puis l'ambiance normale revient.
func musique_minijeu(debut: bool) -> void:
	_minijeu_musique = debut
	_changer_musique(MUSIQUE_MINIJEU if debut else _piste_ecran)


# Passe à une autre musique en fondu (rien si c'est déjà celle qui joue).
func _changer_musique(chemin: String) -> void:
	if _musique == null or chemin == _piste_courante or not ResourceLoader.exists(chemin):
		return
	_piste_courante = chemin
	var flux = load(chemin)
	flux.loop = true
	var t := create_tween()
	t.tween_property(_musique, "volume_db", -40.0, 0.4)
	await t.finished
	if chemin != _piste_courante:
		return   # on a déjà changé d'avis entre-temps
	_musique.stream = flux
	_musique.play()
	create_tween().tween_property(_musique, "volume_db", _volume_piste(chemin), 0.6)


# Volume d'une piste : le réglage de base + sa correction de niveau (toutes les musiques sonnent aussi fort ; Outils/rogner_musiques.py).
func _volume_piste(chemin: String) -> float:
	return VOLUME_MUSIQUE_DB + float(NiveauxMusiques.GAINS.get(chemin, 0.0))


func _lancer_musique() -> void:
	var flux = load(musique)
	if flux == null:
		push_warning("Musique introuvable : " + musique)
		return
	flux.loop = true
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = _volume_piste(musique)
	Reglages.vers_musique(lecteur)
	add_child(lecteur)
	lecteur.play()
	_musique = lecteur
	_piste_courante = musique


# Touche R : recommence la salle où l'on est (les blocs reviennent à leur place).
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1 and OS.is_debug_build():
		_basculer_menu_dev()
		return
	if event.is_action_pressed("reset"):
		recommencer_salle()


## Recommence la salle où l'on est (touche R / Y, ou « Recommencer l'énigme » du menu pause).
func recommencer_salle() -> void:
	if en_transition or Etat.en_dialogue:
		return
	for enfant in get_children():
		if enfant is Ecran and enfant.grille == salle_actuelle:
			if enfant is Room and not enfant.drapeaux_a_rejouer().is_empty():
				_rejouer_salle(enfant)   # salle déjà RÉUSSIE : on la remet comme neuve pour la refaire
			elif enfant is Room and enfant.recommence_au_debut() and enfant.retour != Vector2.ZERO:
				_raccompagner(enfant.retour, "recommencer")   # glace, reflet : on peut être coincé -> retour au début
			else:
				enfant.reinitialiser()


## Sauvegarde MANUELLE (menu pause) : retient l'endroit exact où l'on est, puis copie la partie dans le fichier de sauvegarde manuelle.
func sauvegarder_partie() -> bool:
	Etat.memoriser_position(joueur.position)
	return Etat.sauver_manuel()


## Charge la sauvegarde MANUELLE : fondu au noir, puis la scène sauvegardée est rechargée (via demarrage.tscn).
func charger_partie() -> void:
	if en_transition or not Etat.a_sauvegarde_manuelle():
		return
	en_transition = true
	joueur.set_physics_process(false)
	var t := create_tween()
	t.tween_property(_fondu, "modulate:a", 1.0, 0.5)
	await t.finished
	if not peut_changer_scene:   # (tests automatiques : on ne recharge pas la scène)
		_fondu.modulate.a = 0.0
		joueur.set_physics_process(true)
		en_transition = false
		return
	Etat.charger_manuel()
	get_tree().change_scene_to_file("res://Scenes/demarrage.tscn")


# R dans une salle déjà réussie : on efface SES drapeaux d'énigme (jamais les plumes ni les fragments ramassés),
# puis on recharge la scène, le héros posé au début de la salle : tout redevient comme à la 1re visite
# (blocs, miroirs, plots, cloches, portes de la salle refermées). Les autres salles ne bougent pas.
func _rejouer_salle(salle: Room) -> void:
	en_transition = true
	joueur.set_physics_process(false)
	joueur.velocity = Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(_fondu, "modulate:a", 1.0, 0.35)
	await tween.finished
	for nom in salle.drapeaux_a_rejouer():
		Etat.drapeaux.erase(nom)
	Etat.sauver()
	var depart: Vector2 = salle.retour if salle.retour != Vector2.ZERO else salle.point_arrivee()
	Etat.arrivee_ecran = salle.name
	Etat.arrivee_case = Vector2i(((depart - salle.position - Vector2(8, 3)) / Ecran.TUILE).round())
	Etat.arrivee_direction = "haut"
	Etat.arrivee_texte = ""
	Etat.position_sauvee = Vector2.ZERO
	get_tree().reload_current_scene()


# Petit texte en bas de l'écran pour les messages (Etat.annoncer).
var _etiquette: Label
var _tween_message: Tween
var _iris: ColorRect   # rideau noir en CERCLE (transition de porte à la Zelda) : le cercle se referme sur le héros, puis s'ouvre sur la pièce
const IRIS_OUVERT := 2.3   # rayon (en hauteurs d'écran) où le cercle ne cache plus rien


func _creer_messages() -> void:
	var calque := CanvasLayer.new()
	calque.layer = 3   # au-dessus de la cinématique (calque 2) : le fondu et les messages restent visibles
	add_child(calque)
	# Écran noir pour les fondus (sous le texte, pour que le message reste lisible)
	_fondu = ColorRect.new()
	_fondu.color = Color.BLACK
	_fondu.size = Vector2(TAILLE_SALLE)
	_fondu.modulate.a = 0.0
	_fondu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(_fondu)
	_creer_iris(calque)
	_etiquette = Label.new()
	# Zone de 2 lignes en bas de l'écran : un message trop long passe à la ligne au lieu d'être coupé
	_etiquette.position = Vector2(8, 192)
	_etiquette.size = Vector2(384, 30)
	_etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiquette.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etiquette.add_theme_font_size_override("font_size", 10)
	_etiquette.add_theme_color_override("font_outline_color", Color.BLACK)
	_etiquette.add_theme_constant_override("outline_size", 4)
	_etiquette.modulate.a = 0.0
	calque.add_child(_etiquette)
	Etat.message.connect(_afficher_message)
	# Rappel des touches au début
	await get_tree().create_timer(0.8).timeout
	Etat.annoncer((Noms.VILLAGE if not donjon else Noms.FORTERESSE) + " — Flèches/ZQSD ou stick : bouger   Maj/K ou B : courir   Espace/J ou A : épée   Échap/Start : pause")


func _afficher_message(texte: String) -> void:
	_etiquette.text = texte
	if _tween_message:
		_tween_message.kill()
	_etiquette.modulate.a = 1.0
	_tween_message = create_tween()
	_tween_message.tween_interval(4.0)
	_tween_message.tween_property(_etiquette, "modulate:a", 0.0, 0.8)


# Un son à chaque drapeau levé : jingle "plume" si le drapeau commence par "plume", sinon jingle "énigme".
func _jouer_jingle(nom: String) -> void:
	var flux = load(JINGLE_PLUME if (nom.begins_with("plume") or nom.begins_with("fragment")) else JINGLE_ENIGME)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -2.0
	add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)


# --- Salles sombres -------------------------------------------------------------
var _ambiance: Ambiance
var _modulation: CanvasModulate   # teinte globale : sombre dans une salle sombre, blanche sinon
const COULEUR_NUIT := Color(0.05, 0.055, 0.11)   # plus sombre = plus noir (1,1,1 = pas de nuit)


# Assombrit l'écran si la salle est `sombre` (et allume la lumière du joueur).
func _regler_obscurite(salle: Vector2i) -> void:
	var noir := false
	var dedans := false
	var piste := musique
	for enfant in get_children():
		if enfant is Ecran and enfant.grille == salle:
			noir = enfant.sombre
			dedans = enfant.interieur
			if enfant.musique_ecran != "":
				piste = enfant.musique_ecran
			elif dedans and not donjon:
				piste = MUSIQUE_INTERIEUR
	_piste_ecran = piste
	if not _minijeu_musique:
		_changer_musique(piste)
	if _ambiance:   # pas de vent ni de feuilles dans une maison
		_ambiance.visible = not dedans
		_ambiance.process_mode = Node.PROCESS_MODE_DISABLED if dedans else Node.PROCESS_MODE_INHERIT
	var tween := create_tween()
	tween.tween_property(_modulation, "color", COULEUR_NUIT if noir else Color.WHITE, 0.4)
	joueur.regler_lumiere(noir)


# Petite secousse de l'écran (une porte s'ouvre).
func _secouer() -> void:
	var tween := create_tween()
	for i in 6:
		tween.tween_property(camera, "offset", Vector2(randf_range(-3, 3), randf_range(-2, 2)), 0.04)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)


# --- Repéré par une sentinelle ---------------------------------------------------
const SON_ALERTE := "res://Assets/Ninja_adventure/Audio/Sounds/Alert/Alert.wav"
const SON_CHUTE := "res://Assets/Ninja_adventure/Audio/Sounds/Whoosh & Slash/Whoosh.wav"
const SON_PIQUE := "res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Hit1.wav"
var _fondu: ColorRect
var _raccompagnement := false


# Un garde ramène le joueur à l'entrée de la plume : alerte, fondu au noir, retour, la salle est remise à zéro.
# `raison` : "garde" (repéré par une sentinelle), "chute" (tombé dans un trou), "pics" (marché sur des pics sortis),
# "recommencer" (touche R dans une salle de glace).
func _raccompagner(retour: Vector2, raison := "garde") -> void:
	var echelle_heros: Vector2 = joueur.sprite.scale   # (chaque héros a sa propre échelle : ne jamais remettre 1 !)
	var chute := raison == "chute"
	if _raccompagnement:
		return
	_raccompagnement = true
	en_transition = true
	joueur.set_physics_process(false)
	joueur.velocity = Vector2.ZERO
	var salle_reperee := salle_actuelle
	if chute:
		_jouer_son(SON_CHUTE, -4.0)
		var t_chute := create_tween()
		t_chute.tween_property(joueur.sprite, "scale", Vector2(0.1, 0.1), 0.5)
		t_chute.parallel().tween_property(joueur.sprite, "rotation", 3.0, 0.5)
	var flux = load(SON_ALERTE) if raison == "garde" else null
	if flux != null:
		var lecteur := AudioStreamPlayer.new()
		lecteur.stream = flux
		add_child(lecteur)
		lecteur.play()
		lecteur.finished.connect(lecteur.queue_free)
	if raison == "garde":
		Etat.annoncer("Repéré !")
	elif raison == "recommencer":
		pass   # (R : le fondu suffit)
	elif raison == "pics":
		_jouer_son(SON_PIQUE, -2.0)
		joueur.sprite.modulate = Color(1.0, 0.4, 0.4)
	await get_tree().create_timer(0.7).timeout
	var tween := create_tween()
	tween.tween_property(_fondu, "modulate:a", 1.0, 0.4)
	await tween.finished
	joueur.arreter_glissade()
	joueur.position = retour
	joueur.velocity = Vector2.ZERO
	joueur.sprite.scale = echelle_heros
	joueur.sprite.rotation = 0.0
	joueur.sprite.modulate = Color.WHITE
	for enfant in get_children():
		if enfant is Ecran and enfant.grille == salle_reperee:
			enfant.reinitialiser()
	salle_actuelle = _salle_du_joueur()
	Etat.salle_courante = salle_actuelle
	camera.position = _centre_salle(salle_actuelle)
	_regler_obscurite(salle_actuelle)
	await get_tree().create_timer(0.4).timeout
	tween = create_tween()
	tween.tween_property(_fondu, "modulate:a", 0.0, 0.4)
	await tween.finished
	joueur.set_physics_process(true)
	en_transition = false
	_raccompagnement = false


# --- Mode développeur (touche F1, seulement quand on lance le jeu depuis Godot) -------------
# Un menu avec un bouton par salle : on y est téléporté directement, pour tester sans tout refaire.
var _menu_dev: Control


func _basculer_menu_dev() -> void:
	if _menu_dev == null:
		_creer_menu_dev()
	_menu_dev.visible = not _menu_dev.visible
	joueur.set_physics_process(not _menu_dev.visible and not en_transition)


func _creer_menu_dev() -> void:
	var calque := CanvasLayer.new()
	calque.layer = 10
	add_child(calque)
	# Le menu est plus grand que l'écran (400x224) : on le met dans une zone DÉFILANTE (molette de la souris) pour qu'il soit toujours lisible en entier.
	var defil := ScrollContainer.new()
	defil.position = Vector2(4, 4)
	defil.custom_minimum_size = Vector2(392, 216)
	defil.size = Vector2(392, 216)
	calque.add_child(defil)
	var panneau := PanelContainer.new()
	panneau.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defil.add_child(panneau)
	var boite := VBoxContainer.new()
	panneau.add_child(boite)
	var titre := Label.new()
	titre.text = "MODE DÉVELOPPEUR (F1 fermer, molette = défiler) | F2 = éditeur de décor : déplacer les objets à la souris"
	titre.add_theme_font_size_override("font_size", 8)
	titre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titre.custom_minimum_size = Vector2(370, 0)
	boite.add_child(titre)
	var grille := GridContainer.new()
	grille.columns = 6
	boite.add_child(grille)
	var bouton_cine := Button.new()
	bouton_cine.text = "Vue aérienne aile " + cote
	bouton_cine.add_theme_font_size_override("font_size", 8)
	bouton_cine.focus_mode = Control.FOCUS_NONE
	bouton_cine.pressed.connect(_dev_cinematique)
	boite.add_child(bouton_cine)
	var bouton_stele := Button.new()
	bouton_stele.text = "Test stèles : donner les 2 fragments (stèles et forêt remises)"
	bouton_stele.add_theme_font_size_override("font_size", 8)
	bouton_stele.focus_mode = Control.FOCUS_NONE
	bouton_stele.pressed.connect(_dev_test_stele)
	boite.add_child(bouton_stele)
	var bouton_assemblage := Button.new()
	bouton_assemblage.text = "Rejouer la cinématique d'assemblage du coq"
	bouton_assemblage.add_theme_font_size_override("font_size", 8)
	bouton_assemblage.focus_mode = Control.FOCUS_NONE
	bouton_assemblage.pressed.connect(_dev_assemblage)
	boite.add_child(bouton_assemblage)
	var bouton_vieille := Button.new()
	bouton_vieille.text = "Simuler une vieille sauvegarde (village)"
	bouton_vieille.add_theme_font_size_override("font_size", 8)
	bouton_vieille.focus_mode = Control.FOCUS_NONE
	bouton_vieille.pressed.connect(func():
		Etat.simuler_ancienne_sauvegarde()
		Etat.charger()
		get_tree().change_scene_to_file("res://Scenes/demarrage.tscn"))
	boite.add_child(bouton_vieille)
	var bouton_zero := Button.new()
	bouton_zero.text = "Remettre à zéro les énigmes de ce lieu (retester)"
	bouton_zero.add_theme_font_size_override("font_size", 8)
	bouton_zero.focus_mode = Control.FOCUS_NONE
	bouton_zero.pressed.connect(_dev_remettre_a_zero)
	boite.add_child(bouton_zero)
	var bouton_effacer := Button.new()
	bouton_effacer.text = "Effacer la sauvegarde (nouvelle partie)"
	bouton_effacer.add_theme_font_size_override("font_size", 8)
	bouton_effacer.focus_mode = Control.FOCUS_NONE
	bouton_effacer.pressed.connect(_dev_nouvelle_partie)
	boite.add_child(bouton_effacer)
	for lieu in [["village", "Aller au village"], ["donjon", "Aller à l'aile gauche"], ["aile_droite", "Aller à l'aile droite"], ["corps", "Aller au Gardien (fin)"]]:
		if SCENES[lieu[0]] == scene_file_path:
			continue
		var bouton_scene := Button.new()
		bouton_scene.text = lieu[1]
		bouton_scene.add_theme_font_size_override("font_size", 8)
		bouton_scene.focus_mode = Control.FOCUS_NONE
		bouton_scene.pressed.connect(_dev_changer_scene.bind(SCENES[lieu[0]]))
		boite.add_child(bouton_scene)
	for enfant in get_children():
		if enfant is Ecran:
			var bouton := Button.new()
			bouton.text = enfant.name
			bouton.add_theme_font_size_override("font_size", 8)
			bouton.focus_mode = Control.FOCUS_NONE
			bouton.pressed.connect(_teleporter.bind(enfant))
			grille.add_child(bouton)
	_menu_dev = defil
	_menu_dev.visible = false   # (le menu est créé fermé : _basculer_menu_dev l'ouvre ; avant, la 1re pression de F1 le fermait aussitôt)


# Passe du village au donjon (ou l'inverse). `cible` = "@donjon:Ecran" ou "@village:Ecran" ; le joueur arrive dans cet écran, à cette case.
func _changer_de_scene(cible: String, case: Vector2i, texte: String) -> void:
	var morceaux := cible.substr(1).split(":")
	Etat.arrivee_ecran = morceaux[1]
	Etat.arrivee_case = case
	Etat.arrivee_texte = texte
	Etat.position_sauvee = Vector2.ZERO   # la position sera mémorisée à l'arrivée
	get_tree().change_scene_to_file(SCENES.get(morceaux[0], SCENES["village"]))


# Mode développeur : les deux fragments sont donnés, la forêt du parvis est remise, et on va devant la stèle.
func _dev_test_stele() -> void:
	Etat.noter("fragment_gauche")
	Etat.noter("fragment_droite")
	for nom in ["corps_revele", "stele_gauche", "stele_droite"]:
		Etat.drapeaux.erase(nom)
	Etat.sauver()
	_changer_de_scene("@village:Parvis", Vector2i(12, 8), "Monte vers chaque stèle pour y déposer le symbole d'une aile.")


# Mode développeur : efface TOUS les drapeaux d'énigme / de combat des salles de ce lieu (plumes et fragments compris),
# ainsi que le choix de voie, les discours et la fin de l'épreuve : on peut tout refaire, voie de la force comme voie de la sagesse.
func _dev_remettre_a_zero() -> void:
	for enfant in get_children():
		if enfant is Room:
			for nom in enfant.drapeaux_a_rejouer(true):
				Etat.drapeaux.erase(nom)
	if cote == "corps":
		for nom in ["voie_force", "voie_sagesse", "epreuve_reussie", "fin_paix", "fin_combat"]:
			Etat.drapeaux.erase(nom)
		for nom in Etat.drapeaux.keys():
			if String(nom).begins_with("discours_"):
				Etat.drapeaux.erase(nom)
	Etat.sauver()
	Etat.position_sauvee = Vector2.ZERO
	var nom_salle := ""
	for enfant in get_children():
		if enfant is Ecran and enfant.grille == salle_actuelle:
			nom_salle = enfant.name
	Etat.arrivee_ecran = nom_salle
	Etat.arrivee_case = Vector2i(12, 11)
	Etat.arrivee_direction = "haut"
	Etat.arrivee_texte = "[dev] énigmes remises à zéro"
	get_tree().reload_current_scene()


func _dev_nouvelle_partie() -> void:
	Etat.effacer()
	get_tree().change_scene_to_file("res://Scenes/demarrage.tscn")


func _dev_changer_scene(chemin: String) -> void:
	get_tree().change_scene_to_file(chemin)


func _dev_assemblage() -> void:
	_menu_dev.visible = false
	en_transition = true
	joueur.set_physics_process(false)
	await Assemblage.jouer(self)
	en_transition = false
	joueur.set_physics_process(true)


func _dev_cinematique() -> void:
	_menu_dev.visible = false
	_vue = VueAerienne.new(self)
	_vue.jouer(cote)


func _teleporter(salle: Ecran) -> void:
	if _menu_dev:
		_menu_dev.visible = false
	joueur.arreter_glissade()
	joueur.position = salle.point_arrivee()
	joueur.velocity = Vector2.ZERO
	salle_actuelle = _salle_du_joueur()
	Etat.salle_courante = salle_actuelle
	camera.position = _centre_salle(salle_actuelle)
	_regler_obscurite(salle_actuelle)
	_montrer_indice(salle_actuelle)
	joueur.set_physics_process(true)
	Etat.memoriser_position(joueur.position)
	Etat.annoncer("[dev] " + salle.name)


# --- Fin d'aile : retour à l'entrée, puis VUE AÉRIENNE en sortant du donjon ---------------
# 1) On ramasse le fragment : une force ramène le joueur à l'Entrée, la grande porte du sud du
#    vestibule s'ouvre (porte H, drapeau fragment_gauche).
# 2) Quand le joueur SORT par cette porte, la caméra s'envole : vu du ciel, le plan des salles
#    qu'il a parcourues dessine une aile. L'aile pivote et rejoint le corps du donjon
#    (le grand blason de pierre, pas encore construit), puis devient l'aile rouge du blason.
# Images : Assets/Gemini/embleme/blason_*.png, fabriquées par Outils/fabriquer_objets.py.
# Le plan vu du ciel est fabriqué EN CODE à partir des plans (`layout`) des salles : si on
# modifie le donjon, la vue aérienne suit toute seule.
const DOSSIER_BLASON := "res://Assets/Gemini/embleme/"
const CENTRE_BLASON := Vector2(200, 112)   # centre du blason à l'écran (l'écran fait 400x224)
const TAILLE_BLASON := Vector2(244, 132)   # taille de blason_socle.png
# Racine de chaque aile dans l'image (affichée par fabriquer_objets.py) = point où l'aile s'accroche au corps
const PIVOTS := {"gauche": Vector2(98, 61), "droite": Vector2(146, 61)}
var _vue: VueAerienne   # garde la cinématique en vie (un RefCounted sans propriétaire est libéré au 1er await : écran noir)
const VUE_AERIENNE_A_LA_SORTIE := true    # vue du ciel à la sortie d'une aile (l'aile seule, 5 plumes qui s'allument)
const SORTIE_DONJON := Vector2i(0, 2)      # l'écran sous le vestibule = dehors
const SON_ENVOL := "res://Assets/Ninja_adventure/Audio/Sounds/Whoosh & Slash/Launch.wav"
const SON_REVELATION := "res://Assets/Ninja_adventure/Audio/Jingles/Secret1.wav"
const SON_PIVOT := "res://Assets/Ninja_adventure/Audio/Sounds/Whoosh & Slash/Whoosh.wav"
const SON_EMBOITE := "res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Impact5.wav"
const JINGLE_BLASON := "res://Assets/Ninja_adventure/Audio/Jingles/Secret2.wav"
# Couleurs du plan vu du ciel
const CIEL_HERBE := Color(0.149, 0.259, 0.173)
const CIEL_SOL := Color(0.808, 0.761, 0.643)
const CIEL_MUR := Color(0.282, 0.259, 0.329)
const ECHELLE_AILE := Vector2(0.5, 1.15)   # forme finale du plan pour épouser l'empreinte de l'aile (x = épine, y = plumes)
const CIEL_OR := Color(0.980, 0.784, 0.314)
var _musique: AudioStreamPlayer


# RETOUR RAPIDE : après une plume (1 à 4), une force ramène le joueur dans l'épine, devant la porte
# qui vient de s'ouvrir ; après le fragment, à l'Entrée. Plus besoin de refaire le chemin à vide.
func _sur_drapeau(nom: String) -> void:
	_maj_hud()
	if not donjon:
		return
	if nom == "fragment_" + cote:
		await get_tree().create_timer(1.8).timeout   # laisser le temps au jingle et au message
		await _ramener("Entree", Vector2i(12, 9), "Une force t'a ramené à l'entrée. La grande porte du vestibule est ouverte : sors de la Forteresse !")
		await _montrer_ouverture(Vector2i(0, 1))   # la caméra descend vers le vestibule : la grande porte du sud est ouverte
		return
	for n in range(1, 5):
		if nom == _plume(n):
			await get_tree().create_timer(1.8).timeout
			await _ramener("Epine%d" % n, Vector2i(12, 6), "Une force t'a ramené dans l'épine de l'aile. La porte de " + ("l'est" if cote == "gauche" else "l'ouest") + " est ouverte !")
			await _montrer_ouverture(Vector2i(1, 0) if cote == "gauche" else Vector2i(-1, 0))   # on voit la suite du couloir qui vient de s'ouvrir


# Après une plume ou le fragment : la caméra glisse vers la zone qui vient de s'ouvrir, s'y arrête un instant, puis revient.
# Sans cela on croit que le couloir est simplement fini : là, on VOIT que quelque chose s'est ouvert plus loin.
func _montrer_ouverture(decalage: Vector2i) -> void:
	var cible := salle_actuelle + decalage
	if en_transition or not _ecran_existe_en(cible):
		return
	en_transition = true
	joueur.set_physics_process(false)
	var t := create_tween()
	t.tween_property(camera, "position", _centre_salle(cible), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(1.3)
	t.tween_property(camera, "position", _centre_salle(salle_actuelle), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	joueur.set_physics_process(true)
	en_transition = false


# Nom du drapeau de la plume n de CETTE aile : "plume1" (aile gauche), "plumeD1" (aile droite).
func _plume(n: int) -> String:
	return ("plume%d" if cote == "gauche" else "plumeD%d") % n


# L'écran du village devant le temple de cette aile.
func _temple() -> String:
	return "TempleGauche" if cote == "gauche" else "TempleDroit"


# Fondu au noir, le joueur est posé dans la salle `nom_salle`, sur la case `case`.
const SON_PORTE := "res://Assets/Sons/porte.wav"   # fabriqué par Outils/fabriquer_sons.py


# Passage d'une porte (maison, temple) : on pousse la porte (bruit + un pas vers l'intérieur ou l'extérieur), puis fondu et arrivée juste derrière la porte, dans le bon sens.
func _passer_porte(nom: String, case: Vector2i, texte: String) -> void:
	if en_transition:
		return
	var depart: Ecran = null
	var arrivee: Ecran = null
	for e in get_children():
		if e is Ecran:
			if e.grille == salle_actuelle:
				depart = e
			if e.name == nom:
				arrivee = e
	var pas := Vector2.ZERO
	if nom.begins_with("@donjon") or nom.begins_with("@aile_droite") or nom.begins_with("@corps"):
		pas = Vector2.UP
	elif nom.begins_with("@village") and donjon:
		pas = Vector2.DOWN   # on SORT du donjon : un pas vers la porte
	elif arrivee != null and depart != null and arrivee.interieur != depart.interieur:
		pas = Vector2.UP if arrivee.interieur else Vector2.DOWN
	if pas != Vector2.ZERO:
		var dir := "haut" if pas == Vector2.UP else "bas"
		en_transition = true
		joueur.set_physics_process(false)
		joueur.velocity = Vector2.ZERO
		if pas == Vector2.UP and depart != null and not depart.interieur:   # la porte s'ouvre devant le héros
			var local := joueur.position - depart.position
			depart.ouvrir_porte(Vector2i(floori(local.x / Ecran.TUILE), floori(local.y / Ecran.TUILE)), 1.0)
			await get_tree().create_timer(0.25).timeout
		joueur.set_physics_process(false)
		joueur.velocity = Vector2.ZERO
		joueur.direction = dir
		joueur.sprite.play("marche_" + dir)
		joueur._jouer_son(SON_PORTE, -3.0)
		var entre := pas == Vector2.UP and depart != null and not depart.interieur   # il ENTRE dans un bâtiment
		var t := create_tween().set_parallel(true)
		if entre:
			# il est déjà sur le seuil : un tout petit pas et il s'efface aussitôt dans l'encadrement (on ne le voit plus « traverser » la façade)
			t.tween_property(joueur, "position", joueur.position + pas * 5.0, 0.18)
			t.tween_property(joueur, "modulate:a", 0.0, 0.16)
		else:
			t.tween_property(joueur, "position", joueur.position + pas * 12.0, 0.28)
		await t.finished
		joueur.modulate.a = 1.0
		en_transition = false
		Etat.arrivee_direction = dir
	var iris_ok := pas != Vector2.ZERO and not nom.begins_with("@")   # porte d'un bâtiment du même monde : cercle qui se referme
	await _ramener(nom, case, texte, iris_ok)
	if pas == Vector2.DOWN and arrivee != null and not arrivee.interieur:   # on sort : la porte est ouverte derrière le héros
		arrivee.ouvrir_porte(case + Vector2i(0, -1), 0.8)
	if pas != Vector2.ZERO and not nom.begins_with("@"):
		joueur.direction = Etat.arrivee_direction
		joueur.sprite.play("repos_" + joueur.direction)
		Etat.arrivee_direction = ""


# --- Transition de porte « à la Zelda » : un cercle noir se referme sur le héros, la pièce change, le cercle s'ouvre sur lui ---
func _creer_iris(calque: CanvasLayer) -> void:
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform vec2 centre = vec2(0.5, 0.5);
uniform float rayon = 2.3;
uniform float ratio = 1.7857143;
void fragment() {
	float d = length((UV - centre) * vec2(ratio, 1.0));
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(rayon - 0.012, rayon + 0.012, d));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_iris = ColorRect.new()
	_iris.size = Vector2(TAILLE_SALLE)
	_iris.material = mat
	_iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_iris.visible = false
	calque.add_child(_iris)


# Position d'un point du monde sur l'écran (0..1 en largeur et en hauteur), caméra comprise.
func _pos_ecran(pos: Vector2) -> Vector2:
	var coin := camera.position - Vector2(TAILLE_SALLE) / 2.0
	return ((pos + Vector2(0, -8) - coin) / Vector2(TAILLE_SALLE)).clamp(Vector2(0.02, 0.02), Vector2(0.98, 0.98))


func _iris_vers(centre: Vector2, de: float, vers: float, duree: float) -> void:
	_iris.visible = true
	var mat := _iris.material as ShaderMaterial
	mat.set_shader_parameter("centre", centre)
	var t := create_tween()
	t.tween_method(func(r): mat.set_shader_parameter("rayon", r), de, vers, duree).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	if vers >= IRIS_OUVERT:
		_iris.visible = false


func _ramener(nom_salle: String, case: Vector2i, texte: String, iris := false) -> void:
	if en_transition:
		await get_tree().create_timer(0.8).timeout   # une autre transition se termine
		if en_transition:
			return
	en_transition = true
	joueur.set_physics_process(false)
	var t: Tween
	if iris and not nom_salle.begins_with("@"):
		await _iris_vers(_pos_ecran(joueur.position), IRIS_OUVERT, 0.0, 0.32)
	else:
		iris = false
		t = create_tween()
		t.tween_property(_fondu, "modulate:a", 1.0, 0.6)
		await t.finished
	if nom_salle.begins_with("@"):   # "@donjon:Vestibule" / "@village:TempleGauche" : autre scène
		_changer_de_scene(nom_salle, case, texte)
		return
	for enfant in get_children():
		if enfant is Ecran and enfant.name == nom_salle:
			joueur.arreter_glissade()
			joueur.position = enfant.position + Vector2(case * Ecran.TUILE) + Vector2(8, 3)
	joueur.velocity = Vector2.ZERO
	var entre := iris and Etat.arrivee_direction == "haut"   # il entre dans un bâtiment : il apparaît sur le seuil et fait un pas dans la pièce
	if entre:
		joueur.position.y += 9.0
		joueur.sprite.play("marche_haut")
	_placer_camera()
	_montrer_indice(salle_actuelle)
	Etat.memoriser_position(joueur.position)
	if iris:
		await get_tree().create_timer(0.12).timeout
		await _iris_vers(_pos_ecran(joueur.position), 0.0, IRIS_OUVERT, 0.4)
		if entre:
			var pas_entree := create_tween()
			pas_entree.tween_property(joueur, "position:y", joueur.position.y - 9.0, 0.3)
			await pas_entree.finished
	else:
		await get_tree().create_timer(0.4).timeout
		t = create_tween()
		t.tween_property(_fondu, "modulate:a", 0.0, 0.6)
		await t.finished
	joueur.set_physics_process(true)
	en_transition = false
	if texte != "":
		Etat.annoncer(texte)


# Caméra et obscurité calées sur la salle où se trouve le joueur (sans glissement).
func _placer_camera() -> void:
	salle_actuelle = _salle_du_joueur()
	Etat.salle_courante = salle_actuelle
	camera.position = _centre_salle(salle_actuelle)
	_regler_obscurite(salle_actuelle)


# Charge une image ; si Godot ne l'a pas encore importée, la lit directement dans le fichier.
func _texture(chemin: String) -> Texture2D:
	var tex = load(chemin) if ResourceLoader.exists(chemin) else null
	if tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(chemin))
		if img != null:
			tex = ImageTexture.create_from_image(img)
	return tex


func _jouer_son(chemin: String, volume_db := 0.0) -> void:
	var flux = load(chemin)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = volume_db
	add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)


func _sprite(texture: Texture2D, pos: Vector2, parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.centered = false
	s.position = pos
	parent.add_child(s)
	return s


# --- HUD : les 5 plumes de l'aile, en haut à gauche ------------------------------------
# Une plume grise = pas encore obtenue ; dorée = obtenue. Le fragment d'aile s'ajoute à côté.
var _hud: CanvasLayer
var _icones_plumes: Array[Sprite2D] = []
var _icone_fragment: Sprite2D
var _icone_cle: Sprite2D   # petite clé : visible tant qu'on porte une clé qui n'a pas encore servi
const TEINTE_MANQUANTE := Color(0.12, 0.12, 0.18, 0.75)


func _creer_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 3
	add_child(_hud)
	var plume := _texture("res://Assets/Gemini/tuiles/plume_doree.png")
	for i in 5:
		var icone := _sprite(plume, Vector2(4 + i * 11, 3), _hud)
		_icones_plumes.append(icone)
	_icone_fragment = _sprite(_texture("res://Assets/Gemini/tuiles/fragment_aile.png"), Vector2(62, 1), _hud)
	if cote == "gauche":   # l'image de base est une aile DROITE : celle de gauche est retournée
		_icone_fragment.flip_h = true
	_icone_cle = _sprite(_texture("res://Assets/Gemini/tuiles/cle.png"), Vector2(4, 16), _hud)
	_hud.visible = donjon and cote in ["gauche", "droite"]   # les plumes ne s'affichent que dans les ailes du donjon
	_maj_hud()


func _maj_hud() -> void:
	for i in 5:
		_icones_plumes[i].modulate = Color.WHITE if Etat.est(_plume(i + 1)) else TEINTE_MANQUANTE
	# plume 5 = le fragment (la plume 5 n'a pas de plume dorée : sa récompense est le fragment)
	if Etat.est("fragment_" + cote):
		_icones_plumes[4].modulate = Color.WHITE
	_icone_fragment.visible = false   # (l'icône d'aile à droite des plumes a été retirée : la 5e plume s'allume avec le fragment)
	# Clé en poche : une salle de cette aile a sa clé (drapeau_cle) mais sa porte à serrure n'est pas encore ouverte
	var cle := false
	for e in get_children():
		if e is Room and e.drapeau_cle != "" and Etat.est(e.drapeau_cle) and not Etat.est(e.drapeau_serrure):
			cle = true
	if _icone_cle.visible != cle and cle:   # elle vient d'arriver : petit rebond
		_icone_cle.scale = Vector2(1.8, 1.8)
		create_tween().tween_property(_icone_cle, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
	_icone_cle.visible = cle


# --- Les STÈLES-PATTES (parvis) -----------------------------------------------------------------------
# Deux stèles en forme de pattes de coq. On y dépose, une aile après l'autre (la gauche d'abord : un garde barre la droite), le symbole
# rapporté du donjon (le fragment d'aile). Quand les DEUX sont déposés, un mécanisme se met en marche : la terre tremble, la forêt s'écarte
# et un chemin mène vers le nord, à la QUEUE du coq (l'entrée du donjon final).
# (La cinématique d'assemblage vue du ciel viendra plus tard : voir CLAUDE.md, « vision de la fin v2 ».)
# Lancée par le passage "$stele_g" / "$stele_d" (ecran.gd), seulement quand le joueur MONTE vers la stèle.
const SON_GRONDEMENT := "res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Impact.wav"
var peut_changer_scene := true   # faux pendant les tests automatiques (on ne recharge pas la scène)


func _ecran_nomme(nom: String) -> Ecran:
	for e in get_children():
		if e is Ecran and e.name == nom:
			return e
	return null


func _ceremonie_stele(cote_stele: String) -> void:
	if en_transition or joueur.direction != "haut":
		return
	var drapeau := "stele_" + cote_stele
	if Etat.est(drapeau):
		return   # le symbole est déjà là : la stèle brille
	if not Etat.est("fragment_" + cote_stele):
		Etat.annoncer("Un creux en forme d'aile attend ici...")
		return
	en_transition = true
	joueur.set_physics_process(false)
	joueur.velocity = Vector2.ZERO
	var parvis := _ecran_nomme("Parvis") as Exterieur
	var cible := parvis.position_niche(cote_stele) if parvis else joueur.position + Vector2(0, -40)
	# 1) le symbole de l'aile vole du héros vers la niche de la stèle
	var symbole := Sprite2D.new()
	symbole.texture = _texture("res://Assets/Gemini/tuiles/fragment_aile.png")
	symbole.flip_h = cote_stele == "gauche"
	symbole.z_index = 5
	symbole.position = joueur.position + Vector2(0, -14)
	add_child(symbole)
	var t := create_tween().set_parallel()
	t.tween_property(symbole, "position", cible, 1.1).set_trans(Tween.TRANS_SINE)
	t.tween_property(symbole, "scale", Vector2(0.45, 0.45), 1.1)
	await t.finished
	symbole.queue_free()
	# 2) clac : la stèle s'illumine
	_jouer_son(SON_EMBOITE)
	_jouer_son(JINGLE_BLASON, -2.0)
	if parvis:
		parvis.allumer_stele(cote_stele)
	Etat.noter(drapeau)
	_secouer()
	await get_tree().create_timer(0.9).timeout
	if Etat.est("stele_gauche") and Etat.est("stele_droite"):
		await _mecanisme_stele(parvis)
	else:
		en_transition = false
		joueur.set_physics_process(true)


# Les deux symboles sont déposés : tout se met en marche.
func _mecanisme_stele(parvis: Exterieur) -> void:
	Etat.annoncer("Les deux symboles brillent... quelque chose se met en marche !")
	# le jour tombe sur le Parvis : la cinématique qui suit se passe au crépuscule (même ambiance que l'image du château)
	if _modulation:
		create_tween().tween_property(_modulation, "color", Color(0.42, 0.48, 0.78), 3.5)
	if _musique:
		create_tween().tween_property(_musique, "volume_db", -30.0, 1.0)
	for i in 3:
		_jouer_son(SON_GRONDEMENT, -6.0)
		_secouer()
		await get_tree().create_timer(0.45).timeout
	if parvis:
		_jouer_son(SON_ENVOL, -4.0)
		parvis.ecarter_foret(Rect2i(11, 0, 3, 3), (12 + 0.5) * Ecran.TUILE)   # les arbres du milieu (colonnes 9-12) s'écartent ; ceux des côtés restent et cachent les jambes des griffes
		Etat.annoncer("La forêt s'écarte devant toi... un chemin mène vers le nord.")
		for i in 4:
			_secouer()
			await get_tree().create_timer(0.6).timeout
		await get_tree().create_timer(1.2).timeout
	# LA GRANDE CINÉMATIQUE : le château-coq s'envole, ses ailes s'emboîtent, il se repose (Scripts/assemblage.gd).
	# Elle finit sur un écran noir ; on le garde pendant le rechargement du parvis.
	if peut_changer_scene:
		await Assemblage.jouer(self)
		_fondu.modulate.a = 1.0
	else:
		var t := create_tween()
		t.tween_property(_fondu, "modulate:a", 1.0, 0.6)
		await t.finished
	Etat.noter("corps_revele")
	if peut_changer_scene:
		_changer_de_scene("@village:Parvis", Vector2i(12, 7), "La forêt s'est écartée. Au nord, une grande bâtisse se dresse...")
	else:
		_fondu.modulate.a = 0.0
		en_transition = false
		joueur.set_physics_process(true)
