extends Node
# Test de l'écran titre en rendu réel : lance EcranTitre et photographie l'écran à des instants choisis.
# Lancer : xvfb-run -a godot --path . --rendering-driver opengl3 res://Tests/capturer_titre.tscn
# Les captures vont dans user://titre/ ; chaque ligne affiche l'état (vidéo, logo, menu).

const INSTANTS := [0.4, 1.5, 3.0, 5.5, 8.0, 11.7, 12.6, 14.0, 21.0, 30.0]

var _titre: EcranTitre
var _t := 0.0
var _i := 0
var _erreurs := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://titre")
	_titre = EcranTitre.new()
	add_child(_titre)
	print("[titre] démarrage, vidéo A = ", _titre._video_a != null)
	if _titre._video_a == null:
		_erreurs += 1


func _process(delta: float) -> void:
	_t += delta
	if _i < INSTANTS.size() and _t >= INSTANTS[_i]:
		var img := get_viewport().get_texture().get_image()
		img.save_png("user://titre/t%04.1f.png" % INSTANTS[_i])
		var pos := _titre._video_a.stream_position if is_instance_valid(_titre._video_a) and _titre._video_a.visible else -1.0
		print("[titre] t=%.1f A=%.2f boucle=%s logo=%s menu=%s B_joue=%s" % [_t, pos, _titre._boucle_lancee, _titre._logo_montre, _titre._menu_montre, _titre._video_b.is_playing()])
		_i += 1
	if _i >= INSTANTS.size():
		if not (_titre._boucle_lancee and _titre._logo_montre and _titre._menu_montre and _titre._video_b.is_playing()):
			_erreurs += 1
			print("[titre] ERREUR : l'enchaînement n'a pas marché")
		print("[titre] ", "TOUT BON" if _erreurs == 0 else "PROBLÈME")
		get_tree().quit(1 if _erreurs > 0 else 0)
