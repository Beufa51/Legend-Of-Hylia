extends MiniJeu
class_name MiniOeufs
# LE CONCOURS D'ŒUFS (ferme) : les poules de Jeanne pondent à tour de rôle un peu partout dans le pré. Chaque œuf pop, reste quelques
# secondes (il clignote avant de se casser) : cours le ramasser en marchant dessus ! Un œuf DORÉ vaut 3 points. La ponte s'accélère.
# Score = points en 40 s. Rubans : 12 = bronze, 22 = argent, 32 = or.

const DUREE := 40.0
const SEUILS := [12, 22, 32]
const NB_POULES := 5
const VIE_OEUF := 3.2        # secondes avant qu'un œuf se casse
const VIE_DORE := 2.4
const CHANCE_DORE := 0.16
const PLANCHES := [
	"res://Assets/Ninja_adventure/Actor/Animal/Chicken/SpriteSheetWhite.png",
	"res://Assets/Ninja_adventure/Actor/Animal/Chicken/SpriteSheetBrown.png",
]
const SON_PONTE := "res://Assets/Ninja_adventure/Audio/Sounds/Creature/Bird.wav"
const SON_PRIS := "res://Assets/Ninja_adventure/Audio/Sounds/Bonus/Coin.wav"
const SON_CASSE := "res://Assets/Ninja_adventure/Audio/Sounds/Elemental/Bubble2.wav"

var _poules: Array = []
var _oeufs: Array = []        # [nœud, durée de vie restante, points]
var _score := 0
var _prochaine := 1.0
var _zone_ecran := Rect2(Vector2(16, 16), Vector2(368, 192))


func _init() -> void:
	id = "oeufs"


func _depart() -> void:
	_nettoyer()
	_score = 0
	_prochaine = 1.0
	var depart: Array[Vector2] = []
	var secours: Array[Vector2] = []   # cases de l'enclos : si le plan a moins de 5 départs `*`, on complète
	for y in ecran.layout.size():
		for x in ecran.layout[y].length():
			if ecran.layout[y][x] == "*":
				depart.append(Vector2(x * 16 + 8, y * 16 + 10))
			elif ecran.layout[y][x] == "+":
				secours.append(Vector2(x * 16 + 8, y * 16 + 10))
	# un départ sous le feuillage d'un arbre ou le toit de la grange est refusé (la poule y serait cachée) : on le remplace par une case de l'enclos
	var departs_ok: Array[Vector2] = []
	for d in depart:
		if not ecran.sous_un_grand_objet(d, 3.0) and not ecran.position_bloquee(ecran.position + d):
			departs_ok.append(d)
	depart = departs_ok
	var secours_ok: Array[Vector2] = []
	for d in secours:
		if not ecran.sous_un_grand_objet(d, 3.0):
			secours_ok.append(d)
	secours = secours_ok
	secours.shuffle()
	while depart.size() < NB_POULES and not secours.is_empty():
		depart.append(secours.pop_back())
	for i in mini(depart.size(), NB_POULES):
		var poule := Animal.new()
		poule.position = depart[i]
		ecran.add_child(poule)
		poule.initialiser(PLANCHES[i % 2], 22.0, false, "poule", _zone_ecran)
		poule.interdit = func(p: Vector2) -> bool: return ecran.sous_un_grand_objet(p, 2.0)   # jamais sous un arbre ni le toit de la grange
		poule.add_to_group("poules_oeufs")
		_poules.append(poule)
	Etat.annoncer("Ramasse les œufs en marchant dessus avant qu'ils se cassent !")


func _maj(delta: float) -> void:
	# ponte : de plus en plus rapide
	_prochaine -= delta
	if _prochaine <= 0.0 and _temps < DUREE - 2.0:
		_pondre()
		_prochaine = lerpf(1.25, 0.5, _temps / DUREE) * randf_range(0.8, 1.2)
	# vie et ramassage des œufs
	for o in _oeufs.duplicate():
		if not is_instance_valid(o[0]):
			_oeufs.erase(o)
			continue
		o[1] -= delta
		if _joueur_pres(o[0].position, 11.0):
			_ramasser(o)
		elif o[1] <= 0.0:
			_casser(o)
		elif o[1] < 1.0:
			o[0].modulate.a = 0.45 + 0.55 * absf(sin(_temps * 14.0))   # il clignote : il va se casser
	if _temps >= DUREE:
		var fini := _score
		_nettoyer()
		_terminer(fini, true, SEUILS, "oeufs", "points")


func _texte_hud() -> String:
	return "Points : %d    Temps : %d" % [_score, maxi(0, ceili(DUREE - _temps))]


