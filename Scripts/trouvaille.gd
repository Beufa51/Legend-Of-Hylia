extends Area2D
class_name Trouvaille
# (Si le drapeau `pris` commence par « ind_ » : simple INDICE sur la piste, ramassé sans présentation.)
# Un OBJET PERDU à rapporter (quête d'un habitant). Il n'apparaît que quand la quête est prise (drapeau `requis`) et pas encore
# faite (drapeau `pris` non levé) ; le héros le ramasse en marchant dessus. Il flotte doucement et brille pour qu'on le repère.

const SON := "res://Assets/Ninja_adventure/Audio/Sounds/Bonus/PowerUp1.wav"

var requis := ""
var pris := ""
var message := ""
var _sprite: Sprite2D
var _lueur: Sprite2D
var _temps := 0.0
var _ramasse := false


func initialiser(texture: Texture2D, drapeau_requis: String, drapeau_pris: String, texte: String) -> void:
	requis = drapeau_requis
	pris = drapeau_pris
	message = texte
	collision_layer = 0
	collision_mask = 1
	var forme := CircleShape2D.new()
	forme.radius = 9.0
	var collision := CollisionShape2D.new()
	collision.shape = forme
	add_child(collision)
	# halo doré additif
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 0.9, 0.5, 0.7), Color(1, 0.9, 0.5, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 34
	tex.height = 34
	_lueur = Sprite2D.new()
	_lueur.texture = tex
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lueur.material = mat
	add_child(_lueur)
	_sprite = Sprite2D.new()
	_sprite.texture = texture
	_sprite.offset = Vector2(0, -texture.get_height() / 2.0 + 6)   # posé sur le sol, centré sur la case
	add_child(_sprite)
	body_entered.connect(_sur_corps)
	_maj_visibilite()


func _maj_visibilite() -> void:
	var visible_maintenant := not _ramasse and Etat.est(requis) and not Etat.est(pris)
	visible = visible_maintenant
	monitoring = visible_maintenant


func _process(delta: float) -> void:
	_temps += delta
	_maj_visibilite()
	if visible:
		_sprite.position.y = -1.5 + sin(_temps * 3.0) * 1.5
		_lueur.modulate.a = 0.6 + 0.4 * sin(_temps * 4.0)


func _sur_corps(corps: Node) -> void:
	if _ramasse or not corps.is_in_group("joueur") or not visible:
		return
	_ramasse = true
	Etat.noter(pris)
	var joueur := corps as Node2D
	_sprite.visible = false
	_lueur.visible = false
	if pris.begins_with("ind_"):
		# simple INDICE (bout de linge, trace...) : un petit bruit et une phrase, sans présentation ni gel du héros
		var lecteur := AudioStreamPlayer.new()
		lecteur.stream = load(SON)
		lecteur.volume_db = -8.0
		lecteur.pitch_scale = 1.4
		lecteur.finished.connect(lecteur.queue_free)
		get_parent().add_child(lecteur)
		lecteur.play()
		Etat.annoncer(message)
		get_tree().create_timer(0.1).timeout.connect(queue_free)
		return
	Presentation.jouer(joueur, _sprite.texture, message)   # l'objet est brandi au-dessus du héros, avec son jingle
	get_tree().create_timer(0.1).timeout.connect(queue_free)
