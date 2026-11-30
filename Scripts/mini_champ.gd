extends MiniJeu
class_name MiniChamp
# LE GRAND CHAMP (écran « Champ », à l'ouest de la maison du héros) : le paysan Léon fait repousser tout son champ d'herbe haute ;
# en 40 secondes, coupe-en le plus possible à la lance : chaque touffe cache peut-être un rubis, et tu GARDES tout ce que tu ramasses.
# Un RUBIS VIOLET (50) dort sous une seule touffe : elle scintille de temps en temps (indice visuel, aucun texte).
# Score = rubis ramassés pendant la partie. Rubans : 25 = bronze, 45 = argent, 70 = or.
# L'entrée du champ est fermée par une BARRIÈRE : elle ne s'ouvre que quand le joueur accepte le jeu (en parlant à Léon).
# Les 40 secondes ne démarrent que quand le joueur franchit la clôture. À la fin : coup de SIFFLET, la barrière se referme
# et Léon raccompagne le joueur devant le champ.

const DUREE := 40.0
const ZONE := Rect2i(2, 3, 14, 9)   # les cases du champ (mêmes que l'export `herbes` de l'écran Champ)
const SEUILS := [25, 45, 70]
const PORTE_X := 16            # la barrière ferme l'ouverture de la clôture est : colonne 16, rangées 6 à 8
const PORTE_Y := 6
const SORTIE := Vector2i(18, 8)   # où l'on est reposé à la fin (devant Léon, hors du champ)
const SON_SIFFLET := "res://Assets/Sons/sifflet.wav"
const SON_PORTE := "res://Assets/Sons/porte.wav"
const ATTENTE_MAX := 15.0      # si le joueur n'entre pas dans le champ, Léon referme la barrière
# Ce que cache une touffe pendant le jeu (le reste du temps : la règle normale de herbe.gd)
const CHANCE_VERT := 0.36
const CHANCE_JAUNE := 0.06
const CHANCE_ROUGE := 0.012
const CHANCE_COEUR := 0.03

var _score := 0
var _touffes: Array = []
var _cachette: Herbe = null      # la touffe au rubis violet
var _scintille := 0.0
var _portail: StaticBody2D
var _vantail: Node2D
var _ouvert := false
var _entre := false              # le joueur a franchi la clôture : le chrono tourne
var _attente := 0.0


func _init() -> void:
	id = "champ"


func _ready() -> void:
	super._ready()
	Etat.rubis_change.connect(_sur_rubis)
	_poser_portail()


var _rubis_avant := 0


func _sur_rubis(total: int) -> void:
	if en_cours and total > _rubis_avant:
		_score += total - _rubis_avant
	_rubis_avant = total


# La barrière : un corps solide + une clôture couchée en travers de l'ouverture.
func _poser_portail() -> void:
	_portail = StaticBody2D.new()
	_portail.position = Vector2(PORTE_X * 16, PORTE_Y * 16)
	var forme := RectangleShape2D.new()
	forme.size = Vector2(10, 48)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(8, 24)
	_portail.add_child(collision)
	_vantail = Node2D.new()   # trois poteaux dans le prolongement de la clôture : l'ouverture est « fermée »
	var poteau: Texture2D = ecran._image("v_poteau")
	for i in 3:
		var p := Sprite2D.new()
		p.texture = poteau
		p.position = Vector2(8, 16 * (i + 1) - poteau.get_height() / 2.0)
		_vantail.add_child(p)
	_vantail.z_index = 1
	_portail.add_child(_vantail)
	ecran.add_child(_portail)


func _basculer_portail(ouvrir: bool) -> void:
	if _portail == null or ouvrir == _ouvert:
		return
	_ouvert = ouvrir
	_portail.get_child(0).set_deferred("disabled", ouvrir)
	_jouer(SON_PORTE, -10.0)
	var t := _vantail.create_tween()
	t.tween_property(_vantail, "modulate:a", 0.0 if ouvrir else 1.0, 0.35)


