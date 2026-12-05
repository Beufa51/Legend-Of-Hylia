extends Node
# Scène de démarrage (scène principale du projet).
# Pas de partie sauvegardée (1er lancement) : intro vidéo (passable), puis écran titre.
# Partie sauvegardée : écran titre directement (l'intro n'est pas rejouée à chaque lancement).
# L'écran titre (Scripts/ecran_titre.gd) enchaîne flash blanc -> village en boucle -> logo -> menu.
# « Continuer » -> la scène où il était ; « Nouvelle partie » -> efface la sauvegarde, puis village.

const NOUVELLE_PARTIE := "res://Scenes/village.tscn"
const INTRO := "res://Assets/Titre/intro.ogv"

var _fini := false   # évite de changer de scène deux fois (fin naturelle + passage manuel)
var _intro_finie := false
var _calque_intro: CanvasLayer


func _ready() -> void:
	if Etat.scene_sauvee == "" and ResourceLoader.exists(INTRO):
		_jouer_intro()
	else:
		_montrer_titre()


func _montrer_titre() -> void:
	var titre := EcranTitre.new()
	add_child(titre)
	titre.choisi.connect(_demarrer)
	# L'intro reste affichée une image de plus : pas d'écran noir entre sa fin et le flash blanc du titre.
	if _calque_intro != null:
		get_tree().create_timer(0.3).timeout.connect(func() -> void:
			if is_instance_valid(_calque_intro):
				_calque_intro.queue_free())


func _demarrer(continuer: bool) -> void:
	if continuer and Etat.scene_sauvee != "" and ResourceLoader.exists(Etat.scene_sauvee):
		get_tree().change_scene_to_file.call_deferred(Etat.scene_sauvee)
		return
	Etat.effacer()   # nouvelle partie : on repart de zéro (efface aussi la sauvegarde manuelle)
	_aller_au_village()


# Intro vidéo plein écran. Espace / Entrée / clic = passer. Sans fichier vidéo, on passe tout de suite.
func _jouer_intro() -> void:
	var calque := CanvasLayer.new()
	calque.layer = 5   # sous l'écran titre (calque 10) : le titre apparaît par-dessus la fin de l'intro
	add_child(calque)
	_calque_intro = calque

	var fond := ColorRect.new()
	fond.color = Color.BLACK
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	calque.add_child(fond)

	var video := VideoStreamPlayer.new()
	video.stream = load(INTRO)
	video.expand = true
	video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video.finished.connect(_fin_intro)
	calque.add_child(video)
	video.play()

	# Zone invisible qui capte les touches et les clics pour passer l'intro.
	var passer := Control.new()
	passer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	passer.mouse_filter = Control.MOUSE_FILTER_STOP
	passer.gui_input.connect(_sur_passer)
	calque.add_child(passer)
	passer.grab_focus()


func _sur_passer(evenement: InputEvent) -> void:
	var pressé: bool = evenement.is_action_pressed("ui_accept")
	if evenement is InputEventMouseButton and evenement.pressed:
		pressé = true
	elif evenement is InputEventKey and evenement.pressed and not evenement.echo:
		pressé = true
	elif evenement is InputEventJoypadButton and evenement.pressed:
		pressé = true
	if pressé:
		_fin_intro()


func _fin_intro() -> void:
	if _intro_finie:
		return
	_intro_finie = true
	if is_instance_valid(_calque_intro):
		for enfant in _calque_intro.get_children():
			if enfant is Control and enfant.mouse_filter == Control.MOUSE_FILTER_STOP:
				enfant.queue_free()   # la zone qui capte les clics ne doit pas bloquer le titre
	_montrer_titre()


func _aller_au_village() -> void:
	if _fini:
		return
	_fini = true
	get_tree().change_scene_to_file.call_deferred(NOUVELLE_PARTIE)
