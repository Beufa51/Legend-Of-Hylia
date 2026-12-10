extends StaticBody2D
class_name Meche
# Un brin de MÈCHE (ronces sèches, les mêmes que celles du village) posé au sol : on peut marcher dessus.
# Un coup de lance ENFLAMMÉE y met le feu, et la flamme COURT de brin en brin (cases voisines, pas en diagonale)
# jusqu'au bout de la traînée. Un brin « bol » (`fin`) est une vasque de pierre : une fois allumée, elle reste allumée.
# Quand tous les bols de la salle brûlent EN MÊME TEMPS, la salle l'annonce (voir room.gd::meche_allumee) ; un bol seul s'éteint après DUREE_BOL.
# La mèche brûlée repousse au bout de quelques secondes : on peut toujours recommencer.

const DELAI := 0.16      # secondes avant que le feu gagne les cases voisines
const DUREE := 0.9       # secondes de flamme sur un brin avant qu'il ne soit en cendres
const REPOUSSE := 7.0    # secondes avant que la cendre redevienne de la paille
const DUREE_BOL := 6.0   # un bol allumé s'éteint au bout de 6 s : il faut allumer LES DEUX bols pendant ce temps
const FRAIS := 0
const BRULE := 1
const CENDRE := 2
const VOISINS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const SON_CRAQUE := "res://Assets/Ninja_adventure/Audio/Sounds/Elemental/Fire.wav"

var salle: Node2D
var case: Vector2i
var fin := false        # c'est un bol de pierre (le bout de la mèche)
var phase := FRAIS
var definitif := false  # énigme résolue : plus de repousse
var _t := 0.0
var _anim := 0.0
var _propage := false
var _graine := 0.0
var _lueur: PointLight2D
var _ronce: Sprite2D   # l'image des ronces du village (v_ronces_m), posée sur les brins de mèche


func initialiser(une_salle: Node2D, une_case: Vector2i, est_un_bol: bool) -> void:
	salle = une_salle
	case = une_case
	fin = est_un_bol
	_graine = float((case.x * 37 + case.y * 91) % 17)
	# couche 2 : on marche dessus (comme l'herbe haute), mais la lance la touche
	collision_layer = 2
	collision_mask = 0
	var forme := RectangleShape2D.new()
	forme.size = Vector2(12, 12)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(8, 8)
	add_child(collision)
	if fin:
		add_to_group("frappable")   # l'aide visuelle (anneau doré) montre les bols
	else:
		var tex := Ecran.charger_hd("v_ronces_m")
		if tex != null:
			_ronce = Sprite2D.new()
			_ronce.texture = tex
			_ronce.centered = false
			var t := tex.get_size()
			_ronce.position = Vector2(8.0 - t.x / 2.0, 16.0 - t.y)   # centrée sur la case, posée sur son bord bas
			_ronce.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_ronce.flip_h = int(_graine) % 2 == 1   # un brin sur deux retourné : pas de motif qui se répète
			Ecran.pixeliser(_ronce)
			add_child(_ronce)
	z_index = 0
	set_process(true)


# Appelé par la lance : seule une lance enflammée allume la mèche (et elle s'éteint : il faudra retourner au foyer).
func frapper() -> void:
	var joueur = get_tree().get_first_node_in_group("joueur")
	if joueur == null or not joueur.a_feu():
		return
	if phase != FRAIS:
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
	if fin and _lueur == null:
		_lueur = Lumiere.creer(Color(1.0, 0.6, 0.25), 0.9, 0.8)
		_lueur.position = Vector2(8, 8)
		add_child(_lueur)
	if salle != null and salle.has_method("meche_allumee"):
		salle.meche_allumee(self)
	queue_redraw()


# Salle résolue (rechargée) : tout est déjà brûlé, le bol brûle toujours.
func finir_instantane() -> void:
	definitif = true
	if fin:
		phase = BRULE
		if _lueur == null:
			_lueur = Lumiere.creer(Color(1.0, 0.6, 0.25), 0.9, 0.8)
			_lueur.position = Vector2(8, 8)
			add_child(_lueur)
	else:
		phase = CENDRE
	queue_redraw()


# La touche R : tout redevient de la paille fraîche (les bols s'éteignent aussi).
func remettre() -> void:
	if definitif:
		return
	phase = FRAIS
	_t = 0.0
	_propage = false
	if _lueur != null:
		_lueur.queue_free()
		_lueur = null
	queue_redraw()


func _process(delta: float) -> void:
	_anim += delta
	if phase == BRULE:
		_t += delta
		if not _propage and _t >= DELAI:
			_propage = true
			for d in VOISINS:
				var voisin = salle.meche_en(case + d)
				if voisin != null:
					voisin.allumer()
		if not fin and _t >= DUREE:
			phase = CENDRE
			_t = 0.0
		elif fin and not definitif and _t >= DUREE_BOL:
			phase = FRAIS   # le bol s'éteint : l'autre n'a pas été allumé à temps
			_t = 0.0
			if _lueur != null:
				_lueur.queue_free()
				_lueur = null
			queue_redraw()
		elif fin and _lueur != null and _t > DUREE_BOL - 1.5:
			_lueur.energy = 0.3 + 0.5 * absf(sin(_anim * 14.0))   # dernières secondes : la flamme vacille
		if salle != null and salle.grille == Etat.salle_courante:
			queue_redraw()
	elif phase == CENDRE and not definitif:
		_t += delta
		if _t >= REPOUSSE:
			phase = FRAIS
			_t = 0.0
			queue_redraw()