func _pondre() -> void:
	var libres := _poules.filter(func(p): return is_instance_valid(p))
	libres.shuffle()
	# un œuf n'est jamais pondu sous le feuillage d'un arbre, contre un mur ni sur une clôture : il serait dessiné par-dessus le décor
	var poule: Node2D = null
	for p in libres:
		var pos: Vector2 = p.position + Vector2(0, 3)
		if not ecran.sous_un_grand_objet(pos, 6.0) and not ecran.position_bloquee(ecran.position + pos):
			poule = p
			break
	if poule == null:
		return
	var dore := randf() < CHANCE_DORE
	var oeuf := Node2D.new()
	oeuf.position = poule.position + Vector2(0, 3)
	oeuf.z_index = 2
	ecran.add_child(oeuf)
	var ombre := Polygon2D.new()
	ombre.polygon = _ellipse(5.0, 2.0)
	ombre.position = Vector2(0, 5)
	ombre.color = Color(0, 0, 0, 0.25)
	oeuf.add_child(ombre)
	var contour := Polygon2D.new()
	contour.polygon = _ellipse(5.0, 6.5)
	contour.color = Color(0.45, 0.3, 0.12) if dore else Color(0.55, 0.45, 0.35)
	oeuf.add_child(contour)
	var coque := Polygon2D.new()
	coque.polygon = _ellipse(4.0, 5.5)
	coque.color = Color(1.0, 0.82, 0.25) if dore else Color(0.99, 0.95, 0.84)
	oeuf.add_child(coque)
	var reflet := Polygon2D.new()
	reflet.polygon = _ellipse(1.2, 1.8)
	reflet.position = Vector2(-1.5, -2.0)
	reflet.color = Color(1, 1, 1, 0.85)
	oeuf.add_child(reflet)
	if dore:   # lueur dorée qui pulse
		var lueur := Polygon2D.new()
		lueur.polygon = _ellipse(9.0, 9.0)
		lueur.color = Color(1.0, 0.9, 0.4, 0.28)
		lueur.z_index = -1
		oeuf.add_child(lueur)
		var t := lueur.create_tween().set_loops()
		t.tween_property(lueur, "scale", Vector2(1.3, 1.3), 0.35)
		t.tween_property(lueur, "scale", Vector2(0.9, 0.9), 0.35)
	# il « pop » : petit rebond à l'apparition
	oeuf.scale = Vector2.ZERO
	var pop := oeuf.create_tween()
	pop.tween_property(oeuf, "scale", Vector2(1.3, 0.8), 0.08)
	pop.tween_property(oeuf, "scale", Vector2(1.0, 1.0), 0.12)
	_oeufs.append([oeuf, VIE_DORE if dore else VIE_OEUF, 3 if dore else 1])
	var cri := AudioStreamPlayer.new()
	cri.stream = load(SON_PONTE)
	cri.volume_db = -14.0
	cri.pitch_scale = randf_range(0.8, 1.1)
	add_child(cri)
	cri.play()
	cri.finished.connect(cri.queue_free)


func _ramasser(o: Array) -> void:
	_oeufs.erase(o)
	_score += o[2]
	var oeuf: Node2D = o[0]
	var etincelles := CPUParticles2D.new()
	etincelles.position = oeuf.position
	etincelles.z_index = 3
	etincelles.one_shot = true
	etincelles.amount = 8 if o[2] == 1 else 16
	etincelles.lifetime = 0.5
	etincelles.explosiveness = 1.0
	etincelles.spread = 180.0
	etincelles.initial_velocity_min = 20.0
	etincelles.initial_velocity_max = 45.0
	etincelles.gravity = Vector2(0, 60)
	etincelles.scale_amount_min = 1.0
	etincelles.scale_amount_max = 1.8
	etincelles.color = Color(1.0, 0.9, 0.4) if o[2] > 1 else Color(1.0, 0.98, 0.85)
	ecran.add_child(etincelles)
	etincelles.emitting = true
	get_tree().create_timer(0.8).timeout.connect(etincelles.queue_free)
	var plus := Label.new()
	plus.text = "+%d" % o[2]
	plus.position = oeuf.position + Vector2(-6, -14)
	plus.z_index = 4
	plus.add_theme_font_size_override("font_size", 9)
	plus.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	plus.add_theme_color_override("font_outline_color", Color.BLACK)
	plus.add_theme_constant_override("outline_size", 3)
	ecran.add_child(plus)
	var t := plus.create_tween().set_parallel(true)
	t.tween_property(plus, "position:y", plus.position.y - 10.0, 0.5)
	t.tween_property(plus, "modulate:a", 0.0, 0.5)
	t.chain().tween_callback(plus.queue_free)
	oeuf.queue_free()
	_jouer(SON_PRIS, -8.0)


func _casser(o: Array) -> void:
	_oeufs.erase(o)
	var oeuf: Node2D = o[0]
	var t := oeuf.create_tween()
	t.tween_property(oeuf, "scale", Vector2(1.5, 0.3), 0.1)
	t.tween_property(oeuf, "modulate:a", 0.0, 0.2)
	t.tween_callback(oeuf.queue_free)
	_jouer(SON_CASSE, -16.0)


func _nettoyer() -> void:
	for p in _poules:
		if is_instance_valid(p):
			p.queue_free()
	_poules.clear()
	for o in _oeufs:
		if is_instance_valid(o[0]):
			o[0].queue_free()
	_oeufs.clear()


static func _ellipse(rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts
