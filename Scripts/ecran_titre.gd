extends CanvasLayer
class_name EcranTitre
# Écran titre : flash blanc -> le village vu du ciel (clip A, joué une fois) -> le titre arrive par-dessus
# -> le village reste vivant en BOUCLE (clip B, sans flash) pendant que le joueur choisit dans le menu.
# Émet `choisi(continuer)` ; c'est Scripts/demarrage.gd qui lance la bonne scène.
# N'importe quelle touche pendant le clip A = passer directement au titre et au menu.

signal choisi(continuer: bool)

const OR := Color(0.98, 0.84, 0.4)
const TOUCHES := ["ABCDEFGHIJ", "KLMNOPQRST", "UVWXYZÉÈÀÇ", "0123456789"]   # clavier virtuel (manette)
const VIDEO_A := "res://Assets/Titre/titre_a.ogv"           # clip A + 2 s du clip B (12 s)
const VIDEO_BOUCLE := "res://Assets/Titre/titre_boucle.ogv"   # boucle sans couture (8 s)
const FOND := "res://Assets/Titre/fond_titre.jpg"             # repli si les vidéos manquent
const LOGO := "res://Assets/Titre/logo_titre.png"
const MUSIQUE := "res://Assets/Musique/titre.ogg"   # musique fournie par l'utilisateur (147 s) ; la fin fond dans le début : on reboucle à LOOP_OFFSET
const LOOP_OFFSET := 4.0
const JINGLE := "res://Assets/Ninja_adventure/Audio/Jingles/Secret2.wav"
const DUREE_A := 12.0      # durée du clip A (la boucle prend le relais à la fin)
const TEMPS_LOGO := 4.2    # seconde du clip A où le titre arrive (le village s'est posé)
const LOGO_TAILLE := Vector2(236, 106)   # en pixels du jeu (400x224)

var _video_a: VideoStreamPlayer
var _video_b: VideoStreamPlayer
var _logo: TextureRect
var _eclat: ColorRect
var _etincelles: CPUParticles2D
var _menu: VBoxContainer
var _confirmation: VBoxContainer
var _bouton_non: Button
var _question: Label
var _profil_a_effacer := 1
var _nommage: VBoxContainer       # saisie du nom d'une nouvelle partie
var _champ_nom: LineEdit
var _fond_nom: ColorRect
var _profil_a_nommer := 1
var _boutons: Array[Button] = []
var _musique: AudioStreamPlayer
var _noir: ColorRect
var _boucle_lancee := false
var _logo_montre := false
var _menu_montre := false
var _parti := false


func _ready() -> void:
	layer = 10

	# Fond noir (derrière les vidéos).
	var noir_fond := ColorRect.new()
	noir_fond.color = Color.BLACK
	noir_fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(noir_fond)

	if ResourceLoader.exists(VIDEO_A) and ResourceLoader.exists(VIDEO_BOUCLE):
		# La boucle est dessous (elle démarre quand le clip A finit), le clip A dessus.
		_video_b = _creer_video(VIDEO_BOUCLE)
		_video_b.loop = true
		_video_b.finished.connect(func() -> void: if _boucle_lancee: _video_b.play())   # sécurité si `loop` n'existe pas
		_video_a = _creer_video(VIDEO_A)
		_video_a.finished.connect(_lancer_boucle)
		_video_a.play()
	else:
		# Sans les vidéos : l'ancienne image fixe, le titre et le menu tout de suite.
		var fond := TextureRect.new()
		fond.texture = load(FOND)
		fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(fond)

	_creer_logo()
	_creer_menu()

	# Éclat blanc-doré au moment où le titre arrive, puis fondu au noir quand on part.
	_eclat = ColorRect.new()
	_eclat.color = Color(1, 0.93, 0.7, 0)
	_eclat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eclat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_eclat)
	_noir = ColorRect.new()
	_noir.color = Color(0, 0, 0, 0)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_noir.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_noir)

	_lancer_musique()
	if _video_a == null:
		_montrer_logo(true)


func _creer_video(chemin: String) -> VideoStreamPlayer:
	var v := VideoStreamPlayer.new()
	v.stream = load(chemin)
	v.expand = true
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(v)
	return v


# Le titre (image) : caché au départ, il arrive en grossissant avec un éclat doré.
func _creer_logo() -> void:
	_logo = TextureRect.new()
	if ResourceLoader.exists(LOGO):
		_logo.texture = load(LOGO)
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.size = LOGO_TAILLE
	_logo.position = Vector2((400 - LOGO_TAILLE.x) / 2.0, 4)
	_logo.pivot_offset = LOGO_TAILLE / 2.0
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.visible = false
	add_child(_logo)
	if _logo.texture == null:
		# Sans l'image du logo : le titre en texte doré.
		var titre := Label.new()
		titre.text = Noms.TITRE_JEU
		titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titre.size = LOGO_TAILLE
		titre.add_theme_font_size_override("font_size", 20)
		titre.add_theme_color_override("font_color", OR)
		titre.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.02))
		titre.add_theme_constant_override("outline_size", 4)
		_logo.add_child(titre)

	# Étincelles dorées qui montent autour du titre (petites, additives).
	_etincelles = CPUParticles2D.new()
	_etincelles.position = _logo.position + LOGO_TAILLE / 2.0
	_etincelles.amount = 22
	_etincelles.lifetime = 3.2
	_etincelles.preprocess = 2.0
	_etincelles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_etincelles.emission_rect_extents = Vector2(LOGO_TAILLE.x * 0.45, LOGO_TAILLE.y * 0.4)
	_etincelles.direction = Vector2(0, -1)
	_etincelles.spread = 25.0
	_etincelles.gravity = Vector2.ZERO
	_etincelles.initial_velocity_min = 3.0
	_etincelles.initial_velocity_max = 9.0
	_etincelles.scale_amount_min = 0.8
	_etincelles.scale_amount_max = 1.6
	var degrade := Gradient.new()
	degrade.set_color(0, Color(1, 0.92, 0.55, 0))
	degrade.add_point(0.25, Color(1, 0.92, 0.55, 0.9))
	degrade.set_color(1, Color(1, 0.8, 0.3, 0))
	_etincelles.color_ramp = degrade
	var materiau := CanvasItemMaterial.new()
	materiau.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_etincelles.material = materiau
	_etincelles.emitting = false
	_etincelles.visible = false
	add_child(_etincelles)


