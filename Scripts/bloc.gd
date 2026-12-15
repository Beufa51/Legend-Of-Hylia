extends StaticBody2D
class_name Bloc
# Un bloc que le joueur pousse d'une case à la fois (il faut pousser un instant contre lui).
# Sur la glace, il glisse jusqu'à un obstacle.

const SON_POUSSE := "res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Impact.wav"
const TUILE := 16
const DUREE := 0.2  # secondes pour glisser d'une case

var salle: Node2D       # la salle (Room) qui contient ce bloc
var case: Vector2i      # case actuelle (colonne, ligne) dans la salle
var depart: Vector2i    # case de départ (pour recommencer la salle)
var en_mouvement := false
var lourd := false   # salle qui pivote : on ne le pousse pas à la main
var _collision: CollisionShape2D
var _tween_chute: Tween
var _tween_pousse: Tween
var _comble := false   # le bloc remplit un trou : son aspect ne change plus
var _sprite: Sprite2D
var _ombre: Sprite2D
static var _tex_ombre: GradientTexture2D
var _texture_normale: Texture2D
var _texture_enfonce: Texture2D   # le bloc qui comble un trou (face supérieure au niveau du sol, bord sombre)
var _texture_active: Texture2D   # rune dorée : le bloc est posé sur une marque


func initialiser(une_salle: Node2D, sa_case: Vector2i, texture: Texture2D, texture_active: Texture2D = null, texture_enfonce: Texture2D = null) -> void:
	salle = une_salle
	case = sa_case
	depart = sa_case
	add_to_group("poussable")
	position = Vector2(case * TUILE)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = Vector2(0, TUILE - texture.get_height())   # un bloc plus haut que large : il dépasse vers le haut, son pied reste sur sa case
	# ombre portée douce sous le bloc (dessinée derrière lui)
	var ombre := Sprite2D.new()
	ombre.texture = _texture_ombre()
	ombre.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ombre.position = Vector2(8, 14)
	ombre.scale = Vector2(26.0 / 32.0, 10.0 / 32.0)
	ombre.show_behind_parent = true
	add_child(ombre)
	_ombre = ombre
	add_child(sprite)
	_sprite = sprite
	_texture_normale = texture
	_texture_active = texture_active
	_texture_enfonce = texture_enfonce
	var forme := RectangleShape2D.new()
	forme.size = Vector2(TUILE, TUILE)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(TUILE / 2.0, TUILE / 2.0)
	add_child(collision)
	_collision = collision


# Tri en profondeur : le bloc est dessiné DEVANT le joueur quand celui-ci est plus au nord (le haut du bloc dépasse sur sa case du nord :
# sans ça les pieds du joueur passaient par-dessus le bloc), et derrière quand le joueur est au sud.
func _process(_delta: float) -> void:
	if _comble:
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null or not salle.is_ancestor_of(self):
		return
	z_index = 1 if joueur.global_position.y < global_position.y + TUILE / 2.0 else 0


static func _texture_ombre() -> GradientTexture2D:
	if _tex_ombre == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0.05, 0.45))
		g.set_color(1, Color(0, 0, 0.05, 0.0))
		_tex_ombre = GradientTexture2D.new()
		_tex_ombre.gradient = g
		_tex_ombre.width = 32
		_tex_ombre.height = 32
		_tex_ombre.fill = GradientTexture2D.FILL_RADIAL
		_tex_ombre.fill_from = Vector2(0.5, 0.5)
		_tex_ombre.fill_to = Vector2(1.0, 0.5)
	return _tex_ombre


# Pousse le bloc d'une case dans la direction `dir` (ex. Vector2i.LEFT), si la place est libre.
func pousser(dir: Vector2i) -> void:
	if en_mouvement:
		return
	if lourd:
		return
	var cible := case + dir
	if not salle.case_libre(cible):
		return
	# Sur la GLACE, le bloc continue de glisser jusqu'à un obstacle (ou jusqu'au sol normal)
	var cases := 1
	while salle.has_method("est_glace") and salle.est_glace(cible) and salle.case_libre(cible + dir):
		cible += dir
		cases += 1
	salle.liberer(case)
	salle.occuper(cible, self)
	case = cible
	en_mouvement = true
	_jouer_son()
	var tween := create_tween()
	_tween_pousse = tween
	tween.tween_property(self, "position", Vector2(case * TUILE), DUREE * (1.0 if cases == 1 else 0.6 * cases))
	await tween.finished
	en_mouvement = false
	salle.verifier_plaques()
	if salle.has_method("bloc_arrive"):
		salle.bloc_arrive(self)