func _joueur_dans_le_champ() -> bool:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return false
	var local: Vector2 = ecran.to_local(joueur.global_position)
	return Rect2(Vector2(ZONE.position * 16), Vector2(ZONE.size * 16)).has_point(local)


func _depart() -> void:
	_basculer_portail(true)   # Léon ouvre la barrière : le joueur a accepté
	_entre = false
	_attente = 0.0
	_score = 0
	_rubis_avant = Etat.rubis
	ecran.repousser_herbes()   # tout le champ a repoussé
	_touffes = ecran.touffes_dans(ZONE)
	for h in _touffes:
		h.chance_rubis = 0.0
		h.chance_coeur = 0.0
		h._sur_coupe = _touffe_coupee.bind(h)
	_cachette = _touffes[randi() % _touffes.size()] if not _touffes.is_empty() else null
	_scintille = 1.0
	Etat.annoncer("Entre dans le champ : les 40 secondes démarrent quand tu franchis la clôture ! Tu gardes tous les rubis.")


func _touffe_coupee(pos: Vector2, h: Herbe) -> void:
	if not en_cours:
		return
	var genre := ""
	if h == _cachette:
		genre = "violet"
		_jouer("res://Assets/Ninja_adventure/Audio/Jingles/Success2.wav", -6.0)
	else:
		var t := randf()
		if t < CHANCE_ROUGE:
			genre = "rouge"
		elif t < CHANCE_ROUGE + CHANCE_JAUNE:
			genre = "jaune"
		elif t < CHANCE_ROUGE + CHANCE_JAUNE + CHANCE_VERT:
			genre = "vert"
		elif t < CHANCE_ROUGE + CHANCE_JAUNE + CHANCE_VERT + CHANCE_COEUR:
			genre = "coeur"
	if genre != "":
		Butin.creer(ecran, pos, genre)


func _maj(delta: float) -> void:
	if not _entre:   # le chrono attend que le joueur soit dans le champ
		_temps = 0.0
		_attente += delta
		if _joueur_dans_le_champ():
			_entre = true
		elif _attente > ATTENTE_MAX:
			_annuler()
		return
	# la cachette du rubis violet scintille toutes les 2,5 s (si elle n'est pas encore coupée)
	_scintille -= delta
	if _scintille <= 0.0:
		_scintille = 2.5
		if _cachette != null and is_instance_valid(_cachette) and not _cachette.is_queued_for_deletion():
			_etincelle(_cachette.global_position + Vector2(8, 4))
	if _temps >= DUREE:
		_fin()


func _etincelle(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.amount = 6
	p.one_shot = true
	p.explosiveness = 0.85
	p.lifetime = 0.6
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 18.0
	p.gravity = Vector2(0, 10)
	p.color = Color(0.95, 0.75, 1.0)
	p.z_index = 4
	ecran.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _texte_hud() -> String:
	if not _entre:
		return "Entre dans le champ !"
	return "Rubis : %d    Temps : %d" % [_score, maxi(0, ceili(DUREE - _temps))]


func _fin() -> void:
	_nettoyer()
	_terminer(_score, true, SEUILS, "champ", "rubis")
	_jouer(SON_SIFFLET, -2.0)   # coup de sifflet : c'est fini
	await get_tree().create_timer(1.3).timeout
	if _joueur_dans_le_champ():   # Léon raccompagne le joueur devant le champ
		var monde = ecran.get_parent()
		if monde.has_method("_ramener"):
			monde._ramener(ecran.name, SORTIE, "")


# Le joueur n'est pas entré à temps : Léon referme la barrière.
func _annuler() -> void:
	en_cours = false
	_hud.visible = false
	_nettoyer()
	Etat.annoncer("Léon a refermé la barrière.")


# Fin ou abandon : les touffes restantes redeviennent de l'herbe ordinaire.
func _nettoyer() -> void:
	_basculer_portail(false)   # la barrière se referme dans tous les cas (fin, abandon, délai dépassé)
	for h in _touffes:
		if is_instance_valid(h):
			h.chance_rubis = 0.28
			h.chance_coeur = 0.06
			h._sur_coupe = Callable()
	_touffes.clear()
	_cachette = null
