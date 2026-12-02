extends StaticBody2D
class_name Herbe
# Une touffe d'herbe haute qu'on coupe à la lance (comme dans Zelda) : feuilles qui volent, parfois un rubis ou un cœur.
# Elle repousse quand on revient dans l'écran (elle est recréée avec lui), sauf si `repousse` est faux.

const SON_COUPE := "res://Assets/Ninja_adventure/Audio/Sounds/Whoosh & Slash/Slash.wav"
const VARIANTES := ["v_herbe_haute_1", "v_herbe_haute_2", "v_herbe_haute_3", "v_herbe_haute_4"]

var _coupee := false
var _sprite: Sprite2D
var _sur_coupe: Callable    # appelé quand elle est coupée (mini-jeu du champ : compter les rubis...)
var chance_rubis := 0.28
var chance_coeur := 0.06


# `texture` : image de la touffe (16x16) ; la position du nœud = coin haut-gauche de sa case.
func initialiser(texture: Texture2D) -> void:
	add_to_group("cassable")
	# On MARCHE dans l'herbe haute (comme dans Zelda) : elle est sur la couche 2, que le héros ne heurte pas
	# mais que la lance touche (player.gd : zone de la lance = couches 1 et 2). Elle ne bloque donc jamais un chemin.
	collision_layer = 2
	collision_mask = 0
	_sprite = Sprite2D.new()
	_sprite.texture = texture
	if Ecran.est_hd(texture):   # une touffe qui repousse est recréée après le passage de lisser_hd : même rendu que le reste du décor
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		Ecran.pixeliser(_sprite)
	_sprite.centered = false
	_sprite.offset = Vector2(0, -16)    # pivot au pied : le haut ploie, le pied ne bouge pas
	_sprite.position = Vector2(0, 15)
	add_child(_sprite)
	var forme := RectangleShape2D.new()
	forme.size = Vector2(12, 12)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(8, 8)
	add_child(collision)
	_sprite.rotation = 0.0


# Léger balancement quand le joueur passe tout près (vie !)
func _process(_delta: float) -> void:
	if _coupee or get_parent().grille != Etat.salle_courante:
		return   # inutile d'animer une touffe qu'on ne voit pas
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return
	var d := joueur.global_position.distance_to(global_position + Vector2(8, 8))
	var bouge: bool = joueur is CharacterBody2D and (joueur as CharacterBody2D).velocity.length() > 5.0
	# on la frôle : elle ploie du côté opposé au héros ; en marchant dedans elle frissonne et lâche parfois une feuille
	var cible := 0.0
	if d < 22.0:
		var cote := signf(global_position.x + 8.0 - joueur.global_position.x)
		cible = cote * 0.22 + (sin(Time.get_ticks_msec() / 70.0) * 0.12 if bouge and d < 13.0 else 0.0)
	_sprite.skew = lerpf(_sprite.skew, cible, 0.25)
	if bouge and d < 11.0 and randf() < 0.012:
		_feuille(position + Vector2(8, 6), Vector2(randf_range(-14.0, 14.0), randf_range(-34.0, -18.0)), 0.55)


func frapper() -> void:
	couper()


func couper() -> void:
	if _coupee:
		return
	_coupee = true
	var centre := global_position + Vector2(8, 8)
	Butin.lacher(get_parent(), centre, chance_rubis, chance_coeur)
	if _sur_coupe.is_valid():
		_sur_coupe.call(centre)
	_gerbe(position + Vector2(8, 8))   # (coordonnées de l'écran : les feuilles sont ses enfants)
	_laisser_chaume()
	var flux = load(SON_COUPE)
	if flux != null:
		var lecteur := AudioStreamPlayer2D.new()
		lecteur.stream = flux
		lecteur.volume_db = -10.0
		lecteur.pitch_scale = randf_range(1.15, 1.55)
		get_parent().add_child(lecteur)
		lecteur.global_position = global_position
		lecteur.play()
		lecteur.finished.connect(lecteur.queue_free)
	queue_free()


const VERTS := [Color(0.42, 0.72, 0.22), Color(0.62, 0.86, 0.3), Color(0.3, 0.58, 0.2), Color(0.78, 0.9, 0.38)]


# La gerbe de feuilles façon Zelda : une dizaine de feuilles jaillissent en tournoyant, un éclat clair s'élargit, un souffle de poussière.
func _gerbe(centre: Vector2) -> void:
	for i in 11:
		var angle := TAU * (float(i) / 11.0) + randf_range(-0.3, 0.3)
		var vitesse := randf_range(26.0, 62.0)
		_feuille(centre + Vector2(randf_range(-3, 3), randf_range(-2, 3)), Vector2(cos(angle), sin(angle)) * vitesse + Vector2(0, -26.0), randf_range(0.5, 0.8))
	var anneau := Line2D.new()
	anneau.width = 1.1
	anneau.default_color = Color(0.85, 0.97, 0.6, 0.55)
	anneau.closed = true
	for k in 14:
		anneau.add_point(Vector2(cos(TAU * k / 14.0), sin(TAU * k / 14.0)) * 3.5)
	anneau.position = centre
	anneau.z_index = 3
	get_parent().add_child(anneau)
	var t := anneau.create_tween().set_parallel(true)
	t.tween_property(anneau, "scale", Vector2(1.9, 1.5), 0.2).set_ease(Tween.EASE_OUT)
	t.tween_property(anneau, "modulate:a", 0.0, 0.2)
	t.chain().tween_callback(anneau.queue_free)


# Une feuille lancée avec une vitesse (voir feuille_volante.gd : elle vit seule, la touffe disparaît juste après).
func _feuille(depart: Vector2, vitesse: Vector2, duree: float) -> void:
	FeuilleVolante.lancer(get_parent(), depart, vitesse, duree, VERTS[randi() % VERTS.size()])


# Ce qui reste d'une touffe coupée : quelques brins courts, jusqu'à ce qu'elle repousse (l'écran les retire : Exterieur._planter).
func _laisser_chaume() -> void:
	var parent := get_parent()
	if not parent.has_method("ajouter_chaume"):
		return
	var chaume := Node2D.new()
	chaume.position = position
	for i in 6:
		var brin := Polygon2D.new()
		var x := 2.5 + i * 2.2 + randf_range(-0.8, 0.8)
		var h := randf_range(2.0, 4.2)
		brin.polygon = PackedVector2Array([Vector2(x - 0.9, 14.5), Vector2(x + 0.9, 14.5), Vector2(x + randf_range(-0.8, 0.8), 14.5 - h)])
		brin.color = VERTS[(i + 2) % VERTS.size()].darkened(0.25)
		chaume.add_child(brin)
	var ombre := Polygon2D.new()
	ombre.polygon = PackedVector2Array([Vector2(2, 14.5), Vector2(14, 14.5), Vector2(12, 16), Vector2(4, 16)])
	ombre.color = Color(0.0, 0.0, 0.0, 0.12)
	chaume.add_child(ombre)
	parent.add_child(chaume)
	parent.ajouter_chaume(Vector2i(int(position.x / 16.0), int(position.y / 16.0)), chaume)
