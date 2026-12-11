extends Sprite2D
class_name EclairageSalle
# Ambiance de lumière d'une salle de donjon : les coins et le pied des murs sont plus sombres (ombre d'occlusion douce),
# les bords de l'écran s'assombrissent légèrement (vignette), le centre reste clair. Une seule image fabriquée une fois
# (100x56 px agrandie x4, lissée) : coût nul. Les murs eux-mêmes ne sont pas touchés. Le contraste « respire » très peu
# (comme si les flammes éclairaient) pour que la salle ne paraisse pas figée.

const BLOC := 4                 # pixels de jeu par pixel de l'image d'ombre
const FORCE_MURS := 0.5         # ombre au pied des murs (0 à 1)
const FORCE_VIGNETTE := 0.28    # ombre des bords de l'écran
var _t := 0.0
var _salle: Room
var _brume: CPUParticles2D
var _etincelles_posees := false
var _delai := 0.0
const STYLES_BRUMEUX := ["nuit", "suie", "miroir_sombre", "ardoise", "gris"]


func initialiser(salle: Room) -> void:
	_salle = salle
	var cols := salle.layout[0].length()
	var lignes := salle.layout.size()
	var w := cols * 16 / BLOC
	var h := lignes * 16 / BLOC
	var mur := PackedFloat32Array()
	mur.resize(w * h)
	for y in h:
		for x in w:
			mur[y * w + x] = 1.0 if salle._est_mur(x * BLOC / 16, y * BLOC / 16) else 0.0
	var flou := _flouter(_flouter(mur, w, h, 3), w, h, 3)
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var i := y * w + x
			if mur[i] > 0.5:
				image.set_pixel(x, y, Color(0, 0, 0, 0))   # on ne touche pas aux murs
				continue
			var a := clampf(flou[i] * 1.7, 0.0, 1.0) * FORCE_MURS
			var dx := (float(x) / w - 0.5) * 2.0
			var dy := (float(y) / h - 0.5) * 2.0
			var d := sqrt(dx * dx * 0.8 + dy * dy)
			a += smoothstep(0.55, 1.25, d) * FORCE_VIGNETTE
			image.set_pixel(x, y, Color(0.02, 0.02, 0.07, clampf(a, 0.0, 0.7)))
	texture = ImageTexture.create_from_image(image)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	centered = false
	scale = Vector2(BLOC, BLOC)
	if STYLES_BRUMEUX.has(salle.sol_style) or salle.has_node("GouffreVie") or _a_du_gouffre(salle):
		_poser_brume()


# Flou « boîte » séparable (rayon en pixels de l'image).
func _flouter(src: PackedFloat32Array, w: int, h: int, rayon: int) -> PackedFloat32Array:
	var tmp := PackedFloat32Array()
	tmp.resize(w * h)
	var dst := PackedFloat32Array()
	dst.resize(w * h)
	var n := float(rayon * 2 + 1)
	for y in h:
		for x in w:
			var s := 0.0
			for k in range(-rayon, rayon + 1):
				s += src[y * w + clampi(x + k, 0, w - 1)]
			tmp[y * w + x] = s / n
	for y in h:
		for x in w:
			var s := 0.0
			for k in range(-rayon, rayon + 1):
				s += tmp[clampi(y + k, 0, h - 1) * w + x]
			dst[y * w + x] = s / n
	return dst


func _a_du_gouffre(salle: Room) -> bool:
	for ligne in salle.layout:
		if ligne.contains("q"):
			return true
	return false


# BRUME BASSE : de grosses bouffées très pâles qui dérivent lentement au ras du sol (dans la moitié basse de la salle).
func _poser_brume() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.75, 0.85, 1.0, 0.5))
	g.set_color(1, Color(0.75, 0.85, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_brume = CPUParticles2D.new()
	_brume.texture = tex
	_brume.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_brume.position = Vector2(200, 170)
	_brume.amount = 9
	_brume.lifetime = 12.0
	_brume.preprocess = 12.0
	_brume.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_brume.emission_rect_extents = Vector2(170, 24)
	_brume.direction = Vector2(1, 0)
	_brume.spread = 20.0
	_brume.gravity = Vector2.ZERO
	_brume.initial_velocity_min = 3.0
	_brume.initial_velocity_max = 7.0
	_brume.scale_amount_min = 1.6
	_brume.scale_amount_max = 3.2
	var fondu := Gradient.new()
	fondu.set_color(0, Color(1, 1, 1, 0))
	fondu.add_point(0.3, Color(1, 1, 1, 0.16))
	fondu.add_point(0.7, Color(1, 1, 1, 0.16))
	fondu.set_color(fondu.get_point_count() - 1, Color(1, 1, 1, 0))
	_brume.color_ramp = fondu
	_brume.z_index = 1
	get_parent().add_child.call_deferred(_brume)


# Étincelles dorées autour des plumes de pierre gravées une fois la plume gagnée (elles deviennent dorées : elles brillent).
func _poser_etincelles_plumes() -> void:
	if _etincelles_posees or _salle.drapeau_plumes_gravees == "" or not Etat.est(_salle.drapeau_plumes_gravees):
		return
	_etincelles_posees = true
	for plume in _salle._plumes_murales:
		var e := CPUParticles2D.new()
		e.position = plume.position + Vector2(8, 12)
		e.amount = 5
		e.lifetime = 1.8
		e.direction = Vector2(0, -1)
		e.spread = 50.0
		e.gravity = Vector2(0, -3)
		e.initial_velocity_min = 3.0
		e.initial_velocity_max = 8.0
		e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		e.emission_rect_extents = Vector2(7, 8)
		e.scale_amount_min = 0.8
		e.scale_amount_max = 1.4
		e.color = Color(1.0, 0.88, 0.45)
		e.z_index = 1
		_salle.add_child(e)


func _process(delta: float) -> void:
	_t += delta
	if _salle == null:
		return
	var en_vue := _salle.grille == Etat.salle_courante
	if en_vue:
		modulate.a = 0.92 + 0.08 * sin(_t * 1.3)
	if _brume != null:
		_brume.emitting = en_vue
	_delai -= delta
	if _delai <= 0.0:
		_delai = 1.0
		_poser_etincelles_plumes()
