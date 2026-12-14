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
	# piédestal dessiné en code : même pierre bleu-gris que les blocs, 4 flèches dorées (celle du dernier coup s'allume)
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
	_souffle(dir)
	_salle.pivoter(dir)


func _process(delta: float) -> void:
	_luit = maxf(0.0, _luit - delta * 1.4)
	_boussole.queue_redraw()


func _dessiner() -> void:
	var c := Vector2.ZERO
	# socle de pierre (mêmes tons que les blocs et les murs)
	_boussole.draw_rect(Rect2(-8, -6, 16, 15), Color(0.09, 0.11, 0.21))
	_boussole.draw_rect(Rect2(-7, -7, 14, 14), Color(0.23, 0.33, 0.42))
	_boussole.draw_rect(Rect2(-7, -7, 14, 2), Color(0.45, 0.58, 0.68))
	_boussole.draw_rect(Rect2(-7, 5, 14, 2), Color(0.12, 0.18, 0.28))
	var dernier := int(round(_cap / (PI / 2.0))) & 3   # 0 est, 1 sud, 2 ouest, 3 nord
	for i in 4:
		var u := Vector2.from_angle(i * PI / 2.0)
		var p := Vector2(-u.y, u.x)
		var allume := _luit > 0.0 and i == dernier
		var couleur := Color(1.0, 0.95, 0.6).lerp(Color(1.0, 0.8, 0.3), 1.0 - _luit) if allume else Color(0.75, 0.6, 0.28)
		_boussole.draw_colored_polygon(PackedVector2Array([c + u * 6.2, c + u * 2.2 + p * 2.6, c + u * 2.2 - p * 2.6]), couleur)
	_boussole.draw_circle(c, 1.6, Color(0.95, 0.8, 0.35) if _luit > 0.0 else Color(0.5, 0.42, 0.2))


# Le « souffle » : des chevrons dorés traversent toute la salle dans le sens où les blocs vont glisser.
func _souffle(dir: Vector2i) -> void:
	var s := Souffle.new()
	s.dir = Vector2(dir)
	s.z_index = 4
	_salle.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "t", 1.0, 0.6)
	tw.tween_callback(s.queue_free)


class Souffle extends Node2D:
	var dir := Vector2.RIGHT
	var t := 0.0

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var zone := Rect2(32, 32, 336, 160)
		var u := dir
		var p := Vector2(-u.y, u.x)
		var alpha := sin(t * PI) * 0.55
		var couleur := Color(1.0, 0.85, 0.4, alpha)
		var horizontal := absf(u.x) > 0.5
		var voies := 5 if horizontal else 10
		var long := zone.size.x if horizontal else zone.size.y
		for j in voies:
			var lateral := (zone.position.y + 16.0 + j * 32.0) if horizontal else (zone.position.x + 16.0 + j * 32.0)
			for i in 5:
				var avance := fposmod(i * 72.0 + t * 110.0, long)
				var along := avance if (u.x + u.y) > 0.0 else long - avance
				var pos := Vector2(zone.position.x + along, lateral) if horizontal else Vector2(lateral, zone.position.y + along)
				if not zone.has_point(pos):
					continue
				draw_polyline(PackedVector2Array([pos - u * 4.0 + p * 6.0, pos + u * 4.0, pos - u * 4.0 - p * 6.0]), couleur, 2.0)
