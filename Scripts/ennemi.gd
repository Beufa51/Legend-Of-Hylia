extends CharacterBody2D
class_name Ennemi
# Un MONSTRE optionnel (la propriété à vendre est infestée). Aucune attaque à distance : il se promène, te poursuit si tu
# t'approches, te touche au contact (1 cœur, jamais plus ; à 0 cœur on se réveille dans son lit). Deux ou trois coups de lance le battent.
# Il lâche des rubis. Les planches sont celles du pack Ninja Adventure (64x64 : 4 colonnes = bas, haut, gauche, droite ; lignes = images).
# Pack Craftpix (dossier ennemies/, planches fabriquées par Outils/traiter_ennemis.py dans Assets/Ennemis/) : 3 plantes carnivores (pixel art 64x64, 6 images)
# et 3 gobelins (cases de 96 px = 3x la taille jeu, affichés à 1/3 en filtre linéaire). Même format : 4 colonnes = directions, lignes = images.
# POUR UN AUTRE PACK : ajouter un type dans TYPES ("images" = lignes de l'animation de marche, "hd" = planche 3x, "decalage" = position du sprite).

signal vaincu

const DOSSIER := "res://Assets/Ninja_adventure/Actor/Monster/"
const TYPES := {
	"slime":      {"image": DOSSIER + "Slime/Slime.png",           "case": 16, "pv": 2, "vitesse": 26.0, "vue": 72.0, "gain": 5},
	"champignon": {"image": DOSSIER + "Mushroom/mushroom.png",     "case": 16, "pv": 1, "vitesse": 20.0, "vue": 56.0, "gain": 2},
	"crane":      {"image": DOSSIER + "Skull/SpriteSheet.png",     "case": 16, "pv": 2, "vitesse": 36.0, "vue": 84.0, "gain": 9},
	"plante_rouge":    {"image": "res://Assets/Ennemis/plante_rouge.png",    "case": 64, "pv": 2, "vitesse": 22.0, "vue": 64.0, "gain": 6,  "images": [0, 1, 2, 3, 4, 5], "decalage": Vector2(0, -12), "rayon": 7.0, "contact": 9.0},
	"plante_bleue":    {"image": "res://Assets/Ennemis/plante_bleue.png",    "case": 64, "pv": 2, "vitesse": 24.0, "vue": 64.0, "gain": 6,  "images": [0, 1, 2, 3, 4, 5], "decalage": Vector2(0, -12), "rayon": 7.0, "contact": 9.0},
	"plante_violette": {"image": "res://Assets/Ennemis/plante_violette.png", "case": 64, "pv": 3, "vitesse": 28.0, "vue": 72.0, "gain": 9,  "images": [0, 1, 2, 3, 4, 5], "decalage": Vector2(0, -12), "rayon": 7.0, "contact": 9.0},
	"gobelin":         {"image": "res://Assets/Ennemis/gobelin.png",         "case": 128, "pv": 2, "vitesse": 34.0, "vue": 80.0, "gain": 8,  "images": [0, 1, 2, 3], "hd": true, "anim": true, "decalage": Vector2(0, -5), "rayon": 6.5, "contact": 8.0},
	"gobeline":        {"image": "res://Assets/Ennemis/gobeline.png",        "case": 128, "pv": 2, "vitesse": 38.0, "vue": 80.0, "gain": 8,  "images": [0, 1, 2, 3], "hd": true, "anim": true, "decalage": Vector2(0, -5), "rayon": 6.5, "contact": 8.0},
	"chef_gobelin":    {"image": "res://Assets/Ennemis/chef_gobelin.png",    "case": 128, "pv": 4, "vitesse": 30.0, "vue": 90.0, "gain": 25, "images": [0, 1, 2, 3], "hd": true, "anim": true, "decalage": Vector2(0, -6), "rayon": 8.0, "contact": 10.0},
	# SQUELETTE (pack de Micaelle Britto, Outils/traiter_squelette.py) : surgit d'une mauvaise réponse des devinettes (room.gd::invoquer_squelettes).
	# « sanction » : dans une aile, aucun dégât : son coup te renvoie au début de la salle (comme les pics et les sentinelles).
	# SLIMES (pack Craftpix, Outils/traiter_slimes.py) : vert (le plus simple), bleu (plus rapide), de feu (3 PV) : salles de la force (Forteresse).
	"slime_vert":      {"image": "res://Assets/Ennemis/slime_1.png",         "case": 64, "pv": 2, "vitesse": 30.0, "vue": 400.0, "gain": 3, "images": [0, 1, 2, 3], "anim": true, "decalage": Vector2(0, -6), "rayon": 6.0, "contact": 8.0},
	"slime_bleu":      {"image": "res://Assets/Ennemis/slime_2.png",         "case": 64, "pv": 2, "vitesse": 42.0, "vue": 400.0, "gain": 4, "images": [0, 1, 2, 3], "anim": true, "decalage": Vector2(0, -6), "rayon": 6.0, "contact": 8.0},
	"slime_feu":       {"image": "res://Assets/Ennemis/slime_3.png",         "case": 64, "pv": 3, "vitesse": 34.0, "vue": 400.0, "gain": 6, "images": [0, 1, 2, 3], "anim": true, "decalage": Vector2(0, -6), "rayon": 6.5, "contact": 9.0},
	"squelette":       {"image": "res://Assets/Ennemis/squelette.png",       "case": 64, "pv": 2, "vitesse": 40.0, "vue": 400.0, "gain": 0, "images": [0, 1, 2, 3], "anim": true, "sanction": true, "degat_fixe": 1, "decalage": Vector2(0, -7), "rayon": 6.0, "contact": 9.0},
}
const SON_COUP := "res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Hit2.wav"
const SON_MORT := "res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Hit3.wav"
const DIRECTIONS := {"bas": 0, "haut": 1, "gauche": 2, "droite": 3}
const IMAGES_MARCHE := [0, 1, 2, 1]
const ATTAQUE_DUREE := 0.55   # secondes : il lève son arme (on a le temps de reculer), puis frappe vers la fin