# Glisse jusqu'à `cible` (salle qui pivote) : chaque case en 0,07 s, poussière à l'arrêt, puis comble le trou éventuel.
func glisser(cible: Vector2i) -> void:
	var cases := maxi(absi(cible.x - case.x), absi(cible.y - case.y))
	salle.liberer(case)
	salle.occuper(cible, self)
	case = cible
	en_mouvement = true
	_jouer_son()
	var tween := create_tween()
	_tween_pousse = tween
	tween.tween_property(self, "position", Vector2(case * TUILE), 0.07 * cases + 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	en_mouvement = false
	_poussiere()
	salle.verifier_plaques()
	if salle.has_method("bloc_arrive"):
		salle.bloc_arrive(self)


const FIN_CHUTE := 0.7                        # taille du bloc quand il est au fond du trou (le trou est plus étroit que la case)
const TEINTE_CHUTE := Color(0.62, 0.68, 0.78)   # même teinte que la dalle au moment du relais

# Le bloc TOMBE dans le trou : il s'enfonce derrière le bord (la lèvre est dessinée devant lui), s'assombrit, soulève de la poussière
# puis disparaît ; la case devient une dalle de sol (voir Room.bloc_arrive).
func tomber() -> void:
	_comble = true
	z_index = 0
	_ombre.visible = false
	_collision.set_deferred("disabled", true)
	# Le bloc ENTRE dans le trou : le trou est plus étroit que la case (rebord de 3 px), donc il rapetisse vers le CENTRE de la case
	# (x0,7 : il tient dans l'ouverture), descend et s'assombrit comme s'il s'enfonçait. Au dernier instant la dalle rebouchée
	# prend le relais à la même taille et la même teinte, puis se déploie (Room._afficher_dalle) : pas de bloc trop gros, pas de saut.
	var larg := float(_sprite.texture.get_width())
	var haut := float(_sprite.texture.get_height())
	var depart_pos := _sprite.position
	var centre := Vector2(TUILE / 2.0, TUILE / 2.0)
	var tween := create_tween()
	_tween_chute = tween
	tween.tween_method(func(t: float) -> void:
		var e := lerpf(1.0, FIN_CHUTE, t)
		_sprite.scale = Vector2(e, e)
		var taille := Vector2(larg, haut) * e
		var fin_pos := centre - taille / 2.0
		_sprite.position = depart_pos.lerp(fin_pos, t)
		_sprite.modulate = Color(1, 1, 1).lerp(TEINTE_CHUTE, t)
		, 0.0, 1.0, 0.26).set_ease(Tween.EASE_IN)
	tween.tween_callback(_poussiere)
	tween.tween_callback(hide)


# Le bloc tombe au fond d'un puits à interrupteur : il rapetisse (perspective : il s'éloigne du bord), s'assombrit un peu,
# se pose SUR le bouton et reste visible au fond. `instantane` = rechargement d'une partie (pas d'animation).
func poser_au_fond(case_puits: Vector2i, instantane := false) -> void:
	_comble = true
	_ombre.visible = false
	z_index = 1   # au-dessus de l'image du puits, sinon il disparaît derrière elle
	_collision.set_deferred("disabled", true)
	# il prend PILE la place du trou : même taille, face supérieure à plat (image « enfoncé ») au niveau du sol
	var plat := _texture_enfonce != null
	if plat:
		_sprite.texture = _texture_enfonce
	var fin := Vector2(0, TUILE - _sprite.texture.get_height()) if not plat else Vector2.ZERO
	if instantane:
		position = Vector2(case_puits * TUILE)
		_sprite.position = fin
		return
	var tween := create_tween()
	_tween_chute = tween
	tween.set_parallel(true)
	tween.tween_property(_sprite, "position", fin, 0.18).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate", Color(0.85, 0.88, 1.0), 0.18)
	tween.chain().tween_callback(_poussiere)


# Petit nuage de poussière à l'impact.
func _poussiere() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(TUILE / 2.0, TUILE - 3)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 14
	p.lifetime = 0.7
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.gravity = Vector2(0, 14)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 24.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var degrade := Gradient.new()
	degrade.set_color(0, Color(0.75, 0.8, 0.9, 0.8))
	degrade.set_color(1, Color(0.75, 0.8, 0.9, 0.0))
	p.color_ramp = degrade
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


# Allume (ou éteint) la rune du bloc.
func briller(actif: bool) -> void:
	if _comble:
		return
	if _texture_active != null:
		_sprite.texture = _texture_active if actif else _texture_normale


# Remet le bloc à sa case de départ (touche R).
func reinitialiser() -> void:
	if _tween_chute != null and _tween_chute.is_valid():
		_tween_chute.kill()
	z_index = 0
	modulate = Color(1, 1, 1)
	_ombre.visible = true
	_sprite.scale = Vector2.ONE
	_sprite.rotation = 0.0
	_sprite.modulate = Color(1, 1, 1)
	_comble = false
	visible = true
	_sprite.texture = _texture_normale
	_sprite.position = Vector2(0, TUILE - _texture_normale.get_height())
	_collision.set_deferred("disabled", false)
	salle.liberer(case)
	case = depart
	salle.occuper(case, self)
	position = Vector2(case * TUILE)
	en_mouvement = false


# Le SABLIER remonte le temps : le bloc réapparaît à la case `cible` (sorti du trou s'il y était tombé), dans un éclat violet.
# La salle s'occupe des cases (occuper / libérer) et du trou qui se rouvre.
func revenir(cible: Vector2i) -> void:
	for t in [_tween_chute, _tween_pousse]:
		if t != null and t.is_valid():
			t.kill()
	en_mouvement = false
	_comble = false
	visible = true
	z_index = 0
	_sprite.scale = Vector2.ONE
	_sprite.rotation = 0.0
	_sprite.modulate = Color(1, 1, 1)
	_ombre.visible = true
	_sprite.texture = _texture_normale
	_sprite.position = Vector2(0, TUILE - _texture_normale.get_height())
	_collision.set_deferred("disabled", false)
	case = cible
	position = Vector2(case * TUILE)
	modulate = Color(1.8, 1.1, 2.3, 0.2)
	create_tween().tween_property(self, "modulate", Color(1, 1, 1, 1), 0.5)


func _jouer_son() -> void:
	var flux = load(SON_POUSSE)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -8.0
	salle.add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)
