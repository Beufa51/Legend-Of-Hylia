class_name Serment
extends Node
# Scène de l'ADOUBEMENT : le serment sur le bouclier royal (lancée par le capitaine, pose « serment »).
# Le héros est conduit dans la caserne : gardes en rang, bouclier royal sur son socle, serment dit phrase par phrase,
# le bouclier s'illumine, le héros reçoit l'armure dorée ; puis, si des images existent dans Assets/Fin/ (fin_1.jpg...),
# l'épilogue défile (images faites avec Gemini) ; enfin retour devant la caserne.

const SALLE := "InterieurCaserne"
const CAPITAINE := "Capitaine Aubrac"
const EPILOGUE := [   # [image, légende] : les images sont à déposer dans Assets/Fin/
	["fin_1", "Le village a fêté son nouveau garde jusqu'au petit matin."],
	["fin_2", "Maman écrivit une longue lettre, et la confia au vent du sud."],
	["fin_3", "Au lever du jour, le héros regarda la route qui menait à Cocorico."],
	["fin_4", "Là-bas, un garde reconnut l'écriture de sa femme... et sourit."],
	["fin_5", "Le coq chante à l'aube, et chaque matin le royaume lui répond."]]

var monde
var _salle: Node2D
var _bouclier: Node2D
var _lueur: Sprite2D
var _gardes: Array = []
var _en_cours := false


func _ready() -> void:
	monde = get_parent()
	Etat.serment_demande.connect(func(): if not _en_cours: _jouer())


func _jouer() -> void:
	_en_cours = true
	await monde._ramener(SALLE, Vector2i(12, 11), "")
	monde.en_transition = true
	monde.joueur.set_physics_process(false)
	monde.joueur.sprite.play("repos_haut")
	for e in monde.get_children():
		if e is Ecran and e.name == SALLE:
			_salle = e
	_preparer()
	await get_tree().create_timer(0.8).timeout
	await _dire(CAPITAINE, ["Voici le bouclier royal, recrue. Il a protégé trois générations de rois.",
		"Celui qui le touche jure de le protéger à son tour, lui et tous ceux qui vivent derrière lui.",
		"Avance. Pose la main sur le bouclier."])
	await _marcher(Vector2(12 * 16 + 8, 8 * 16 + 13))
	await _dire(CAPITAINE, ["Répète après moi."])
	await _dire("Toi", ["Je jure de protéger la famille royale et le royaume.",
		"Je jure de n'élever mon épée que pour défendre, jamais pour dominer.",
		"Je jure de comprendre avant de frapper, et de servir avant de commander."])
	await _illuminer()
	await _dire(CAPITAINE, ["Par le coq qui chante à l'aube, je te fais GARDE DU ROYAUME.",
		"Prends cette armure dorée : c'est celle des gardes du roi.",
		"La lance, en revanche, est l'arme des gardes de Cocorico. Tu la mériteras là-bas, auprès de ton père, pas avant.",
		"Bienvenue dans la Garde."])
	await _acclamer()
	Etat.noter("serment_fait")
	await _epilogue()
	monde.en_transition = false
	_en_cours = false
	monde.joueur.set_physics_process(true)
	await monde._ramener("@village:VillageEst", Vector2i(19, 7), "Garde du royaume ! La route du sud t'attend, le jour où tu voudras partir.")


# --- Décor et personnages -----------------------------------------------------------------------
func _pos(x: int, y: int) -> Vector2:
	return Vector2(x * 16 + 8, y * 16 + 13)


func _preparer() -> void:
	# socle de pierre + bouclier rouge au coq doré, contre le mur du fond
	_bouclier = Node2D.new()
	_bouclier.position = Vector2(12 * 16 + 8, 6 * 16)
	_salle.add_child(_bouclier)
	var socle := Polygon2D.new()
	socle.polygon = PackedVector2Array([Vector2(-12, 12), Vector2(12, 12), Vector2(9, 2), Vector2(-9, 2)])
	socle.color = Color(0.45, 0.46, 0.52)
	_bouclier.add_child(socle)
	var bord := Polygon2D.new()
	bord.polygon = PackedVector2Array([Vector2(-12, -22), Vector2(12, -22), Vector2(12, -4), Vector2(0, 4), Vector2(-12, -4)])
	bord.color = Color(0.93, 0.76, 0.28)
	_bouclier.add_child(bord)
	var fond := Polygon2D.new()
	fond.polygon = PackedVector2Array([Vector2(-10, -20), Vector2(10, -20), Vector2(10, -5), Vector2(0, 1.5), Vector2(-10, -5)])
	fond.color = Color(0.66, 0.12, 0.16)
	_bouclier.add_child(fond)
	var tex = monde._texture("res://Assets/Gemini/embleme/coq_rouge.png")
	if tex != null:
		var coq := Sprite2D.new()
		coq.texture = tex
		coq.modulate = Color(1.0, 0.88, 0.45)
		coq.scale = Vector2(14.0 / tex.get_width(), 14.0 / tex.get_width())
		coq.position = Vector2(0, -11)
		_bouclier.add_child(coq)
	_lueur = Sprite2D.new()
	_lueur.texture = _halo()
	_lueur.material = CanvasItemMaterial.new()
	_lueur.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lueur.modulate = Color(1.0, 0.85, 0.4, 0.0)
	_lueur.position = Vector2(0, -11)
	_bouclier.add_child(_lueur)
	# capitaine à droite du bouclier, gardes en rang de chaque côté
	_creer_pnj("KnightGold", "Capitaine", 14, 7, "gauche")
	for x in [8, 9, 15, 16]:
		var g := _creer_pnj("Villager3", "Garde", x, 9 if x in [8, 16] else 10, "bas")
		_gardes.append(g)