var type := "slime"
var sanction_force := false   # vrai (monstres des salles de la Forteresse) : son coup ne retire pas de cœur, il te ramène au début de la salle
var _exception_posee := false
var vue_forcee := 0.0         # distance de vue imposée par la salle (0 = celle du type)
var pv := 2
var _def: Dictionary
var _sprite: Sprite2D
var _dir := "bas"
var _temps := 0.0
var _recul := Vector2.ZERO
var _immunite := 0.0
var _errance := Vector2.ZERO
var _changer := 0.0
var _depart := Vector2.ZERO
var _mort := false
var _atk := 0.0            # > 0 : attaque en cours (secondes restantes) ; les types « anim » préviennent avant de frapper
var _atk_attente := 0.0    # délai avant la prochaine attaque
var _temps_mort := 0.0     # temps depuis la mort (animation de mort)


static func creer(parent: Node, genre: String, pos: Vector2) -> Ennemi:
	var e := Ennemi.new()
	e.type = genre if TYPES.has(genre) else "slime"
	e.position = pos
	parent.add_child(e)
	return e


func _ready() -> void:
	_def = TYPES[type]
	pv = _def["pv"]
	_depart = position
	add_to_group("animaux")   # (même règle devant / derrière les arbres que les animaux)
	collision_layer = 1       # la lance le touche (couches 1 et 2)
	collision_mask = 1
	var forme := CircleShape2D.new()
	forme.radius = _def.get("rayon", 5.0)   # zone où la lance le touche (et qui le garde hors des murs)
	var c := CollisionShape2D.new()
	c.shape = forme
	c.position = Vector2(0, 2)
	add_child(c)
	_sprite = Sprite2D.new()
	_sprite.texture = Ecran.charger_brut(_def["image"])   # (marche même si Godot n'a pas encore importé le PNG)
	_sprite.region_enabled = true
	_sprite.position = _def.get("decalage", Vector2.ZERO)
	if _def.get("hd", false):   # planche 3x : affichée à 1/3, lissée
		_sprite.scale = Vector2.ONE / Ecran.FACTEUR_HD
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	_temps = randf() * 3.0
	_afficher()
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur is PhysicsBody2D:
		add_collision_exception_with(joueur)   # il ne pousse pas le héros : les dégâts se font au contact (voir plus bas)


