extends StaticBody2D
class_name Coffre
# Un COFFRE (lettre `Q`) : un coup de lance l'ouvre (animation du pack donjon Craftpix). Il lève son
# drapeau (ex. une clé : la porte à serrure `E` qui attend ce drapeau pourra s'ouvrir) et l'objet trouvé
# s'élève au-dessus du coffre. Déjà ouvert (partie sauvegardée) : il reste ouvert et vide.

const SON := "res://Assets/Ninja_adventure/Audio/Sounds/Bonus/PowerUp1.wav"
const DECALAGE := Vector2(-2, -6)   # image 20x22 : la case 16x16 est en bas au centre

var drapeau := ""
var texte := ""
var recompense := ""   # pose au moment de l'ouverture (ex. "rubis:50", voir Etat.appliquer_pose)
var _sprite: Sprite2D
var _images: Array[Texture2D] = []
var _objet: Texture2D
var ouvert := false


func initialiser(nom_drapeau: String, message: String, images: Array[Texture2D], objet: Texture2D) -> void:
	drapeau = nom_drapeau
	texte = message
	_images = images
	_objet = objet
	add_to_group("frappable")
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.position = DECALAGE
	_sprite.texture = images[0]
	add_child(_sprite)
	var forme := RectangleShape2D.new()
	forme.size = Vector2(14, 12)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(8, 9)
	add_child(collision)
	if Etat.est(drapeau):
		ouvert = true
		_sprite.texture = images[-1]


# Appelé par la lance.
func frapper() -> void:
	if ouvert:
		return
	ouvert = true
	var flux = load(SON)
	if flux != null:
		var lecteur := AudioStreamPlayer.new()
		lecteur.stream = flux
		lecteur.volume_db = -4.0
		add_child(lecteur)
		lecteur.play()
	var tween := create_tween()
	tween.tween_method(func(t: float): _sprite.texture = _images[mini(int(t), _images.size() - 1)], 0.0, float(_images.size()) - 0.01, 0.4)
	_eclat_ouverture()
	# L'objet trouvé jaillit, grossit un peu, flotte et pulse, puis s'efface (façon « trouvaille » de Zelda)
	if _objet != null:
		var objet := Sprite2D.new()
		objet.texture = _objet
		objet.position = Vector2(8, 2)
		objet.scale = Vector2(0.4, 0.4)
		objet.z_index = 3
		add_child(objet)
		var t2 := create_tween()
		t2.tween_interval(0.25)   # le couvercle s'ouvre d'abord
		t2.set_parallel(true)
		t2.tween_property(objet, "position", Vector2(8, -20), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t2.tween_property(objet, "scale", Vector2(1.5, 1.5), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t2.chain().tween_property(objet, "position:y", -23.0, 0.7).set_trans(Tween.TRANS_SINE)
		t2.tween_property(objet, "modulate:a", 0.0, 0.3)
		t2.tween_callback(objet.queue_free)
	Etat.poser(drapeau)
	if recompense != "":
		Etat.appliquer_pose(recompense)
	if texte != "":
		Etat.annoncer(texte % Etat.nombre_insignes() if "%d" in texte else texte)   # (%d = nombre d'insignes de la Garde trouvés)


# Gerbe d'étincelles dorées + halo qui s'élargit quand le couvercle se soulève.
func _eclat_ouverture() -> void:
	var etincelles := CPUParticles2D.new()
	etincelles.position = Vector2(8, 2)
	etincelles.z_index = 2
	etincelles.emitting = false
	etincelles.one_shot = true
	etincelles.amount = 22
	etincelles.lifetime = 0.9
	etincelles.explosiveness = 0.95
	etincelles.direction = Vector2(0, -1)
	etincelles.spread = 70.0
	etincelles.initial_velocity_min = 30.0
	etincelles.initial_velocity_max = 70.0
	etincelles.gravity = Vector2(0, 90)
	etincelles.scale_amount_min = 1.0
	etincelles.scale_amount_max = 2.2
	etincelles.color = Color(1.0, 0.9, 0.45)
	add_child(etincelles)
	etincelles.restart()
	var halo := Line2D.new()
	halo.width = 2.0
	halo.default_color = Color(1.0, 0.95, 0.6, 0.8)
	halo.closed = true
	for k in 20:
		halo.add_point(Vector2(cos(TAU * k / 20.0), sin(TAU * k / 20.0)) * 6.0)
	halo.position = Vector2(8, 2)
	halo.z_index = 2
	add_child(halo)
	var t := halo.create_tween().set_parallel(true)
	t.tween_property(halo, "scale", Vector2(3.2, 2.4), 0.5).set_ease(Tween.EASE_OUT)
	t.tween_property(halo, "modulate:a", 0.0, 0.5)
	t.chain().tween_callback(halo.queue_free)
	get_tree().create_timer(1.2).timeout.connect(etincelles.queue_free)
