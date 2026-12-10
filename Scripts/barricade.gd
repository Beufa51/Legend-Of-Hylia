extends StaticBody2D
class_name Barricade
# Un morceau de PALISSADE de bois (lettre `x`) : elle BLOQUE le passage. Un coup de lance ENFLAMMÉE y met le feu (la lance s'éteint) ;
# le feu gagne alors toutes les palissades voisines (cases à côté, pas en diagonale), qui flambent l'une après l'autre
# et tombent en cendres : le passage est ouvert pour de bon (R remet tout en place).
# Les flammes sont celles des braseros (images flamme_1..4).

const DELAI := 0.22      # secondes avant que le feu gagne les cases voisines
const DUREE := 1.5       # secondes de flamme avant les cendres
const FRAIS := 0
const BRULE := 1
const CENDRE := 2
const VOISINS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const SON_FEU := "res://Assets/Ninja_adventure/Audio/Sounds/Elemental/Fire.wav"

var salle: Node2D
var case: Vector2i
var phase := FRAIS
var _t := 0.0
var _anim := 0.0
var _propage := false
var _graine := 0
var _bois: Sprite2D
var _flamme: Sprite2D
var _flammes: Array[Texture2D] = []
var _braises: CPUParticles2D
var _lueur: PointLight2D
var _collision: CollisionShape2D
var _cendres: Node2D


func initialiser(une_salle: Node2D, une_case: Vector2i) -> void:
	salle = une_salle
	case = une_case
	_graine = (case.x * 7 + case.y * 13) % 3
	collision_layer = 1
	collision_mask = 0
	var forme := RectangleShape2D.new()
	forme.size = Vector2(16, 16)
	_collision = CollisionShape2D.new()
	_collision.shape = forme
	_collision.position = Vector2(8, 8)
	add_child(_collision)
	add_to_group("frappable")   # l'aide visuelle (anneau doré) la montre
	_bois = Sprite2D.new()
	_bois.texture = salle._image("palissade_%d" % (1 + _graine))
	_bois.centered = false
	_bois.position = Vector2(0, -4)   # 20 px de haut : les pointes dépassent un peu sur la case du dessus
	add_child(_bois)
	for k in 4:
		_flammes.append(salle._image("flamme_%d" % (k + 1)))
	set_process(true)


# Appelé par la lance : seule une lance enflammée met le feu (et elle s'éteint : il faudra retourner à un foyer).
func frapper() -> void:
	if phase != FRAIS:
		return
	var joueur = get_tree().get_first_node_in_group("joueur")
	if joueur == null or not joueur.a_feu():
		return
	joueur.eteindre_feu(false)
	allumer()


func allumer() -> void:
	if phase != FRAIS:
		return
	phase = BRULE
	_t = 0.0
	_propage = false
	_jouer_son()
	_flamme = Sprite2D.new()
	_flamme.texture = _flammes[0]
	_flamme.centered = false
	_flamme.scale = Vector2(1.5, 1.5)
	_flamme.position = Vector2(8.0 - _flamme.texture.get_width() * 0.75, 17.0 - _flamme.texture.get_height() * 1.5)
	_flamme.z_index = 2
	add_child(_flamme)
	_braises = CPUParticles2D.new()   # des braises qui montent
	_braises.amount = 7
	_braises.lifetime = 0.9
	_braises.direction = Vector2(0, -1)
	_braises.spread = 25.0
	_braises.gravity = Vector2(0, -14)
	_braises.initial_velocity_min = 10.0
	_braises.initial_velocity_max = 22.0
	_braises.scale_amount_min = 0.8
	_braises.scale_amount_max = 1.6
	_braises.color = Color(1.0, 0.62, 0.2, 0.95)
	_braises.position = Vector2(8, 8)
	_braises.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_braises.emission_rect_extents = Vector2(6, 3)
	_braises.z_index = 3
	add_child(_braises)
	_lueur = Lumiere.creer(Color(1.0, 0.55, 0.2), 0.9, 0.85)
	_lueur.position = Vector2(8, 6)
	add_child(_lueur)
	if salle != null and salle.has_method("barricade_allumee"):
		salle.barricade_allumee(self)


func _process(delta: float) -> void:
	_anim += delta
	if phase != BRULE:
		return
	_t += delta
	if not _propage and _t >= DELAI:
		_propage = true
		for d in VOISINS:
			var voisin = salle.barricade_en(case + d)
			if voisin != null:
				voisin.allumer()
	var cuit := clampf(_t / DUREE, 0.0, 1.0)
	_bois.modulate = Color(1.0 - 0.75 * cuit, 1.0 - 0.8 * cuit, 1.0 - 0.8 * cuit)   # le bois noircit
	if _flamme != null:
		_flamme.texture = _flammes[int(_anim * 9.0 + _graine) % 4]
		_flamme.scale = Vector2(1.5, 1.5) * (1.0 + 0.12 * sin(_anim * 17.0 + _graine) - 0.35 * maxf(0.0, cuit - 0.7))
	if _lueur != null:
		_lueur.energy = 0.7 + 0.25 * sin(_anim * 21.0 + _graine) - 0.4 * maxf(0.0, cuit - 0.7)
	if _t >= DUREE:
		_en_cendres()


func _en_cendres() -> void:
	phase = CENDRE
	for n in [_bois, _flamme, _braises, _lueur]:
		if n != null:
			n.queue_free()
	_bois = null
	_flamme = null
	_braises = null
	_lueur = null
	_collision.set_deferred("disabled", true)
	remove_from_group("frappable")
	_cendres = Node2D.new()
	add_child(_cendres)
	_cendres.draw.connect(func():
		for i in 9:
			var p := Vector2(2.0 + fmod(_graine * 5.0 + i * 7.3, 12.0), 8.0 + fmod(_graine * 3.0 + i * 4.1, 7.0))
			_cendres.draw_rect(Rect2(p, Vector2(2 if i % 2 == 0 else 1, 1)), Color(0.13, 0.12, 0.12, 0.9))
		_cendres.draw_rect(Rect2(Vector2(1, 12), Vector2(14, 2)), Color(0.18, 0.16, 0.15, 0.55)))
	_cendres.queue_redraw()


# Salle résolue (rechargée) : tout est déjà brûlé.
func finir_instantane() -> void:
	if phase == CENDRE:
		return
	phase = BRULE
	_en_cendres()


# La touche R : la palissade est reconstruite.
func remettre() -> void:
	if phase == FRAIS:
		return
	for n in [_flamme, _braises, _lueur, _cendres]:
		if n != null:
			n.queue_free()
	_flamme = null
	_braises = null
	_lueur = null
	_cendres = null
	if _bois == null:
		_bois = Sprite2D.new()
		_bois.texture = salle._image("palissade_%d" % (1 + _graine))
		_bois.centered = false
		_bois.position = Vector2(0, -4)
		add_child(_bois)
	_bois.modulate = Color.WHITE
	_collision.set_deferred("disabled", false)
	add_to_group("frappable")
	phase = FRAIS
	_t = 0.0
	_propage = false


func _jouer_son() -> void:
	if salle == null or salle.grille != Etat.salle_courante or _graine != 0:
		return   # une palissade sur trois crépite : sinon un vacarme
	var flux = load(SON_FEU)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -8.0
	lecteur.pitch_scale = randf_range(0.85, 1.15)
	salle.add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)
