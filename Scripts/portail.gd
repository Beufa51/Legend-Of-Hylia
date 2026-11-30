extends StaticBody2D
class_name Portail
# Un PORTAIL fermé (rangée de poteaux) qui barre un passage tant qu'un drapeau n'est pas levé (ici : « maison_achetee »).
# Il s'ouvre EN DIRECT quand le drapeau est levé (les poteaux s'enfoncent), et n'existe plus si le drapeau l'est déjà au chargement.

const SON_OUVERTURE := "res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Impact5.wav"

var drapeau := ""
var _poteaux: Array = []


# `rect` = (x, y, largeur, hauteur) en cases de l'écran ; `texture` = image d'un poteau (1 case).
static func creer(parent: Node, rect: Rect2i, drapeau_ouverture: String, texture: Texture2D) -> Portail:
	if Etat.est(drapeau_ouverture):
		return null
	var p := Portail.new()
	p.drapeau = drapeau_ouverture
	p.collision_layer = 1
	p.collision_mask = 0
	parent.add_child(p)
	for j in rect.size.y:
		for i in rect.size.x:
			var coin := Vector2((rect.position.x + i) * Ecran.TUILE, (rect.position.y + j) * Ecran.TUILE)
			var s := Sprite2D.new()
			s.texture = texture
			s.centered = false
			s.position = coin + Vector2(0, Ecran.TUILE - texture.get_height())
			p.add_child(s)
			p._poteaux.append(s)
	var forme := RectangleShape2D.new()
	forme.size = Vector2(rect.size) * Ecran.TUILE
	var collision := CollisionShape2D.new()
	collision.shape = forme
	collision.position = Vector2(rect.position) * Ecran.TUILE + forme.size / 2.0
	p.add_child(collision)
	Etat.drapeau_change.connect(p._sur_drapeau)
	return p


func _sur_drapeau(nom: String) -> void:
	if nom != drapeau:
		return
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	var flux = load(SON_OUVERTURE)
	if flux:
		var lecteur := AudioStreamPlayer.new()
		lecteur.stream = flux
		lecteur.volume_db = -8.0
		add_child(lecteur)
		lecteur.play()
	var t := create_tween().set_parallel(true)
	for s in _poteaux:
		t.tween_property(s, "position:y", s.position.y + 10.0, 0.5)
		t.tween_property(s, "modulate:a", 0.0, 0.5)
	await t.finished
	queue_free()
