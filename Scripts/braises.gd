class_name Braises
extends Node
## Petits effets de particules très légers, sans collision : étincelles de braise qui montent d'un feu,
## et poussière soulevée par les pas en courant.

## Étincelles orange qui montent d'un brasero ou d'une torche (matériau additif, quelques points par seconde).
static func creer_braises(position: Vector2, largeur: float = 6.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = position
	p.amount = 5
	p.lifetime = 1.6
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(largeur, 1.0)
	p.direction = Vector2(0, -1)
	p.spread = 25.0
	p.gravity = Vector2(0, -6)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 18.0
	p.scale_amount_min = 0.9
	p.scale_amount_max = 1.5
	var rampe := Gradient.new()
	rampe.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
	rampe.add_point(0.5, Color(1.0, 0.5, 0.15, 0.8))
	rampe.set_color(rampe.get_point_count() - 1, Color(0.8, 0.2, 0.05, 0.0))
	p.color_ramp = rampe
	p.explosiveness = 0.0
	p.randomness = 1.0
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.z_index = 3
	return p


## Petit nuage de poussière aux pieds (une seule fois), teinté selon le sol.
static func poussiere(parent: Node, position: Vector2, sol: String) -> void:
	var p := CPUParticles2D.new()
	p.position = position
	p.one_shot = true
	p.emitting = true
	p.amount = 4
	p.lifetime = 0.45
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 16.0
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.2
	var teinte := Color(0.75, 0.72, 0.66)
	match sol:
		"herbe": teinte = Color(0.55, 0.7, 0.4)
		"terre": teinte = Color(0.68, 0.55, 0.38)
		"bois": teinte = Color(0.7, 0.58, 0.42)
	var rampe := Gradient.new()
	rampe.set_color(0, Color(teinte.r, teinte.g, teinte.b, 0.55))
	rampe.set_color(1, Color(teinte.r, teinte.g, teinte.b, 0.0))
	p.color_ramp = rampe
	p.z_index = -1
	parent.add_child(p)
	p.get_tree().create_timer(0.8).timeout.connect(p.queue_free)