func _creer_menu() -> void:
	# Menu : trois PARTIES (une par joueur). Cliquer une partie la lance (ou en commence une nouvelle si elle est vide) ;
	# la petite croix à droite l'efface (après confirmation).
	_menu = VBoxContainer.new()
	_menu.position = Vector2(60, 136)
	_menu.size = Vector2(280, 72)
	_menu.visible = false
	add_child(_menu)
	_remplir_menu()

	# Confirmation d'effacement.
	_confirmation = VBoxContainer.new()
	_confirmation.position = Vector2(100, 132)
	_confirmation.size = Vector2(200, 80)
	_confirmation.visible = false
	add_child(_confirmation)
	_question = Label.new()
	_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_question.add_theme_color_override("font_color", OR)
	_question.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.02))
	_question.add_theme_constant_override("outline_size", 3)
	_confirmation.add_child(_question)
	_bouton_non = _ajouter_bouton(_confirmation, "Non, garder", _annuler_confirmation)
	_ajouter_bouton(_confirmation, "Oui, effacer", _effacer_profil_demande)

	# Nom d'une nouvelle partie : champ de texte (clavier physique / tactile) + CLAVIER VIRTUEL pour la manette
	# (croix / stick = choisir une touche, A = taper, B = retour, X = effacer, Y = espace, Start = valider).
	_fond_nom = ColorRect.new()
	_fond_nom.color = Color(0.05, 0.04, 0.1, 0.82)
	_fond_nom.position = Vector2(40, 22)
	_fond_nom.size = Vector2(320, 190)
	_fond_nom.visible = false
	add_child(_fond_nom)
	_nommage = VBoxContainer.new()
	_nommage.position = Vector2(50, 28)
	_nommage.size = Vector2(300, 168)
	_nommage.add_theme_constant_override("separation", 3)
	_nommage.visible = false
	add_child(_nommage)
	var invite := Label.new()
	invite.text = "Comment t'appelles-tu ?"
	invite.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	invite.add_theme_color_override("font_color", OR)
	invite.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.02))
	invite.add_theme_constant_override("outline_size", 3)
	_nommage.add_child(invite)
	_champ_nom = LineEdit.new()
	_champ_nom.max_length = Etat.NOM_MAX
	_champ_nom.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_champ_nom.custom_minimum_size = Vector2(120, 22)
	_champ_nom.text_submitted.connect(func(_t: String) -> void: _valider_nom())
	_nommage.add_child(_champ_nom)
	for rangee in TOUCHES:
		var ligne := HBoxContainer.new()
		ligne.alignment = BoxContainer.ALIGNMENT_CENTER
		ligne.add_theme_constant_override("separation", 2)
		_nommage.add_child(ligne)
		for c in rangee:
			var touche := Button.new()
			touche.text = c
			touche.focus_mode = Control.FOCUS_ALL
			touche.custom_minimum_size = Vector2(28, 17)
			touche.add_theme_font_size_override("font_size", 14)
			touche.pressed.connect(_taper.bind(c))
			ligne.add_child(touche)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 3)
	_nommage.add_child(actions)
	for paire in [["Espace (Y)", func() -> void: _taper(" ")], ["Effacer (X)", _effacer_lettre], ["OK (Start)", _valider_nom], ["Retour (B)", _annuler_nommage]]:
		var b := Button.new()
		b.text = paire[0]
		b.custom_minimum_size = Vector2(70, 18)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(paire[1])
		actions.add_child(b)


# (Re)construit les trois lignes « Partie N » avec le résumé de chaque sauvegarde.
func _remplir_menu() -> void:
	for ligne in _menu.get_children():
		_menu.remove_child(ligne)
		ligne.queue_free()
	_boutons.clear()
	for n in range(1, Etat.NB_PROFILS + 1):
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 4)
		_menu.add_child(ligne)
		var b := _ajouter_bouton(ligne, _texte_partie(n), func() -> void: _choisir_partie(n))
		b.custom_minimum_size = Vector2(250, 22)
		if Etat.resume_profil(n)["existe"]:
			var croix := _ajouter_bouton(ligne, "X", func() -> void: _demander_effacement(n))
			croix.custom_minimum_size = Vector2(22, 22)
		else:
			var vide := Control.new()
			vide.custom_minimum_size = Vector2(22, 22)
			ligne.add_child(vide)


func _texte_partie(n: int) -> String:
	var r: Dictionary = Etat.resume_profil(n)
	if not r["existe"]:
		return "Partie %d : nouvelle partie" % n
	var s := "%s : %d/%d insignes" % [r["nom"] if r["nom"] != "" else "Partie %d" % n, r["insignes"], Etat.TOTAL_INSIGNES]
	if r["fin"]:
		s += ", terminée"
	var minutes: int = int(r["temps"]) / 60
	if minutes > 0:
		s += ", %d h %02d" % [minutes / 60, minutes % 60]
	return s


func _choisir_partie(n: int) -> void:
	var existe: bool = Etat.resume_profil(n)["existe"]
	if not existe:   # nouvelle partie : on demande d'abord un nom
		_profil_a_nommer = n
		_menu.visible = false
		_logo.visible = false
		_fond_nom.visible = true
		_nommage.visible = true
		_champ_nom.text = ""
		_champ_nom.placeholder_text = "Ton nom"
		_champ_nom.grab_focus()
		return
	Etat.choisir_profil(n)
	_partir(existe)


