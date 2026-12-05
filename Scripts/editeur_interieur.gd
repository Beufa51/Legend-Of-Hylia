class_name EditeurInterieur
extends Node
# ÉDITEUR DE DÉCOR DES INTÉRIEURS (mode développeur, touche F2 dans une maison du village).
# Comme l'éditeur du village : on déplace les objets à la souris, on en ajoute, on en supprime, on les tourne.
#   - clic sur un objet = le prendre ; clic sur une case libre = le poser (vert = permis, rouge = refusé, avec la raison en bas) ;
#   - clic droit / Échap = annuler la prise ; Suppr = supprimer (l'objet tenu, sinon celui sous la souris) ; R / Maj+R / molette = tourner ;
#   - bouton « Objets (O) » = liste des décors du catalogue à ajouter ; « Annuler » = dernier changement ; « Origine » = tout remettre comme le générateur l'a écrit.
# Les objets qui bougent : les décors du catalogue (`decors_fixes`) ET les meubles de la pièce (lettres du plan, voir Interieur.MEUBLES).
# Les règles : on ne pose rien dans un mur, une fenêtre / un tableau reste sur le mur du haut, deux meubles ne se chevauchent pas,
# on ne bloque jamais la porte, un habitant ni un passage (toute la pièce doit rester atteignable depuis la porte).
# Les ajustements sont écrits dans `ajustements_decor.json` (clé « village.tscn » = plan, « village.tscn#decors » = décors) et repris à chaque chargement.
# POUR RENDRE DÉFINITIF : demander à Claude de les recopier dans `generer_village.py`, puis supprimer le fichier.

const TUILE := 16
static var reouvrir := false

var monde: Node2D
var actif := false
var _salle: Interieur
var _objets: Array = []        # {"genre": "decor" | "lettre", "id": ..., "x", "y", "r"} ("id" = lettre du plan pour un meuble de la pièce)
var _main: Dictionary = {}     # l'objet tenu à la souris ({} = rien)
var _main_depuis: Dictionary = {}   # copie de l'objet avant sa prise ({} = nouvel objet pris dans la liste)
var _prise := Vector2i.ZERO    # case saisie, relative au coin haut-gauche de l'objet
var _grille: Array = []        # plan de la pièce SANS les meubles (lettres remplacées par « . »)
var _histo: Array = []
var _case := Vector2i(-99, -99)
var _raison := ""
var _surcouche: Node2D
var _calque: Calque
var _apercu: Sprite2D
var _ui: CanvasLayer
var _haut: Control
var _palette: Control
var _info: Label


class Calque extends Node2D:
	var rappel: Callable

	func _draw() -> void:
		if rappel.is_valid():
			rappel.call(self)


static func creer(le_monde: Node2D) -> EditeurInterieur:
	var e := EditeurInterieur.new()
	e.monde = le_monde
	return e


