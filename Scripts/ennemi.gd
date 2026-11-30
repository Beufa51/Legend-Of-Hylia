extends CharacterBody2D
class_name Ennemi
# Un MONSTRE optionnel (la propriété à vendre est infestée). Aucune attaque à distance : il se promène, te poursuit si tu
# t'approches, te touche au contact (1 cœur, jamais plus ; à 0 cœur on se réveille dans son lit). Deux ou trois coups de lance le battent.
# Il lâche des rubis. Les planches sont celles du pack Ninja Adventure (64x64 : 4 colonnes = bas, haut, gauche, droite ; lignes = images).
# POUR UN AUTRE PACK (gobelins...) : ajouter un type dans TYPES (image, taille de case, lignes d'animation).

signal vaincu

const DOSSIER := "res://Assets/Ninja_adventure/Actor/Monster/"
const TYPES := {
	"slime":      {"image": DOSSIER + "Slime/Slime.png",           "case": 16, "pv": 2, "vitesse": 26.0, "vue": 72.0, "gain": 5},
	"champignon": {"image": DOSSIER + "Mushroom/mushroom.png",     "case": 16, "pv": 1, "vitesse": 20.0, "vue": 56.0, "gain": 2},
	"crane":      {"image": DOSSIER + "Skull/SpriteSheet.png",     "case": 16, "pv": 2, "vitesse": 36.0, "vue": 84.0, "gain": 9},
}
const SON_COUP := "res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Hit2.wav"
const SON_MORT := "res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Hit3.wav"
const DIRECTIONS := {"bas": 0, "haut": 1, "gauche": 2, "droite": 3}
const IMAGES_MARCHE := [0, 1, 2, 1]

var type := "slime"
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
	forme.radius = 5.0
	var c := CollisionShape2D.new()
	c.shape = forme
	c.position = Vector2(0, 2)
	add_child(c)
	_sprite = Sprite2D.new()
	_sprite.texture = load(_def["image"]) if ResourceLoader.exists(_def["image"]) else null
	_sprite.region_enabled = true
	add_child(_sprite)
	_temps = randf() * 3.0
	_afficher()
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur is PhysicsBody2D:
		add_collision_exception_with(joueur)   # il ne pousse pas le héros : les dégâts se font au contact (voir plus bas)


func _afficher() -> void:
	var k: int = _def["case"]
	var ligne: int = IMAGES_MARCHE[int(_temps * 6.0) % IMAGES_MARCHE.size()]
	_sprite.region_rect = Rect2(DIRECTIONS[_dir] * k, ligne * k, k, k)


func _physics_process(delta: float) -> void:
	if _mort or get_parent().grille != Etat.salle_courante:
		return   # on ne s'anime que dans l'écran visible
	_temps += delta
	_immunite = maxf(_immunite - delta, 0.0)
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	var vers := Vector2.ZERO
	if joueur != null and not Etat.en_dialogue and joueur.global_position.distance_to(global_position) < _def["vue"]:
		vers = (joueur.global_position - global_position).normalized() * _def["vitesse"]   # il t'a repéré : il te suit
	else:
		_changer -= delta
		if _changer <= 0.0:   # il flâne autour de sa place
			_changer = randf_range(1.2, 2.8)
			var retour := (_depart - position)
			_errance = (Vector2.from_angle(randf() * TAU) * 0.5 + (retour.normalized() * 0.6 if retour.length() > 36.0 else Vector2.ZERO)).normalized() * _def["vitesse"] * 0.5 if randf() < 0.75 else Vector2.ZERO
		vers = _errance
	_recul = _recul.move_toward(Vector2.ZERO, 420.0 * delta)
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
	if joueur != null and joueur.has_method("blesser") and joueur.global_position.distance_to(global_position) < 11.0:
		joueur.blesser(global_position)
		_recul = (global_position - joueur.global_position).normalized() * 90.0


# Un coup de lance.
func frapper() -> void:
	if _mort or _immunite > 0.0:
		return
	_immunite = 0.45
	pv -= 1
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur != null:
		_recul = (global_position - joueur.global_position).normalized() * 220.0
	_son(SON_COUP)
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
	var t := create_tween().set_parallel(true)
	t.tween_property(_sprite, "scale", Vector2(1.4, 0.1), 0.25)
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