func _valider_nom() -> void:
	var nom := _champ_nom.text.strip_edges()
	if nom == "":
		nom = "Joueur %d" % _profil_a_nommer
	Etat.choisir_profil(_profil_a_nommer)
	Etat.nom_joueur = nom
	_nommage.visible = false
	_fond_nom.visible = false
	_partir(false)


# Une touche du clavier virtuel : majuscule en début de mot, minuscule ensuite.
func _taper(c: String) -> void:
	if _champ_nom.text.length() >= Etat.NOM_MAX:
		return
	var t := _champ_nom.text
	var debut := t == "" or t.ends_with(" ") or t.ends_with("-") or t.ends_with("'")
	_champ_nom.text = t + (c.to_upper() if debut else c.to_lower())
	_champ_nom.caret_column = _champ_nom.text.length()


func _effacer_lettre() -> void:
	_champ_nom.text = _champ_nom.text.left(maxi(_champ_nom.text.length() - 1, 0))
	_champ_nom.caret_column = _champ_nom.text.length()


func _annuler_nommage() -> void:
	_fond_nom.visible = false
	_logo.visible = true
	_nommage.visible = false
	_menu.visible = true
	_boutons[0].grab_focus()


func _demander_effacement(n: int) -> void:
	_profil_a_effacer = n
	_question.text = "Effacer la partie %d ?" % n
	_menu.visible = false
	_confirmation.visible = true
	_bouton_non.grab_focus()


func _effacer_profil_demande() -> void:
	Etat.supprimer_profil(_profil_a_effacer)
	_remplir_menu()
	_annuler_confirmation()


func _lancer_musique() -> void:
	var flux = null
	if ResourceLoader.exists(MUSIQUE):
		flux = load(MUSIQUE)
	elif FileAccess.file_exists(MUSIQUE):
		flux = AudioStreamOggVorbis.load_from_file(MUSIQUE)   # pas encore importé par Godot (après un Pull) : on lit le fichier directement
	if flux == null:
		print("[titre] musique introuvable : ", MUSIQUE)
		return
	if flux is AudioStreamOggVorbis:
		flux.loop = true
		flux.loop_offset = LOOP_OFFSET   # (les 4 dernières secondes sont fondues avec les 4 premières : boucle sans coupure)
	_musique = AudioStreamPlayer.new()
	_musique.stream = flux
	_musique.volume_db = -40.0
	if AudioServer.get_bus_index("Musique") != -1:
		_musique.bus = "Musique"
	add_child(_musique)
	_musique.play()
	create_tween().tween_property(_musique, "volume_db", -9.0, 2.0)


func _process(_delta: float) -> void:
	if _video_a == null or _boucle_lancee:
		return
	var t := _video_a.stream_position
	if not _logo_montre and t >= TEMPS_LOGO:
		_montrer_logo(false)
	if t >= DUREE_A - 0.08:
		_lancer_boucle()


# Le clip A est fini : la boucle (même plan, sans flash) prend le relais sans coupure visible.
func _lancer_boucle() -> void:
	if _boucle_lancee or _video_b == null:
		return
	_boucle_lancee = true
	_video_b.play()
	# On garde le clip A (dernière image) un instant par-dessus, le temps que la boucle démarre.
	get_tree().create_timer(0.2).timeout.connect(func() -> void:
		if is_instance_valid(_video_a):
			_video_a.stop()
			_video_a.visible = false)
	_montrer_logo(false)   # au cas où (clip passé / en retard)