func _halo() -> Texture2D:
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 96
	g.height = 96
	var d := Gradient.new()
	d.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	g.gradient = d
	return g


func _creer_pnj(perso: String, nom: String, x: int, y: int, direction: String) -> Pnj:
	var p := Pnj.new()
	p.position = _pos(x, y)
	_salle.add_child(p)
	p.fixe = true
	p.initialiser(perso, nom, [{"condition": "", "texte": PackedStringArray([""]), "pose": ""}], direction, _salle.grille)
	return p


# --- Séquences -----------------------------------------------------------------------------------
func _dire(nom: String, lignes: Array) -> void:
	Etat.dialogue_demande.emit(nom, PackedStringArray(lignes))
	await Etat.dialogue_fini
	await get_tree().create_timer(0.15).timeout


func _marcher(cible_locale: Vector2) -> void:
	var j = monde.joueur
	var but: Vector2 = _salle.position + cible_locale
	j.sprite.play("marche_haut")
	var t := create_tween()
	t.tween_property(j, "position", but, 0.9)
	await t.finished
	j.sprite.play("repos_haut")


func _illuminer() -> void:
	monde._jouer_son("res://Assets/Ninja_adventure/Audio/Sounds/Magic & Skill/Magic1.wav", -4.0)
	var t := create_tween()
	t.tween_property(_lueur, "modulate:a", 0.9, 1.2)
	t.parallel().tween_property(_lueur, "scale", Vector2(1.8, 1.8), 1.2)
	await t.finished
	Etat.secousse.emit()
	Etat.poser("armure_doree")   # le héros change de tenue en direct (player.gd)
	var flash := create_tween()
	flash.tween_property(_lueur, "scale", Vector2(3.2, 3.2), 0.5)
	flash.parallel().tween_property(_lueur, "modulate:a", 0.0, 0.8)
	await flash.finished
	var etincelles := CPUParticles2D.new()
	etincelles.position = Vector2(0, -11)
	etincelles.amount = 40
	etincelles.one_shot = true
	etincelles.explosiveness = 0.9
	etincelles.lifetime = 1.4
	etincelles.initial_velocity_min = 30.0
	etincelles.initial_velocity_max = 70.0
	etincelles.spread = 180.0
	etincelles.gravity = Vector2(0, 25)
	etincelles.scale_amount_min = 1.0
	etincelles.scale_amount_max = 2.0
	etincelles.color = Color(1.0, 0.88, 0.4)
	_bouclier.add_child(etincelles)
	etincelles.emitting = true
	await get_tree().create_timer(1.2).timeout


func _acclamer() -> void:
	monde._jouer_son("res://Assets/Ninja_adventure/Audio/Sounds/Bonus/Coin.wav", -4.0)
	for g in _gardes:
		var t := create_tween().set_loops(3)
		t.tween_property(g, "position:y", g.position.y - 5.0, 0.14)
		t.tween_property(g, "position:y", g.position.y, 0.14)
	await get_tree().create_timer(1.6).timeout


# --- Épilogue : images Gemini dans Assets/Fin/ (sautées si absentes) -----------------------------
func _epilogue() -> void:
	var images: Array = []
	for e in EPILOGUE:
		var chemin := "res://Assets/Fin/%s.jpg" % e[0]
		var tex = monde._texture(chemin) if FileAccess.file_exists(chemin) else null
		if tex != null:
			images.append([tex, e[1]])
	if images.is_empty():
		return
	var calque := CanvasLayer.new()
	calque.layer = 8
	monde.add_child(calque)
	var fond := ColorRect.new()
	fond.color = Color.BLACK
	fond.size = Vector2(400, 224)
	calque.add_child(fond)
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.size = Vector2(400, 224)
	image.pivot_offset = Vector2(200, 112)
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	image.modulate.a = 0.0
	calque.add_child(image)
	var legende := Label.new()
	legende.size = Vector2(380, 40)
	legende.position = Vector2(10, 184)
	legende.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legende.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	legende.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legende.add_theme_font_size_override("font_size", 10)
	legende.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	legende.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	legende.add_theme_constant_override("outline_size", 4)
	legende.modulate.a = 0.0
	calque.add_child(legende)
	for i in images.size():
		image.texture = images[i][0]
		legende.text = images[i][1]
		image.scale = Vector2(1.0, 1.0)
		var t := create_tween()
		t.tween_property(image, "modulate:a", 1.0, 1.0)
		t.parallel().tween_property(legende, "modulate:a", 1.0, 1.4)
		t.parallel().tween_property(image, "scale", Vector2(1.08, 1.08), 6.0)
		t.parallel().tween_property(image, "modulate:a", 0.0, 1.0).set_delay(5.0)
		t.parallel().tween_property(legende, "modulate:a", 0.0, 0.8).set_delay(5.2)
		var passer := false
		var chrono := get_tree().create_timer(6.0)
		while chrono.time_left > 0.0 and not passer:
			await get_tree().process_frame
			passer = Input.is_action_just_pressed("attack") and chrono.time_left < 5.0
		t.kill()
		image.modulate.a = 0.0
		legende.modulate.a = 0.0
	var titre := Label.new()
	titre.text = Noms.TITRE_JEU + "\n\nFIN"
	titre.size = Vector2(400, 224)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 14)
	titre.add_theme_color_override("font_color", Color(0.98, 0.86, 0.45))
	titre.modulate.a = 0.0
	calque.add_child(titre)
	var tt := create_tween()
	tt.tween_property(titre, "modulate:a", 1.0, 1.2)
	tt.tween_interval(3.0)
	await tt.finished
	calque.queue_free()
