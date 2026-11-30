extends CanvasLayer
class_name ResultatMiniJeu
# Panneau de RÉSULTAT d'un mini-jeu : titre, médaille du ruban (bronze / argent / or), score, rubis offerts, record.
# Il surgit au centre de l'écran avec un petit rebond et des étincelles, reste quelques secondes (ou jusqu'à un appui sur
# Espace / J), puis s'efface. Utilisation : ResultatMiniJeu.montrer(noeud, "Bravo !", ["Score : 12 pots", ...], rang, record).

const COULEURS := [Color(0.80, 0.50, 0.22), Color(0.82, 0.84, 0.90), Color(1.0, 0.82, 0.22)]   # bronze, argent, or
const DUREE := 5.0
const TAILLE := Vector2(236, 108)

var _prise := 0.0       # temps écoulé (pour ignorer l'appui qui vient de couper le dernier pot)
var _ferme := false
var _panneau: Panel


static func montrer(parent: Node, titre: String, lignes: Array, rang: int, record: bool) -> void:
	var r := ResultatMiniJeu.new()
	parent.add_child(r)
	r._construire(titre, lignes, rang, record)


func _construire(titre: String, lignes: Array, rang: int, record: bool) -> void:
	layer = 5
	_panneau = Panel.new()
	_panneau.size = TAILLE
	_panneau.position = (Vector2(400, 224) - TAILLE) / 2.0 - Vector2(0, 10)
	_panneau.pivot_offset = TAILLE / 2.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.07, 0.14, 0.94)
	style.border_color = COULEURS[rang] if rang >= 0 else Color(0.55, 0.55, 0.62)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	_panneau.add_theme_stylebox_override("panel", style)
	add_child(_panneau)

	var t := _etiquette(titre, 14, Color(1.0, 0.92, 0.55))
	t.position = Vector2(0, 6)
	t.size = Vector2(TAILLE.x, 20)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panneau.add_child(t)

	var m := Medaille.new()
	m.rang = rang
	m.position = Vector2(14, 34)
	m.size = Vector2(52, 52)
	_panneau.add_child(m)

	var y := 32.0
	for i in lignes.size():
		var l := String(lignes[i])
		var couleur := Color(0.92, 0.92, 0.95)
		if l.begins_with("+"):
			couleur = Color(0.5, 1.0, 0.55)   # rubis offerts
		elif l.begins_with("Ruban") or l.begins_with("Nouveau"):
			couleur = Color(1.0, 0.85, 0.35)
		var e := _etiquette(l, 10, couleur)
		e.position = Vector2(76, y)
		e.size = Vector2(TAILLE.x - 84, 14)
		_panneau.add_child(e)
		y += 15.0
	var bas := _etiquette("Espace : continuer", 8, Color(0.6, 0.6, 0.7))
	bas.position = Vector2(0, TAILLE.y - 14)
	bas.size = Vector2(TAILLE.x, 12)
	bas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panneau.add_child(bas)

	# Apparition : rebond
	_panneau.scale = Vector2(0.5, 0.5)
	_panneau.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panneau, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panneau, "modulate:a", 1.0, 0.2)
	# Étincelles autour de la médaille (ruban gagné ou record)
	if rang >= 0 or record:
		_etincelles(_panneau.position + m.position + Vector2(26, 26), COULEURS[rang] if rang >= 0 else COULEURS[2])


func _etiquette(texte: String, taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	return l


func _etincelles(centre: Vector2, couleur: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = centre
	p.amount = 26
	p.lifetime = 1.1
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 95.0
	p.gravity = Vector2(0, 90)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = couleur.lightened(0.3)
	add_child(p)
	p.emitting = true


func _process(delta: float) -> void:
	_prise += delta
	if _ferme:
		return
	if _prise > 0.9 and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_accept")) or _prise > DUREE:
		_ferme = true
		var tw := create_tween()
		tw.tween_property(_panneau, "modulate:a", 0.0, 0.3)
		tw.tween_callback(queue_free)


# La médaille : un disque du métal du ruban, un anneau plus clair, une étoile au centre ; grise avec « ? » sans ruban.
class Medaille extends Control:
	var rang := -1
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var base: Color = ResultatMiniJeu.COULEURS[rang] if rang >= 0 else Color(0.42, 0.42, 0.48)
		var respire := 1.0 + 0.04 * sin(_t * 4.0)
		draw_circle(c + Vector2(1, 2), 23.0 * respire, Color(0, 0, 0, 0.4))
		draw_circle(c, 22.0 * respire, base.darkened(0.35))
		draw_circle(c, 19.0 * respire, base)
		draw_arc(c, 15.0 * respire, 0.0, TAU, 28, base.lightened(0.45), 1.5)
		if rang >= 0:
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2.0 + i * PI / 5.0
				var r := (11.0 if i % 2 == 0 else 4.6) * respire
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts, base.lightened(0.6))
			var reflet := fmod(_t * 0.9, 2.0)   # un éclat qui traverse la médaille de temps en temps
			if reflet < 0.5:
				draw_circle(c + Vector2(-12 + reflet * 48.0, -10 + reflet * 20.0), 2.2, Color(1, 1, 1, 0.8))
		else:
			var f := ThemeDB.fallback_font
			draw_string(f, c + Vector2(-5, 7), "?", HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color(0.8, 0.8, 0.85))