func _ready() -> void:
	if reouvrir:
		reouvrir = false
		_activer.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F2:
		if actif:
			_desactiver()
			get_viewport().set_input_as_handled()
		elif _interieur_courant() != null:
			_activer()
			get_viewport().set_input_as_handled()
		return
	if not actif:
		return
	match event.keycode:
		KEY_ESCAPE:
			_annuler_prise()
		KEY_O:
			_basculer_palette()
		KEY_DELETE:
			_supprimer()
		KEY_R:
			_tourner(-1 if event.shift_pressed else 1)
		KEY_E:
			_tourner(1)
		KEY_Q:
			_tourner(-1)
		_:
			return
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not actif:
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_tourner(-1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		if _sur_ui(event.position):
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_tourner(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_clic(_case_souris())
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_annuler_prise()
			get_viewport().set_input_as_handled()


func _sur_ui(pos: Vector2) -> bool:
	if _haut != null and _haut.get_global_rect().has_point(pos):
		return true
	return _palette != null and _palette.visible and _palette.get_global_rect().has_point(pos)


func _interieur_courant() -> Interieur:
	for e in monde.get_children():
		if e is Interieur and e.grille == monde.salle_actuelle:
			return e
	return null


# --- Activation --------------------------------------------------------------------------------

func _activer() -> void:
	_salle = _interieur_courant()
	if _salle == null:
		return
	if _salle.decorable:
		Etat.annoncer("Cette pièce se décore avec la malle (coup d'épée sur la malle), pas avec F2.")
		return
	actif = true
	monde.joueur.set_physics_process(false)
	monde.joueur.velocity = Vector2.ZERO
	_charger_objets()
	_creer_interface()
	_rafraichir()


func _desactiver() -> void:
	actif = false
	_main = {}
	if _ui:
		_ui.queue_free()
		_ui = null
	if _surcouche:
		_surcouche.queue_free()
		_surcouche = null
	monde.joueur.set_physics_process(not monde.en_transition)


# Les objets de la pièce : les décors du catalogue et les meubles lettrés du plan.
func _charger_objets() -> void:
	_objets = []
	_grille = []
	for ligne in _salle.layout:
		var rangee := ""
		for c in ligne:
			rangee += "." if Interieur.MEUBLES.has(c) else c
		_grille.append(rangee)
	for y in _salle.layout.size():
		for x in _salle.layout[y].length():
			var c := _salle.layout[y][x]
			if Interieur.MEUBLES.has(c):
				_objets.append({"genre": "lettre", "id": c, "x": x, "y": y, "r": 1 if ("%d %d" % [x, y]) in _salle.meubles_miroir else 0})
	for ligne in _salle.decors_fixes:
		var m := ligne.split(" ", false)
		if m.size() >= 3 and Decors.CATALOGUE.has(m[0]):
			_objets.append({"genre": "decor", "id": m[0], "x": int(m[1]), "y": int(m[2]), "r": int(m[3]) if m.size() > 3 else 0})


# --- Géométrie des objets ------------------------------------------------------------------------

func _emprise(o: Dictionary) -> Vector2i:
	if o["genre"] == "lettre":
		return Interieur.MEUBLES[o["id"]][1]
	return Decors.emprise_de({"id": o["id"], "r": o["r"]})


func _cases(o: Dictionary, coin: Vector2i) -> Array:
	var e := _emprise(o)
	var liste := []
	for dx in e.x:
		for dy in e.y:
			liste.append(coin + Vector2i(dx, dy))
	return liste


func _est_mural(o: Dictionary) -> bool:
	return o["genre"] == "decor" and Decors.est_mural(o["id"])


func _bloque(o: Dictionary) -> bool:
	if o["genre"] == "lettre":
		return Interieur.MEUBLES[o["id"]][2]
	return Decors.CATALOGUE[o["id"]]["bloque"] and not _est_mural(o)


func _nom(o: Dictionary) -> String:
	if o["genre"] == "lettre":
		return String(Interieur.MEUBLES[o["id"]][0]).trim_prefix("v_")
	return Decors.CATALOGUE[o["id"]]["nom"]


func _case_souris() -> Vector2i:
	var local := _salle.get_local_mouse_position()
	return Vector2i(floori(local.x / TUILE), floori(local.y / TUILE))


func _objet_en(c: Vector2i) -> int:
	var meilleur := -1
	for i in _objets.size():
		if c in _cases(_objets[i], Vector2i(_objets[i]["x"], _objets[i]["y"])):
			# le plus « devant » (le plus bas) gagne ; un décor mural ne masque pas un meuble
			if meilleur < 0 or _objets[i]["y"] >= _objets[meilleur]["y"]:
				meilleur = i
	return meilleur


# --- Règles de pose -------------------------------------------------------------------------------

func _porte() -> Vector2i:
	for y in _grille.size():
		var x: int = _grille[y].find("m")
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(12, 12)


func _habitants() -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for ligne in _salle.pnjs:
		var m := String(ligne).split(" ", false)
		if m.size() >= 3:
			liste.append(Vector2i(int(m[1]), int(m[2])))
	return liste


# Pourquoi `o` ne peut pas être posé avec son coin en `coin` (texte vide = permis).
func _refus(o: Dictionary, coin: Vector2i) -> String:
	var g := _salle._geometrie()
	var cases := _cases(o, coin)
	var porte := _porte()
	var occupees := {}
	for autre in _objets:
		for c in _cases(autre, Vector2i(autre["x"], autre["y"])):
			occupees[c] = autre
	for c in cases:
		if c.y < 0 or c.y >= _grille.size() or c.x < 0 or c.x >= _grille[c.y].length():
			return "Hors de la pièce."
		if _est_mural(o):
			if _grille[c.y][c.x] != "#" or c.x <= g["x_g"] or c.x >= g["x_d"] or c.y < g["y_haut"] or c.y >= g["y_sol"]:
				return "Un décor mural se pose sur le mur du haut."
			if occupees.has(c) and _est_mural(occupees[c]):
				return "Un autre décor est déjà accroché ici."
			continue
		if not _grille[c.y][c.x] in [".", "m"]:
			return "Il y a un mur."
		if c == porte or c == porte + Vector2i(0, -1):
			return "Ça bloquerait la porte."
		if c in _habitants():
			return "Un habitant se tient là."
		if occupees.has(c) and not _est_mural(occupees[c]) and _bloque(o) and _bloque(occupees[c]):
			return "Un autre meuble est déjà là."
	if _bloque(o) and not _est_mural(o):
		var essai := _objets.duplicate()
		var copie := o.duplicate()
		copie["x"] = coin.x
		copie["y"] = coin.y
		essai.append(copie)
		if not _tout_atteignable(essai):
			return "Ça couperait un passage."
	return ""


# Depuis la porte, atteint-on les habitants, les passages et (à côté) les objets qu'on touche ?
func _tout_atteignable(objets: Array) -> bool:
	var solide := {}
	for y in _grille.size():
		for x in _grille[y].length():
			if not _grille[y][x] in [".", "m"]:
				solide[Vector2i(x, y)] = true
	for o in objets:
		if _bloque(o):
			for c in _cases(o, Vector2i(o["x"], o["y"])):
				solide[c] = true
	var depart := _porte() + Vector2i(0, -1)
	if solide.has(depart):
		return false
	var vus := {depart: true}
	var file := [depart]
	while not file.is_empty():
		var c: Vector2i = file.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not vus.has(n) and not solide.has(n) and n.y >= 0 and n.y < _grille.size() and n.x >= 0 and n.x < _grille[n.y].length():
				vus[n] = true
				file.append(n)
	for h in _habitants():
		if not vus.has(h):
			return false
	for o in objets:
		var actif_objet: bool = (o["genre"] == "lettre" and o["id"] in ["k", "Z"]) or (o["genre"] == "decor" and o["id"] in Decors.ACTIFS)
		if actif_objet:
			var touche := false
			for c in _cases(o, Vector2i(o["x"], o["y"])):
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if vus.has(c + d):
						touche = true
			if not touche:
				return false
	return true


# --- Actions ----------------------------------------------------------------------------------------

func _clic(c: Vector2i) -> void:
	if _main.is_empty():
		var i := _objet_en(c)
		if i >= 0:
			_main = _objets[i].duplicate()
			_main_depuis = _objets[i].duplicate()
			_prise = c - Vector2i(_main["x"], _main["y"])
			_objets.remove_at(i)
			_rafraichir()
		return
	var coin := c - _prise
	var raison := _refus(_main, coin)
	if raison != "":
		Etat.annoncer(raison)
		return
	_main["x"] = coin.x
	_main["y"] = coin.y
	_histo.append(_etat_enregistre(_main_depuis))
	_objets.append(_main)
	_main = {}
	_main_depuis = {}
	_enregistrer()


func _annuler_prise() -> void:
	if _main.is_empty():
		return
	if not _main_depuis.is_empty():
		_objets.append(_main_depuis)
	_main = {}
	_main_depuis = {}
	_rafraichir()


func _supprimer() -> void:
	if not _main.is_empty():
		_histo.append(_etat_enregistre(_main_depuis))   # (l'objet tenu est déjà hors de la liste : on garde l'état d'avant la prise)
		_main = {}
		_main_depuis = {}
		_enregistrer()
		return
	var i := _objet_en(_case)
	if i >= 0:
		_histo.append(_etat_enregistre())
		_objets.remove_at(i)
		_enregistrer()


func _tourner(sens := 1) -> void:
	var o: Dictionary = _main
	var i := -1
	if o.is_empty():
		i = _objet_en(_case)
		if i < 0:
			return
		o = _objets[i]
	var suivante: int
	if o["genre"] != "decor":
		suivante = 1 - int(o["r"])   # meuble du plan : retourné en miroir seulement
	else:
		suivante = Decors.orientation_suivante(o["id"], o["r"], sens)
	if suivante == o["r"]:
		Etat.annoncer("Cet objet n'a qu'une orientation.")
		return
	var test := o.duplicate()
	test["r"] = suivante
	if i >= 0:
		var sans := _objets.duplicate()
		sans.remove_at(i)
		var memo := _objets
		_objets = sans
		var raison := _refus(test, Vector2i(o["x"], o["y"]))
		_objets = memo
		if raison != "":
			Etat.annoncer("Pas la place pour le tourner : " + raison.to_lower())
			return
		_histo.append(_etat_enregistre())
		_objets[i]["r"] = suivante
		_enregistrer()
	else:
		_main["r"] = suivante
		_rafraichir()


func _prendre_du_panneau(id: String) -> void:
	_annuler_prise()
	_main = {"genre": "decor", "id": id, "x": 0, "y": 0, "r": 0}
	_main_depuis = {}
	var e := _emprise(_main)
	_prise = Vector2i(e.x / 2, maxi(0, e.y - 1))
	if _palette:
		_palette.visible = false
	_rafraichir()


# --- Enregistrement ----------------------------------------------------------------------------------

func _etat_enregistre(remplacant := {}) -> Dictionary:
	var objets := []
	for o in _objets:
		objets.append(o.duplicate())
	if not remplacant.is_empty():
		objets.append(remplacant.duplicate())
	return {"objets": objets}


func _cle_scene() -> String:
	return _salle.owner.scene_file_path.get_file() if _salle.owner != null else "village.tscn"


func _lignes_miroirs() -> Array:
	var lignes := []
	for o in _objets:
		if o["genre"] == "lettre" and o["r"] == 1:
			lignes.append("%d %d" % [o["x"], o["y"]])
	return lignes


func _lignes_decors() -> Array:
	var lignes := []
	for o in _objets:
		if o["genre"] == "decor":
			lignes.append("%s %d %d%s" % [o["id"], o["x"], o["y"], (" %d" % o["r"]) if o["r"] != 0 else ""])
	return lignes


func _plan() -> Array:
	var plan := []
	for y in _grille.size():
		plan.append(_grille[y])
	for o in _objets:
		if o["genre"] == "lettre":
			var ligne: String = plan[o["y"]]
			plan[o["y"]] = ligne.substr(0, o["x"]) + String(o["id"]) + ligne.substr(o["x"] + 1)
	return plan


func _ecrire_json() -> void:
	var donnees := EditeurDecor._lire().duplicate(true)
	var nom := String(_salle.name)
	var scene: Dictionary = donnees.get(_cle_scene(), {})
	scene[nom] = _plan()
	donnees[_cle_scene()] = scene
	var decors: Dictionary = donnees.get(_cle_scene() + "#decors", {})
	decors[nom] = _lignes_decors()
	donnees[_cle_scene() + "#decors"] = decors
	var miroirs: Dictionary = donnees.get(_cle_scene() + "#miroirs", {})
	miroirs[nom] = _lignes_miroirs()
	donnees[_cle_scene() + "#miroirs"] = miroirs
	EditeurDecor._ecrire(donnees)


func _enregistrer() -> void:
	_ecrire_json()
	_salle.layout = PackedStringArray(_plan())
	_salle.decors_fixes = PackedStringArray(_lignes_decors())
	_salle.meubles_miroir = PackedStringArray(_lignes_miroirs())
	_reconstruire()


func _reconstruire() -> void:
	if _surcouche:
		_surcouche.queue_free()
		_surcouche = null
	_salle._reconstruire()
	_creer_surcouche()
	_rafraichir()


func _annuler_dernier() -> void:
	if _histo.is_empty():
		Etat.annoncer("Rien à annuler.")
		return
	var h: Dictionary = _histo.pop_back()
	_objets = h["objets"]
	_main = {}
	_main_depuis = {}
	_enregistrer()


# « Origine » : retire tous les ajustements de cette pièce (le générateur reprend la main) et recharge.
func _origine() -> void:
	var donnees := EditeurDecor._lire().duplicate(true)
	var nom := String(_salle.name)
	for cle in [_cle_scene(), _cle_scene() + "#decors", _cle_scene() + "#miroirs"]:
		var d: Dictionary = donnees.get(cle, {})
		d.erase(nom)
		donnees[cle] = d
	EditeurDecor._ecrire(donnees)
	if EditeurDecor.sans_rechargement:
		return
	reouvrir = true
	Etat.memoriser_position(monde.joueur.position)
	monde.get_tree().reload_current_scene()


# --- Interface ----------------------------------------------------------------------------------------

func _creer_surcouche() -> void:
	_surcouche = Node2D.new()
	_surcouche.z_index = 200
	_salle.add_child(_surcouche)
	_calque = Calque.new()
	_calque.rappel = _dessiner
	_surcouche.add_child(_calque)
	_apercu = Sprite2D.new()
	_apercu.centered = false
	_apercu.modulate = Color(1, 1, 1, 0.78)
	_apercu.visible = false
	_surcouche.add_child(_apercu)


func _creer_interface() -> void:
	_creer_surcouche()
	_ui = CanvasLayer.new()
	_ui.layer = 11
	monde.add_child(_ui)
	var haut := PanelContainer.new()
	haut.position = Vector2(2, 1)
	_haut = haut
	_ui.add_child(haut)
	var ligne := HBoxContainer.new()
	haut.add_child(ligne)
	var boutons := [["Annuler", _annuler_dernier], ["Origine", _origine], ["Suppr", _supprimer], ["Tourner (R)", _tourner], ["Objets (O)", _basculer_palette], ["Quitter", _desactiver]]
	for b in boutons:
		var bouton := Button.new()
		bouton.text = b[0]
		bouton.add_theme_font_size_override("font_size", 7)
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.pressed.connect(b[1])
		ligne.add_child(bouton)
	_info = Label.new()
	_info.position = Vector2(3, 17)
	_info.add_theme_font_size_override("font_size", 7)
	_info.add_theme_color_override("font_color", Color(1, 1, 0.8))
	_info.add_theme_color_override("font_outline_color", Color.BLACK)
	_info.add_theme_constant_override("outline_size", 3)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_info)
	var defil := ScrollContainer.new()
	defil.position = Vector2(290, 22)
	defil.size = Vector2(106, 186)
	defil.custom_minimum_size = Vector2(106, 186)
	_ui.add_child(defil)
	var liste := VBoxContainer.new()
	liste.custom_minimum_size = Vector2(98, 0)
	defil.add_child(liste)
	var ids: Array = []
	for id in Decors.CATALOGUE:
		if not Decors.est_jardin(id):
			ids.append(id)
	ids.sort_custom(func(a, b):
		var ca := Decors.categorie(a)
		var cb := Decors.categorie(b)
		return ca < cb if ca != cb else String(Decors.CATALOGUE[a]["nom"]) < String(Decors.CATALOGUE[b]["nom"]))
	var derniere := ""
	for id in ids:
		var cat := Decors.categorie(id)
		if cat != derniere:
			derniere = cat
			var titre := Label.new()
			titre.text = "— " + {"meuble": "Meubles", "mural": "Au mur", "tapis": "Tapis", "plante": "Plantes"}.get(cat, cat) + " —"
			titre.add_theme_font_size_override("font_size", 7)
			titre.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
			liste.add_child(titre)
		var bouton := Button.new()
		bouton.text = Decors.CATALOGUE[id]["nom"]
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.add_theme_font_size_override("font_size", 7)
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.pressed.connect(_prendre_du_panneau.bind(id))
		liste.add_child(bouton)
	_palette = defil
	defil.visible = false


func _basculer_palette() -> void:
	if _palette:
		_palette.visible = not _palette.visible


func _rafraichir() -> void:
	if _calque:
		_calque.queue_redraw()
	_texte_info()


func _texte_info() -> void:
	if _info == null:
		return
	if not _main.is_empty():
		_info.text = "Tu tiens : %s — clic = poser · R / Maj+R / molette = tourner · Suppr = jeter · clic droit / Échap = annuler" % _nom(_main)
	else:
		_info.text = "ÉDITEUR DE PIÈCE : clic sur un objet = le prendre · « Objets (O) » = en ajouter · Suppr = supprimer · F2 = quitter"


func _process(_delta: float) -> void:
	if not actif or _salle == null:
		return
	var c := _case_souris()
	if c != _case:
		_case = c
		if not _main.is_empty():
			_raison = _refus(_main, c - _prise)
		_rafraichir()
	_poser_apercu()


func _poser_apercu() -> void:
	if _apercu == null:
		return
	if _main.is_empty():
		_apercu.visible = false
		return
	var coin := _case - _prise
	var texture: Texture2D
	var rot := 0.0
	var flip := false
	var e := _emprise(_main)
	if _main["genre"] == "lettre":
		texture = _salle._image(Interieur.MEUBLES[_main["id"]][0])
		flip = _main["r"] == 1
	else:
		var vue := Decors.vue(_main["id"], _main["r"])
		texture = _salle._image(vue["image"])
		rot = vue["rot"]
		flip = vue["flip"]
	if texture == null:
		_apercu.visible = false
		return
	_apercu.texture = texture
	_apercu.flip_h = flip
	_apercu.scale = Vector2.ONE
	var taille := Vector2(texture.get_size())
	if rot != 0.0:
		_apercu.centered = true
		_apercu.rotation_degrees = rot
		_apercu.position = Vector2((coin.x + e.x / 2.0) * TUILE, (coin.y + e.y / 2.0) * TUILE).round()
	else:
		_apercu.centered = false
		_apercu.rotation_degrees = 0.0
		_apercu.position = (Vector2((coin.x + e.x / 2.0) * TUILE, (coin.y + e.y) * TUILE) - Vector2(taille.x / 2.0, taille.y)).round()
	_apercu.visible = true


func _dessiner(cible: Node2D) -> void:
	var survol := _objet_en(_case) if _main.is_empty() else -1
	for i in _objets.size():
		var o: Dictionary = _objets[i]
		var cases := _cases(o, Vector2i(o["x"], o["y"]))
		var rect := Rect2(Vector2(o["x"], o["y"]) * TUILE, Vector2(_emprise(o)) * TUILE)
		var couleur := Color(1, 0.9, 0.3, 0.95) if i == survol else (Color(0.6, 0.85, 1.0, 0.22) if _est_mural(o) else Color(1, 1, 1, 0.22))
		cible.draw_rect(rect, couleur, false, 1.0 if i == survol else 0.6)
		if i == survol:
			cible.draw_rect(rect, Color(1, 0.9, 0.3, 0.14), true)
		if cases.is_empty():
			continue
	if not _main.is_empty():
		var coin := _case - _prise
		var vert := _raison == ""
		for c in _cases(_main, coin):
			cible.draw_rect(Rect2(Vector2(c) * TUILE, Vector2(TUILE, TUILE)), Color(0.3, 1, 0.3, 0.32) if vert else Color(1, 0.25, 0.25, 0.4), true)
		if not vert:
			var police := ThemeDB.fallback_font
			cible.draw_string(police, Vector2(coin) * TUILE + Vector2(0, -3), _raison, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 0.6, 0.55))
