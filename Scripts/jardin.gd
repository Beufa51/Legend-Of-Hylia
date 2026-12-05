extends Node2D
class_name Jardin
# Le JARDIN de la propriété (façon Stardew Valley, en plus simple) : des parcelles de 16 x 16 px.
#  - un coup d'épée sur une parcelle d'herbe la LABOURE ;
#  - un coup d'épée sur une parcelle labourée PLANTE une graine (achetée chez Romane et Valentine) ; plusieurs sortes = petit menu ;
#  - la plante POUSSE en temps réel (même quand le jeu est fermé : on retient l'heure de la plantation) ;
#  - un coup d'épée sur une plante mûre la RÉCOLTE : des rubis jaillissent (et parfois une graine de plus).
# État sauvegardé dans Etat.jardin ("x,y" -> { etat, graine, t }) et Etat.graines (graines possédées).

const CULTURES := {
	"navet":      {"nom": "Navet",      "prix": 5,  "duree": 90.0,  "gain": 8, "couleur": Color(0.88, 0.7, 0.95)},
	"carotte":    {"nom": "Carotte",    "prix": 8,  "duree": 150.0, "gain": 14, "couleur": Color(0.95, 0.55, 0.15)},
	"tournesol":  {"nom": "Tournesol",  "prix": 12, "duree": 240.0, "gain": 26, "couleur": Color(1.0, 0.85, 0.15)},
	"citrouille": {"nom": "Citrouille", "prix": 25, "duree": 420.0, "gain": 60, "couleur": Color(0.95, 0.5, 0.1)},
	"rose":       {"nom": "Rose",       "prix": 12, "duree": 150.0, "gain": 0, "fleur": true, "stades": 5, "couleur": Color(0.85, 0.12, 0.2)},
	"tulipe":     {"nom": "Tulipe",     "prix": 8,  "duree": 90.0,  "gain": 0, "fleur": true, "stades": 5, "couleur": Color(1.0, 0.8, 0.15)},
	"marguerite": {"nom": "Marguerite", "prix": 6,  "duree": 100.0, "gain": 0, "fleur": true, "stades": 5, "couleur": Color(0.97, 0.97, 0.9)},
	"lavande":    {"nom": "Lavande",    "prix": 10, "duree": 130.0, "gain": 0, "fleur": true, "stades": 5, "couleur": Color(0.62, 0.45, 0.88)},
	"pivoine":    {"nom": "Pivoine",    "prix": 16, "duree": 210.0, "gain": 0, "fleur": true, "stades": 5, "couleur": Color(0.95, 0.4, 0.6)},
	"bleuet":     {"nom": "Bleuet",     "prix": 8,  "duree": 110.0, "gain": 0, "fleur": true, "stades": 5, "couleur": Color(0.3, 0.42, 0.92)},
}
# « gain » = le prix auquel Romane et Valentine rachètent un légume du sac. ARROSAGE : un coup d'épée sur une plante qui pousse l'arrose
# (elle gagne BONUS_ARROSAGE de sa durée, la terre reste humide DUREE_HUMIDE s, 4 arrosages au plus par plante).
const BONUS_ARROSAGE := 0.15
const DUREE_HUMIDE := 45.0
const ARROSAGES_MAX := 4
const ORDRE := ["navet", "carotte", "tournesol", "citrouille"]
# Les FLEURS DE DÉCOR sont dans CULTURES (clé « fleur ») (planche `fleurs_hd`, 5 stades) : elles ne rapportent rien, mais restent fleuries pour embellir le jardin ;
# cueillies, elles donnent un bouquet (décor « vase_fleurs ») dans la malle de la maison.
const ORDRE_FLEURS := ["marguerite", "tulipe", "bleuet", "lavande", "rose", "pivoine"]


static func est_fleur(id: String) -> bool:
	return bool(CULTURES.get(id, {}).get("fleur", false))


# Nombre d'images de croissance (4 pour un légume, 5 pour une fleur).
static func stades(id: String) -> int:
	return int(CULTURES.get(id, {}).get("stades", 4))


static func maintenant() -> float:
	return Time.get_unix_time_from_system()


# Les parcelles d'une zone ("x y largeur hauteur" en cases) dans l'écran `ecran`.
static func creer(ecran: Node, zone: Rect2i) -> Jardin:
	var j := Jardin.new()
	ecran.add_child(j)
	for y in zone.size.y:
		for x in zone.size.x:
			var p := Parcelle.new()
			p.case = Vector2i(zone.position.x + x, zone.position.y + y)
			p.position = Vector2(p.case * Ecran.TUILE)
			j.add_child(p)
	return j


