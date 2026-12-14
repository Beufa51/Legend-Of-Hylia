extends StaticBody2D
class_name Pivot
# Le PIVOT (lettre `!`) : un piédestal de pierre à rose des vents. Un coup d'épée fait BASCULER la salle :
# tout ce qui est lourd (les blocs) glisse à l'opposé du côté d'où l'on frappe (frappé depuis l'ouest = tout glisse vers l'est).

var _salle
var _boussole: Node2D
var _sprite: Sprite2D
var _tex_off: Texture2D
var _tex_on: Texture2D
var _luit := 0.0
var _dernier := 0
var _cap := 0.0   # direction de la dernière bascule (radians), la rose des vents s'y tourne


func initialiser(salle) -> void:
	_salle = salle
	add_to_group("frappable")
	var forme := RectangleShape2D.new()
	forme.size = Vector2(14, 12)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(8, 9)
	add_child(collision)
	# images Gemini (Outils/traiter_pivot.py) : piédestal éteint / brillant ; repli sur le dessin en code si absentes
	if Ecran.existe("res://Assets/HD/pivot.png"):
		_tex_off = Ecran.charger_brut("res://Assets/HD/pivot.png")
		_tex_on = Ecran.charger_brut("res://Assets/HD/pivot_on.png")
		_sprite = Sprite2D.new()
		_sprite.texture = _tex_off
		_sprite.scale = Vector2(1.0 / 3.0, 1.0 / 3.0)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_sprite.centered = false
		var taille := _tex_off.get_size() / 3.0
		_sprite.position = Vector2(8.0 - taille.x / 2.0, 16.0 - taille.y)
		add_child(_sprite)
		return
	_boussole = Node2D.new()
	_boussole.position = Vector2(8, 7)
	_boussole.draw.connect(_dessiner)
	add_child(_boussole)


func frapper() -> void:
	var maintenant := Time.get_ticks_msec()
	if maintenant - _dernier < 700:
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return
	var d := (global_position + Vector2(8, 8)) - joueur.global_position
	var dir := Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, int(signf(d.y)))
	if dir == Vector2i.ZERO:
		return
	_dernier = maintenant
	_luit = 1.0
	_cap = Vector2(dir).angle()
	_salle.pivoter(dir)


func _process(delta: float) -> void:
	_luit = maxf(0.0, _luit - delta * 1.4)
	if _sprite != null:
		_sprite.texture = _tex_on if _luit > 0.0 else _tex_off
		return
	_boussole.rotation = lerp_angle(_boussole.rotation, _cap, minf(1.0, delta * 8.0))
	_boussole.queue_redraw()


func _dessiner() -> void:
	var c := Vector2.ZERO
	_boussole.draw_set_transform(Vector2.ZERO, -_boussole.rotation, Vector2.ONE)
	_boussole.draw_rect(Rect2(-7, -7, 14, 15), Color(0.10, 0.11, 0.15))
	_boussole.draw_rect(Rect2(-6, -6, 12, 13), Color(0.34, 0.38, 0.47))
	_boussole.draw_rect(Rect2(-6, -6, 12, 2), Color(0.58, 0.63, 0.74))
	_boussole.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var or_ := Color(1.0, 0.8, 0.3).lerp(Color.WHITE, _luit)
	# rose des vents : 4 pointes, la pointe « est » (le sens de la dernière bascule) est la plus longue
	for i in 4:
		var a := i * PI / 2.0
		var l := 5.2 if i == 0 else 3.6
		var u := Vector2.from_angle(a)
		var p := Vector2.from_angle(a + PI / 2.0)
		_boussole.draw_colored_polygon(PackedVector2Array([c + u * l, c + p * 1.5, c - p * 1.5]), or_ if i == 0 else Color(0.8, 0.65, 0.3))
	_boussole.draw_circle(c, 1.2, Color(0.16, 0.14, 0.1))