# Le titre arrive : zoom + éclat doré + petit tintement ; puis le menu se dévoile.
func _montrer_logo(vite: bool) -> void:
	if _logo_montre:
		return
	_logo_montre = true
	_logo.visible = true
	_etincelles.visible = true
	_etincelles.emitting = true
	if vite:
		_logo.modulate = Color.WHITE
		_logo.scale = Vector2.ONE
		_afficher_menu(0.3)
	else:
		_logo.scale = Vector2(1.45, 1.45)
		_logo.modulate = Color(1.9, 1.7, 1.2, 0.0)
		var t := create_tween().set_parallel(true)
		t.tween_property(_logo, "modulate", Color.WHITE, 1.3)
		t.tween_property(_logo, "scale", Vector2.ONE, 1.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_jouer_jingle()
		_flasher()
		_afficher_menu(1.6)
	# Ensuite le titre respire doucement (brillance et petit flottement).
	var vie := create_tween().set_loops()
	vie.tween_property(_logo, "modulate", Color(1.12, 1.08, 0.95), 1.8).set_trans(Tween.TRANS_SINE).set_delay(1.4)
	vie.tween_property(_logo, "modulate", Color.WHITE, 1.8).set_trans(Tween.TRANS_SINE)
	# (le logo ne flotte plus : il reste à la même place)


func _flasher() -> void:
	_eclat.color = Color(1, 0.93, 0.7, 0.55)
	create_tween().tween_property(_eclat, "color:a", 0.0, 0.7)


func _jouer_jingle() -> void:
	if not ResourceLoader.exists(JINGLE):
		return
	var son := AudioStreamPlayer.new()
	son.stream = load(JINGLE)
	son.volume_db = -10.0
	add_child(son)
	son.play()
	son.finished.connect(son.queue_free)


func _afficher_menu(delai: float) -> void:
	if _menu_montre:
		return
	_menu_montre = true
	_menu.modulate.a = 0.0
	_menu.visible = true
	var t := create_tween()
	t.tween_interval(delai)
	t.tween_property(_menu, "modulate:a", 1.0, 0.6)
	t.tween_callback(func() -> void:
		if not _boutons.is_empty() and not _confirmation.visible:
			_boutons[0].grab_focus())


# N'importe quelle touche / clic pendant le clip A : on saute au titre et au menu.
func _input(evenement: InputEvent) -> void:
	if _nommage != null and _nommage.visible:   # raccourcis de la manette pendant la saisie du nom
		if evenement is InputEventJoypadButton and evenement.pressed:
			match evenement.button_index:
				JOY_BUTTON_X: _effacer_lettre()
				JOY_BUTTON_Y: _taper(" ")
				JOY_BUTTON_START: _valider_nom()
				JOY_BUTTON_B: _annuler_nommage()
			get_viewport().set_input_as_handled()
		elif evenement.is_action_pressed("ui_cancel") and not (evenement is InputEventJoypadButton):
			_annuler_nommage()
			get_viewport().set_input_as_handled()
		return
	if _menu_montre or _parti:
		return
	var appui := false
	if evenement is InputEventKey and evenement.pressed and not evenement.echo:
		appui = true
	elif evenement is InputEventMouseButton and evenement.pressed:
		appui = true
	elif evenement is InputEventJoypadButton and evenement.pressed:
		appui = true
	elif evenement is InputEventScreenTouch and evenement.pressed:
		appui = true
	if not appui:
		return
	get_viewport().set_input_as_handled()
	_lancer_boucle()
	_montrer_logo(true)


func _annuler_confirmation() -> void:
	_confirmation.visible = false
	_menu.visible = true
	_boutons[0].grab_focus()


# Le joueur a choisi : la musique s'éteint, fondu au noir, puis le jeu démarre.
func _partir(continuer: bool) -> void:
	if _parti:
		return
	_parti = true
	var t := create_tween().set_parallel(true)
	t.tween_property(_noir, "color:a", 1.0, 0.7)
	if _musique != null:
		t.tween_property(_musique, "volume_db", -50.0, 0.7)
	t.finished.connect(func() -> void: choisi.emit(continuer))


func _ajouter_bouton(parent: Node, texte: String, action: Callable) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.custom_minimum_size = Vector2(120, 22)
	bouton.pressed.connect(action)
	parent.add_child(bouton)
	_boutons.append(bouton)
	return bouton