# Nombre de graines possédées, tous types confondus.
static func total_graines() -> int:
	var n := 0
	for id in Etat.graines:
		n += int(Etat.graines[id])
	return n


# Combien de parcelles sont mûres ?
func nombre_mures() -> int:
	var n := 0
	for p in get_children():
		if p is Parcelle and p.mure():
			n += 1
	return n


class Parcelle extends StaticBody2D:
	const SON_BECHE := "res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Hit2.wav"
	const SON_EAU := "res://Assets/Ninja_adventure/Audio/Sounds/Elemental/Bubble.wav"
	const SON_RECOLTE := "res://Assets/Ninja_adventure/Audio/Sounds/Bonus/Coin.wav"
	const HD_JARDIN := "res://Assets/HD/jardin_%s.png"   # images Gemini (Outils/traiter_hd2.py) : la terre 48x48 et 4 stades par plante (toile 80x96)
	var case := Vector2i.ZERO
	var _attente := 0.0
	var _rafraichir := 0.0
	var _sol: Sprite2D
	var _plante: Sprite2D
	var _eclat: Node2D
	var _petales: CPUParticles2D
	var _cle_image := ""
	var _images_ok := false

	func cle() -> String:
		return "%d,%d" % [case.x, case.y]

	func donnees() -> Variant:
		return Etat.jardin.get(cle())

	func _ready() -> void:
		collision_layer = 2   # comme l'herbe haute : on marche dessus, la lance la touche
		collision_mask = 0
		var forme := RectangleShape2D.new()
		forme.size = Vector2(12, 12)
		var c := CollisionShape2D.new()
		c.shape = forme
		c.position = Vector2(8, 8)
		add_child(c)
		_images_ok = Ecran.existe(HD_JARDIN % "terre")
		if _images_ok:   # terre et plante = deux Sprite2D (le dessin direct de textures en _draw affichait du blanc sur certains PC)
			_sol = _faire_sprite(Vector2(0, 0))
			_plante = _faire_sprite(Vector2(-16.0 / Ecran.FACTEUR_HD, -16.0))   # la toile de la plante (80x96) dépasse de la terre (48x48)
			_eclat = Jardin.Eclat.new()
			_eclat.visible = false
			add_child(_eclat)

	func _faire_sprite(pos: Vector2) -> Sprite2D:
		var sp := Sprite2D.new()
		sp.centered = false
		sp.position = pos
		sp.scale = Vector2.ONE / Ecran.FACTEUR_HD
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		Ecran.pixeliser(sp)
		add_child(sp)
		return sp

	# Choisit les images selon l'état de la parcelle (changées seulement quand elles changent).
	func _maj_images() -> void:
		var d = donnees()
		var cle := "vide"
		if d != null:
			cle = "terre"
			if d["etat"] == "plantee" and Jardin.CULTURES.has(d["graine"]):
				var pr := progres()
				var n := Jardin.stades(d["graine"])
				cle = "%s_%d" % [d["graine"], n - 1 if pr >= 1.0 else int(pr * float(n - 1))]
		if cle == _cle_image:
			return
		_cle_image = cle
		_sol.visible = cle != "vide"
		if _sol.visible and _sol.texture == null:
			_sol.texture = Ecran.charger_brut(HD_JARDIN % "terre")
		_plante.visible = cle != "vide" and cle != "terre"
		if _plante.visible:
			_plante.texture = Ecran.charger_brut(HD_JARDIN % cle)
		var mure_ici := mure()
		var fleur := d != null and Jardin.est_fleur(str(d["graine"]))
		_eclat.visible = mure_ici and not fleur           # un légume mûr scintille ; une fleur épanouie lâche des pétales
		_petales_visibles(mure_ici and fleur)

	# 0..1 : avancement de la pousse (1 = mûre) ; -1 si rien n'est planté.
	func progres() -> float:
		var d = donnees()
		if d == null or d["etat"] != "plantee" or not Jardin.CULTURES.has(d["graine"]):
			return -1.0
		return clampf((Jardin.maintenant() - float(d["t"])) / float(Jardin.CULTURES[d["graine"]]["duree"]), 0.0, 1.0)

	func mure() -> bool:
		return progres() >= 1.0

	func _process(delta: float) -> void:
		_attente = maxf(_attente - delta, 0.0)
		_rafraichir -= delta
		if _rafraichir <= 0.0 and get_parent().get_parent().grille == Etat.salle_courante:   # (on n'anime que l'écran visible)
			_rafraichir = 0.12
			if _images_ok:
				_maj_images()
				_sol.modulate = Color(0.68, 0.6, 0.58) if humide() else Color.WHITE   # terre arrosée : plus sombre
			queue_redraw()

	func frapper() -> void:
		if _attente > 0.0:
			return
		_attente = 0.6
		if not Etat.est(Decors.DRAPEAU_MAISON):
			_attente = 2.0
			Etat.annoncer("Ce jardin n'est pas à toi... pas encore.")
			return
		var d = donnees()
		if d == null:
			_labourer()
		elif d["etat"] == "labouree":
			_menu_terre()
		elif mure():
			if Jardin.est_fleur(d["graine"]):
				_menu_fleur(d["graine"])
			else:
				_recolter_zone()
		elif humide() or int(d.get("arr", 0)) >= Jardin.ARROSAGES_MAX:
			var reste := int((1.0 - progres()) * float(Jardin.CULTURES[d["graine"]]["duree"]))
			_attente = 2.0
			var verbe := "elle s'épanouit" if Jardin.est_fleur(d["graine"]) else "ça pousse"
			Etat.annoncer("%s : %s... encore %s." % [Jardin.CULTURES[d["graine"]]["nom"], verbe, _duree(reste)])
		else:
			_arroser()

	# La terre est-elle encore humide (arrosée il y a moins de DUREE_HUMIDE secondes) ?
	func humide() -> bool:
		var d = donnees()
		return d != null and float(d.get("eau", 0.0)) > 0.0 and Jardin.maintenant() - float(d["eau"]) < Jardin.DUREE_HUMIDE

	func _arroser() -> void:
		var d = donnees()
		d["t"] = float(d["t"]) - float(Jardin.CULTURES[d["graine"]]["duree"]) * Jardin.BONUS_ARROSAGE   # la plante a de l'avance
		d["eau"] = Jardin.maintenant()
		d["arr"] = int(d.get("arr", 0)) + 1
		Etat.sauver()
		_son(SON_EAU, -8.0, 1.0)
		_poussiere(Color(0.45, 0.7, 1.0))
		queue_redraw()

	# Les légumes mûrs de la parcelle ET des 8 voisines sont cueillis d'un seul coup d'épée.
	func _recolter_zone() -> void:
		var lot: Array = []
		for p in get_parent().get_children():
			if p is Parcelle and absi(p.case.x - case.x) <= 1 and absi(p.case.y - case.y) <= 1 and p.mure():
				var d = p.donnees()
				if d != null and not Jardin.est_fleur(d["graine"]):
					lot.append(p)
		var noms := {}
		var graines_gagnees := 0
		for p in lot:
			var id: String = p.donnees()["graine"]
			noms[id] = int(noms.get(id, 0)) + 1
			if p._recolter(id):
				graines_gagnees += 1
		var morceaux := PackedStringArray()
		for id in noms:
			morceaux.append("%d %s" % [noms[id], String(Jardin.CULTURES[id]["nom"]).to_lower()])
		var texte := "Dans le sac : " + ", ".join(morceaux) + "."
		if graines_gagnees > 0:
			texte += " Et %d graine%s de plus !" % [graines_gagnees, "s" if graines_gagnees > 1 else ""]
		Etat.annoncer(texte)

	func _duree(s: int) -> String:
		return "%d min %02d s" % [s / 60, s % 60] if s >= 60 else "%d s" % maxi(s, 1)

	# Labour : la parcelle et ses deux voisines de la même rangée (si c'est encore de l'herbe).
	func _labourer() -> void:
		for p in get_parent().get_children():
			if p is Parcelle and p.case.y == case.y and absi(p.case.x - case.x) <= 1 and p.donnees() == null:
				Etat.jardin[p.cle()] = {"etat": "labouree", "graine": "", "t": 0.0}
				p._poussiere(Color(0.5, 0.36, 0.2))
				p.queue_redraw()
		Etat.sauver()
		_son(SON_BECHE, -6.0, 0.8)

	# Coup de lance sur une terre labourée : un MENU (plus jamais de graine plantée par accident).
	func _menu_terre() -> void:
		var possedees: Array = []
		for id in Jardin.ORDRE + Jardin.ORDRE_FLEURS:
			if int(Etat.graines.get(id, 0)) > 0:
				possedees.append(id)
		var entrees: Array = []
		for id in possedees:
			var suite := "  (fleur)" if Jardin.est_fleur(id) else ""
			entrees.append({"texte": "Planter : %s   x%d%s" % [Jardin.CULTURES[id]["nom"], int(Etat.graines[id]), suite], "couleur": Jardin.CULTURES[id]["couleur"]})
		entrees.append({"texte": "Remettre en herbe"})
		entrees.append({"texte": "Laisser comme ça"})
		var titre := "Que faire de cette terre ?" if not possedees.is_empty() else "Plus de graines (Romane et Valentine en vendent)"
		var menu := MenuListe.ouvrir(get_tree().current_scene, titre, entrees)
		menu.ferme.connect(func(): _attente = 0.8)
		menu.choisi.connect(func(i):
			_attente = 0.8
			if i < possedees.size():
				_semer(possedees[i])
			elif i == possedees.size():
				_defricher())

	func _defricher() -> void:
		Etat.jardin.erase(cle())
		Etat.sauver()
		_son(SON_BECHE, -8.0, 0.7)
		_poussiere(Color(0.4, 0.62, 0.28))
		queue_redraw()

	# Coup de lance sur une fleur épanouie : la cueillir pour la maison, l'arracher, ou la laisser.
	func _menu_fleur(id: String) -> void:
		var nom := String(Jardin.CULTURES[id]["nom"]).to_lower()
		var entrees := [{"texte": "Cueillir un bouquet pour la maison", "couleur": Jardin.CULTURES[id]["couleur"]}, {"texte": "Arracher la fleur"}, {"texte": "Laisser fleurie"}]
		var menu := MenuListe.ouvrir(get_tree().current_scene, "Une belle %s !" % nom, entrees)
		menu.ferme.connect(func(): _attente = 0.8)
		menu.choisi.connect(func(i):
			_attente = 0.8
			if i == 0:
				_cueillir(id)
			elif i == 1:
				_defricher())

	func _cueillir(id: String) -> void:
		if Decors.nombre("vase_fleurs") >= Decors.MAX_BOUQUETS:
			Etat.annoncer("Ta maison est déjà pleine de bouquets ! Laisse-la fleurie, ou arrache-la.")
			return
		Etat.decors.append({"id": "vase_fleurs", "x": -1, "y": -1})
		Etat.jardin[cle()] = {"etat": "labouree", "graine": "", "t": 0.0}
		Etat.sauver()
		_son(SON_RECOLTE, -8.0, 1.3)
		_poussiere(Jardin.CULTURES[id]["couleur"])
		Etat.annoncer("Un bouquet de %s t'attend dans la malle de ta maison !" % String(Jardin.CULTURES[id]["nom"]).to_lower())
		queue_redraw()

	# Pétales qui tombent doucement d'une fleur épanouie (créés à la demande, un seul émetteur par parcelle).
	func _petales_visibles(actif: bool) -> void:
		if not actif:
			if _petales != null:
				_petales.emitting = false
			return
		if _petales == null:
			_petales = CPUParticles2D.new()
			_petales.position = Vector2(8, -2)
			_petales.amount = 3
			_petales.lifetime = 3.2
			_petales.direction = Vector2(0.4, 1)
			_petales.spread = 35.0
			_petales.initial_velocity_min = 3.0
			_petales.initial_velocity_max = 8.0
			_petales.gravity = Vector2(2, 5)
			_petales.scale_amount_min = 0.8
			_petales.scale_amount_max = 1.4
			_petales.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			_petales.emission_rect_extents = Vector2(5, 2)
			var d = donnees()
			_petales.color = Jardin.CULTURES[d["graine"]]["couleur"] if d != null and Jardin.CULTURES.has(d["graine"]) else Color.WHITE
			add_child(_petales)
		_petales.emitting = true

	func _semer(id: String) -> void:
		if int(Etat.graines.get(id, 0)) <= 0:
			return
		Etat.graines[id] = int(Etat.graines[id]) - 1
		if int(Etat.graines[id]) <= 0:
			Etat.graines.erase(id)
		Etat.jardin[cle()] = {"etat": "plantee", "graine": id, "t": Jardin.maintenant()}
		if _petales != null:
			_petales.queue_free()
			_petales = null
		Etat.sauver()
		_son(SON_BECHE, -10.0, 1.3)
		_poussiere(Color(0.45, 0.3, 0.16))
		queue_redraw()

	# Cueille UN légume : il part dans le SAC (à vendre chez Romane et Valentine, ou à livrer pour une commande). Renvoie vrai si une graine est regagnée.
	func _recolter(id: String) -> bool:
		Etat.ajouter_recolte(id, 1)
		var graine := randf() < 0.25
		if graine:
			Etat.graines[id] = int(Etat.graines.get(id, 0)) + 1
		Etat.jardin[cle()] = {"etat": "labouree", "graine": "", "t": 0.0}
		Etat.sauver()
		_son(SON_RECOLTE, -6.0, 1.0)
		_poussiere(Jardin.CULTURES[id]["couleur"])
		_envoler_legume(id)
		queue_redraw()
		return graine

	# Le légume s'élève au-dessus de la parcelle puis disparaît dans le sac.
	func _envoler_legume(id: String) -> void:
		if not _images_ok:
			return
		var tex := Ecran.charger_brut(HD_JARDIN % ("%s_%d" % [id, Jardin.stades(id) - 1]))
		if tex == null:
			return
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.scale = Vector2.ONE / Ecran.FACTEUR_HD
		sp.position = Vector2(-16.0 / Ecran.FACTEUR_HD, -16.0)
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		Ecran.pixeliser(sp)
		sp.z_index = 3
		add_child(sp)
		var t := sp.create_tween().set_parallel(true)
		t.tween_property(sp, "position:y", sp.position.y - 22.0, 0.7).set_ease(Tween.EASE_OUT)
		t.tween_property(sp, "modulate:a", 0.0, 0.7).set_delay(0.25)
		t.chain().tween_callback(sp.queue_free)

	func _son(chemin: String, db: float, hauteur: float) -> void:
		var flux = load(chemin)
		if flux == null:
			return
		var l := AudioStreamPlayer.new()
		l.stream = flux
		l.volume_db = db
		l.pitch_scale = hauteur
		add_child(l)
		l.finished.connect(l.queue_free)
		l.play()

	func _poussiere(couleur: Color) -> void:
		var p := CPUParticles2D.new()
		p.position = Vector2(8, 10)
		p.one_shot = true
		p.emitting = true
		p.amount = 10
		p.lifetime = 0.5
		p.explosiveness = 1.0
		p.direction = Vector2(0, -1)
		p.spread = 60.0
		p.initial_velocity_min = 18.0
		p.initial_velocity_max = 36.0
		p.gravity = Vector2(0, 80)
		p.scale_amount_min = 1.0
		p.scale_amount_max = 1.8
		p.color = couleur
		add_child(p)
		get_tree().create_timer(1.0).timeout.connect(p.queue_free)

	# --- Dessin (rectangles et polygones : pas de texture, ça marche partout) ---
	func _ellipse(c: Vector2, rx: float, ry: float, couleur: Color) -> void:
		var pts := PackedVector2Array()
		for k in 14:
			var a := TAU * k / 14.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, couleur)

	func _draw() -> void:
		var d = donnees()
		if _images_ok:   # (la terre et la plante sont des sprites ; l'herbe à labourer garde son petit carré clair)
			if d == null:
				draw_rect(Rect2(1, 1, 14, 14), Color(0.8, 0.92, 0.45, 0.22))
				draw_rect(Rect2(1, 1, 14, 14), Color(0.95, 1.0, 0.6, 0.35), false, 1.0)
			return
		if d == null:   # une parcelle d'herbe : un petit carré clair pour qu'on voie où l'on peut labourer
			draw_rect(Rect2(1, 1, 14, 14), Color(0.8, 0.92, 0.45, 0.22))
			draw_rect(Rect2(1, 1, 14, 14), Color(0.95, 1.0, 0.6, 0.35), false, 1.0)
			return
		draw_rect(Rect2(0, 0, 16, 16), Color(0.38, 0.25, 0.14))
		draw_rect(Rect2(0, 0, 16, 1), Color(0.5, 0.35, 0.2))
		for y in [4, 8, 12]:
			draw_line(Vector2(1, y), Vector2(15, y), Color(0.27, 0.17, 0.09), 1.0)
			draw_line(Vector2(1, y - 1), Vector2(15, y - 1), Color(0.47, 0.32, 0.18), 1.0)
		if d["etat"] != "plantee" or not Jardin.CULTURES.has(d["graine"]):
			return
		var pr := progres()
		var stade := 3 if pr >= 1.0 else int(pr * 3.0)   # 0 graine, 1 pousse, 2 grande, 3 mûre
		var t := Time.get_ticks_msec() / 1000.0
		var balancement := sin(t * 2.0 + float(case.x + case.y)) * 0.9
		var vert := Color(0.3, 0.7, 0.25)
		var vert_clair := Color(0.5, 0.85, 0.35)
		match stade:
			0:
				_ellipse(Vector2(8, 11), 2.2, 1.5, Color(0.3, 0.2, 0.1))
				draw_circle(Vector2(8, 10), 1.2, vert_clair)
			1:
				draw_line(Vector2(8, 13), Vector2(8 + balancement * 0.5, 9), vert, 1.5)
				_ellipse(Vector2(6.2 + balancement * 0.3, 9), 2.2, 1.2, vert_clair)
				_ellipse(Vector2(9.8 + balancement * 0.3, 9), 2.2, 1.2, vert_clair)
			2:
				draw_line(Vector2(8, 13), Vector2(8 + balancement, 6), vert, 1.6)
				_ellipse(Vector2(5.5 + balancement, 7), 3.0, 1.5, vert)
				_ellipse(Vector2(10.5 + balancement, 7), 3.0, 1.5, vert)
				_ellipse(Vector2(8 + balancement, 4.5), 2.0, 2.2, vert_clair)
			3:
				var c: Color = Jardin.CULTURES[d["graine"]]["couleur"]
				match d["graine"]:
					"navet":
						_ellipse(Vector2(8, 11.5), 3.6, 3.2, c)
						draw_line(Vector2(8, 8), Vector2(8 + balancement, 3), vert, 1.4)
						_ellipse(Vector2(5.5 + balancement, 4.5), 2.6, 1.3, vert_clair)
						_ellipse(Vector2(10.5 + balancement, 4.5), 2.6, 1.3, vert_clair)
					"carotte":
						draw_colored_polygon(PackedVector2Array([Vector2(5, 9), Vector2(11, 9), Vector2(8, 14.5)]), c)
						_ellipse(Vector2(6 + balancement, 6.5), 2.0, 2.8, vert)
						_ellipse(Vector2(10 + balancement, 6.5), 2.0, 2.8, vert)
						_ellipse(Vector2(8 + balancement, 5.5), 1.8, 3.2, vert_clair)
					"tournesol":
						draw_line(Vector2(8, 14), Vector2(8 + balancement, 4), vert, 1.7)
						_ellipse(Vector2(5.5, 10), 2.4, 1.2, vert)
						for k in 8:
							var a := TAU * k / 8.0
							_ellipse(Vector2(8 + balancement + cos(a) * 3.4, 3.5 + sin(a) * 3.4), 1.5, 1.5, c)
						draw_circle(Vector2(8 + balancement, 3.5), 2.0, Color(0.45, 0.28, 0.1))
					"citrouille":
						_ellipse(Vector2(8, 10.5), 5.2, 4.0, c)
						_ellipse(Vector2(8, 10.5), 2.4, 4.0, c.darkened(0.12))
						draw_line(Vector2(8, 6.8), Vector2(8.5, 4.2), vert, 1.8)
				# petite étincelle : la plante est mûre, on peut la cueillir
				var e := 0.5 + 0.5 * sin(t * 5.0 + float(case.x * 3 + case.y))
				var o := Vector2(12.5, 3.0)
				draw_line(o + Vector2(-2, 0), o + Vector2(2, 0), Color(1, 1, 0.8, e), 1.0)
				draw_line(o + Vector2(0, -2), o + Vector2(0, 2), Color(1, 1, 0.8, e), 1.0)


# Petite étincelle sur une plante mûre : au-dessus de la plante (nœud enfant dessiné après les sprites).
class Eclat extends Node2D:
	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var parcelle: Node2D = get_parent()
		var t := Time.get_ticks_msec() / 1000.0
		var e := 0.5 + 0.5 * sin(t * 5.0 + float(parcelle.position.x / 16.0 * 3.0 + parcelle.position.y / 16.0))
		var o := Vector2(12.5, 3.0)
		draw_line(o + Vector2(-2, 0), o + Vector2(2, 0), Color(1, 1, 0.8, e), 1.0)
		draw_line(o + Vector2(0, -2), o + Vector2(0, 2), Color(1, 1, 0.8, e), 1.0)