func _dessiner_paille() -> void:
	var s := _graine
	var tons := [Color(0.80, 0.67, 0.34), Color(0.66, 0.52, 0.24), Color(0.86, 0.74, 0.42)]
	for i in 7:
		var x := 3.0 + (i * 2.0) + fmod(s * (i + 1.0), 2.0)
		var h := 5.0 + fmod(s + i * 3.0, 5.0)
		var pente := (fmod(s * 0.7 + i, 3.0) - 1.0) * 1.4
		draw_line(Vector2(x, 13.0), Vector2(x + pente, 13.0 - h), Color(0.25, 0.17, 0.08), 2.0)
		draw_line(Vector2(x, 13.0), Vector2(x + pente, 13.0 - h), tons[i % 3], 1.0)
	# une petite ronce sèche en travers
	draw_line(Vector2(2, 11), Vector2(13, 9 + fmod(s, 3.0)), Color(0.32, 0.22, 0.12), 1.0)
	draw_circle(Vector2(5 + fmod(s, 4.0), 10), 0.8, Color(0.5, 0.2, 0.15))


func _dessiner_bol(allume: bool) -> void:
	draw_circle(Vector2(8, 9), 7.2, Color(0.12, 0.13, 0.17))
	draw_circle(Vector2(8, 9), 6.4, Color(0.55, 0.57, 0.62))
	draw_circle(Vector2(8, 9), 5.6, Color(0.40, 0.42, 0.48))
	draw_circle(Vector2(8, 9.5), 4.4, Color(0.13, 0.12, 0.14) if not allume else Color(0.35, 0.12, 0.05))
	if not allume:
		draw_line(Vector2(5, 10), Vector2(11, 8.5), Color(0.62, 0.5, 0.26), 1.0)   # un peu de paille au fond
		draw_line(Vector2(6, 8), Vector2(10.5, 11), Color(0.5, 0.4, 0.2), 1.0)
	draw_arc(Vector2(8, 9), 6.4, PI * 1.1, PI * 1.7, 8, Color(0.8, 0.82, 0.88), 1.0)   # reflet sur le rebord


func _dessiner_flammes(grandes: bool) -> void:
	var t := _anim * 11.0 + _graine
	var n := 4 if grandes else 3
	var taille := 1.0
	if fin and not definitif:
		taille = clampf((DUREE_BOL - _t) / 2.0, 0.3, 1.0)   # la flamme du bol rétrécit avant de s'éteindre
	for i in n:
		var cx := 8.0 + (i - (n - 1) / 2.0) * (3.6 if grandes else 3.0)
		var h := ((9.0 if grandes else 7.0) + sin(t + i * 2.1) * 2.2) * taille
		var l := 2.6 if grandes else 2.2
		var haut := Vector2(cx + sin(t * 0.7 + i) * 1.4, 11.0 - h)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - l, 12), Vector2(cx - l * 0.6, 12 - h * 0.5), haut, Vector2(cx + l * 0.6, 12 - h * 0.5), Vector2(cx + l, 12)]), Color(1.0, 0.36, 0.1, 0.95))
		draw_colored_polygon(PackedVector2Array([Vector2(cx - l * 0.55, 12), haut + Vector2(0, h * 0.35), Vector2(cx + l * 0.55, 12)]), Color(1.0, 0.82, 0.3, 1.0))


func _dessiner_cendre() -> void:
	var rest := clampf(1.0 - _t / REPOUSSE, 0.0, 1.0)
	for i in 6:
		var p := Vector2(3.0 + fmod(_graine * (i + 2.0), 10.0), 7.0 + fmod(_graine * 1.7 + i * 3.0, 6.0))
		draw_rect(Rect2(p, Vector2(2, 1)), Color(0.16, 0.14, 0.13, 0.9))
	draw_rect(Rect2(Vector2(2, 11), Vector2(12, 2)), Color(0.2, 0.18, 0.17, 0.55))
	if rest > 0.6:   # quelques braises qui s'éteignent
		var braise := 0.4 + 0.6 * absf(sin(_anim * 6.0 + _graine))
		draw_circle(Vector2(5.0 + fmod(_graine, 6.0), 10.0), 0.9, Color(1.0, 0.45, 0.1, (rest - 0.6) * 2.5 * braise))


func _maj_ronce() -> void:
	if _ronce == null:
		return
	_ronce.visible = phase != CENDRE and not (phase == BRULE and _t >= DUREE * 0.6)
	if phase == BRULE:
		var noir := 1.0 - 0.75 * clampf(_t / (DUREE * 0.6), 0.0, 1.0)   # les ronces noircissent dans le feu
		_ronce.modulate = Color(noir, noir * 0.9, noir * 0.8)
	else:
		_ronce.modulate = Color.WHITE


func _draw() -> void:
	_maj_ronce()
	match phase:
		FRAIS:
			if fin:
				_dessiner_bol(false)
			else:
				_dessiner_paille()
		BRULE:
			if fin:
				_dessiner_bol(true)
				_dessiner_flammes(true)
			else:
				var cuit := clampf(_t / DUREE, 0.0, 1.0)
				if cuit < 0.5:
					_dessiner_paille()
				else:
					_dessiner_cendre()
				_dessiner_flammes(false)
		CENDRE:
			if fin:
				_dessiner_bol(false)
			else:
				_dessiner_cendre()


func _jouer_son() -> void:
	var flux = load(SON_CRAQUE)
	if flux == null or salle == null or salle.grille != Etat.salle_courante:
		return
	if not fin and int(_graine) % 3 != 0:
		return   # un brin sur trois crépite : sinon le feu qui court devient un vacarme
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -14.0 if not fin else -6.0
	lecteur.pitch_scale = randf_range(1.1, 1.5)
	salle.add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)
