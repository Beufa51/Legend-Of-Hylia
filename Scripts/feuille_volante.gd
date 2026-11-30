extends Polygon2D
class_name FeuilleVolante
# Une feuille d'herbe coupée : lancée avec une vitesse, elle retombe (gravité), tourne sur elle-même et s'efface.
# (Elle vit seule : la touffe qui l'a lancée a déjà disparu.)

var vitesse := Vector2.ZERO
var duree := 0.6
var spin := 0.0
var _depart := Vector2.ZERO
var _t := 0.0
const GRAVITE := 150.0


static func lancer(parent: Node, depart: Vector2, v: Vector2, d: float, couleur: Color) -> void:
	var f := FeuilleVolante.new()
	f.polygon = PackedVector2Array([Vector2(0, -2.6), Vector2(1.7, 0), Vector2(0, 2.6), Vector2(-1.7, 0)])
	f.color = couleur
	f.scale = Vector2.ONE * randf_range(0.8, 1.5)
	f.rotation = randf() * TAU
	f.position = depart
	f.z_index = 3
	f.vitesse = v
	f.duree = d
	f.spin = randf_range(-9.0, 9.0)
	f._depart = depart
	parent.add_child(f)


func _process(delta: float) -> void:
	_t += delta
	if _t >= duree:
		queue_free()
		return
	position = _depart + vitesse * _t + Vector2(0, 0.5 * GRAVITE * _t * _t)
	rotation += spin * delta
	modulate.a = clampf((duree - _t) / (duree * 0.4), 0.0, 1.0)
