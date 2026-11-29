extends MiniJeu
class_name MiniChamp
# LE GRAND CHAMP (écran « Champ », à l'ouest de la maison du héros) : le paysan Léon fait repousser tout son champ d'herbe haute ;
# en 40 secondes, coupe-en le plus possible à la lance : chaque touffe cache peut-être un rubis, et tu GARDES tout ce que tu ramasses.
# Un RUBIS VIOLET (50) dort sous une seule touffe : elle scintille de temps en temps (indice visuel, aucun texte).
# Score = rubis ramassés pendant la partie. Rubans : 25 = bronze, 45 = argent, 70 = or.

const DUREE := 40.0
const ZONE := Rect2i(2, 3, 14, 9)   # les cases du champ (mêmes que l'export `herbes` de l'écran Champ)
const SEUILS := [25, 45, 70]
# Ce que cache une touffe pendant le jeu (le reste du temps : la règle normale de herbe.gd)
const CHANCE_VERT := 0.36
const CHANCE_JAUNE := 0.06
const CHANCE_ROUGE := 0.012
const CHANCE_COEUR := 0.03

var _score := 0
var _touffes: Array = []
var _cachette: Herbe = null      # la touffe au rubis violet
var _scintille := 0.0


func _init() -> void:
	id = "champ"


func _ready() -> void:
	super._ready()
	Etat.rubis_change.connect(_sur_rubis)


var _rubis_avant := 0


func _sur_rubis(total: int) -> void:
	if en_cours and total > _rubis_avant:
		_score += total - _rubis_avant
	_rubis_avant = total


func _depart() -> void:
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
	Etat.annoncer("Coupe un maximum d'herbe en 40 secondes ! Tu gardes tous les rubis.")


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
	return "Rubis : %d    Temps : %d" % [_score, maxi(0, ceili(DUREE - _temps))]


func _fin() -> void:
	_nettoyer()
	_terminer(_score, true, SEUILS, "champ", "rubis")


# Fin ou abandon : les touffes restantes redeviennent de l'herbe ordinaire.
func _nettoyer() -> void:
	for h in _touffes:
		if is_instance_valid(h):
			h.chance_rubis = 0.28
			h.chance_coeur = 0.06
			h._sur_coupe = Callable()
	_touffes.clear()
	_cachette = null