func _afficher() -> void:
	var k: int = _def["case"]
	var images: Array = _def.get("images", IMAGES_MARCHE)
	var ligne: int = images[int(_temps * 6.0) % images.size()]
	if _def.get("anim", false):   # planche complète : lignes 0-3 marche, 4-7 attaque, 8-9 touché, 10-13 mort
		if _mort:
			ligne = 10 + mini(int(_temps_mort / 0.15), 3)
		elif _atk > 0.0:
			ligne = 4 + clampi(int((1.0 - _atk / ATTAQUE_DUREE) * 4.0), 0, 3)
		elif _immunite > 0.25:
			ligne = 8 + (int(_immunite * 20.0) % 2)
	_sprite.region_rect = Rect2(DIRECTIONS[_dir] * k, ligne * k, k, k)


func _physics_process(delta: float) -> void:
	if _mort or get_parent().grille != Etat.salle_courante:
		return   # on ne s'anime que dans l'écran visible
	_temps += delta
	_immunite = maxf(_immunite - delta, 0.0)
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if not _exception_posee and joueur is PhysicsBody2D:
		_exception_posee = true
		add_collision_exception_with(joueur)   # (le héros peut arriver après la salle : on le retient ici s'il n'était pas encore là)
	var vers := Vector2.ZERO
	if joueur != null and not Etat.en_dialogue and joueur.global_position.distance_to(global_position) < maxf(_def["vue"], vue_forcee):
		vers = (joueur.global_position - global_position).normalized() * _def["vitesse"]   # il t'a repéré : il te suit
	else:
		_changer -= delta
		if _changer <= 0.0:   # il flâne autour de sa place
			_changer = randf_range(1.2, 2.8)
			var retour := (_depart - position)
			_errance = (Vector2.from_angle(randf() * TAU) * 0.5 + (retour.normalized() * 0.6 if retour.length() > 36.0 else Vector2.ZERO)).normalized() * _def["vitesse"] * 0.5 if randf() < 0.75 else Vector2.ZERO
		vers = _errance
	_recul = _recul.move_toward(Vector2.ZERO, 420.0 * delta)
	_atk_attente = maxf(_atk_attente - delta, 0.0)
	if _def.get("anim", false) and joueur != null:
		var proche: bool = joueur.global_position.distance_to(global_position) < _def.get("contact", 11.0) + 9.0
		if _atk <= 0.0 and proche and _atk_attente <= 0.0 and _immunite <= 0.25:
			_atk = ATTAQUE_DUREE   # il lève son arme
			_dir = ("droite" if joueur.global_position.x > global_position.x else "gauche") if absf(joueur.global_position.x - global_position.x) > absf(joueur.global_position.y - global_position.y) else ("bas" if joueur.global_position.y > global_position.y else "haut")
		if _atk > 0.0:
			var avant := _atk
			_atk -= delta
			vers = Vector2.ZERO   # immobile pendant le coup
			if avant > ATTAQUE_DUREE * 0.3 and _atk <= ATTAQUE_DUREE * 0.3:   # le coup part
				if joueur.has_method("blesser") and joueur.global_position.distance_to(global_position) < _def.get("contact", 11.0) + 6.0:
					_toucher(joueur)
				_atk_attente = 1.1
			if _atk <= 0.0:
				_atk_attente = maxf(_atk_attente, 1.1)
	velocity = vers + _recul
	move_and_slide()
	if vers.length() > 1.0:
		_dir = ("droite" if vers.x > 0 else "gauche") if absf(vers.x) > absf(vers.y) else ("bas" if vers.y > 0 else "haut")
	_afficher()
	if _immunite > 0.0:
		_sprite.modulate = Color(2.2, 2.2, 2.2) if int(_immunite * 20.0) % 2 == 0 else Color.WHITE
	else:
		_sprite.modulate = Color.WHITE
	# contact : 1 cœur (le héros clignote ensuite 1,2 s, voir player.gd::blesser)
	if not _def.get("anim", false) and joueur != null and joueur.has_method("blesser") and joueur.global_position.distance_to(global_position) < _def.get("contact", 11.0):   # il ne te blesse que s'il te touche vraiment
		_toucher(joueur)
		_recul = (global_position - joueur.global_position).normalized() * 90.0


