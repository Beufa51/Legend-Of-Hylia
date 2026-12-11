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


func _process(delta: float) -> void:
	_t += delta
	if _salle != null and _salle.grille == Etat.salle_courante:
		modulate.a = 0.92 + 0.08 * sin(_t * 1.3)