# Son coup porte : 1 cœur, ou (squelettes d'une aile) retour au début de la salle sans aucun dégât.
func _toucher(joueur: Node) -> void:
	var salle := get_parent()
	if (sanction_force or (_def.get("sanction", false) and not salle.get("monstres_blessent"))) and salle.has_method("sanction_squelette"):
		salle.sanction_squelette()
	else:
		joueur.blesser(global_position)


# Un coup de lance.
func frapper() -> void:
	if _mort or _immunite > 0.0:
		return
	_immunite = 0.45
	_atk = 0.0   # touché : son attaque est interrompue
	pv -= _def.get("degat_fixe", Etat.degats())   # (le squelette perd toujours 1 PV : 2 coups, même avec la lame aiguisée)
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur != null:
		_recul = (global_position - joueur.global_position).normalized() * 220.0
	_son(SON_COUP)
	var sens := (global_position - joueur.global_position) if joueur != null else Vector2.ZERO
	Impact.jouer(get_parent(), global_position + Vector2(0, -4), sens, 1.7 if pv <= 0 else 1.0)   # étincelles, éclat, arrêt sur image : le coup se SENT
	var ecrase := create_tween()   # le monstre s'écrase sous le coup puis reprend sa forme
	var base: Vector2 = Vector2.ONE / Ecran.FACTEUR_HD if _def.get("hd", false) else Vector2.ONE
	_sprite.scale = base * Vector2(1.3, 0.75)
	ecrase.tween_property(_sprite, "scale", base, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if pv <= 0:
		_mourir()


func _mourir() -> void:
	_mort = true
	collision_layer = 0
	_son(SON_MORT)
	var p := CPUParticles2D.new()
	p.position = position
	p.one_shot = true
	p.emitting = true
	p.amount = 14
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 50.0
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.2
	p.color = Color(0.95, 0.95, 0.85)
	get_parent().add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)
	var reste: int = _def["gain"]
	for genre in [["rouge", 20], ["jaune", 5], ["vert", 1]]:
		while reste >= genre[1]:
			reste -= genre[1]
			Butin.creer(get_parent(), position + Vector2(randf_range(-5, 5), randf_range(-4, 4)), genre[0])
	if randf() < 0.3:
		Butin.creer(get_parent(), position, "coeur")
	vaincu.emit()
	if _def.get("anim", false):   # il s'effondre (images de mort), reste un instant au sol, puis s'efface
		_sprite.modulate = Color.WHITE
		while _temps_mort < 0.75:
			await get_tree().process_frame
			_temps_mort += get_process_delta_time()
			_afficher()
		var fondu := create_tween()
		fondu.tween_property(_sprite, "modulate:a", 0.0, 0.5)
		await fondu.finished
		queue_free()
		return
	var t := create_tween().set_parallel(true)
	t.tween_property(_sprite, "scale", _sprite.scale * Vector2(1.4, 0.1), 0.25)
	t.tween_property(_sprite, "modulate:a", 0.0, 0.25)
	await t.finished
	queue_free()


func _son(chemin: String) -> void:
	var flux = load(chemin)
	if flux == null:
		return
	var l := AudioStreamPlayer.new()
	l.stream = flux
	l.volume_db = -6.0
	l.finished.connect(l.queue_free)
	get_parent().add_child(l)
	l.play()
