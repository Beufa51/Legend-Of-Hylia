extends Node
class_name AideGuidee
# AIDE GUIDÉE d'une énigme : un marqueur doré montre le PROCHAIN GESTE à faire, puis passe au suivant dès qu'il est réussi.
# Elle apparaît quand le joueur reste bloqué 50 s (world.gd::_surveiller_aide) ou la demande (menu pause : « Un indice »).
# Les salles dont la solution est connue ont une liste d'étapes (export `aide_etapes` de Room, écrite par les générateurs) :
#   frapper X Y [depuis]      frapper l'objet de la case (X,Y) ; `depuis` = côté où se placer (haut, bas, gauche, droite)
#   allumer X Y               allumer le brasero (X,Y) avec la lance enflammée (le marqueur indique d'abord le foyer s'il n'y a plus de feu)
#   bruler X Y                mettre le feu à la palissade (X,Y) (idem)
#   aller X Y                 se rendre sur la case (X,Y)       aller! X Y = pareil, sur la glace : s'arrêter ailleurs = écart
#   pousser X Y dir N         pousser le bloc de la case (X,Y) de N cases dans la direction `dir`
#   miroir X Y slash|antislash  retourner le miroir (X,Y) pour qu'il soit en « / » ou en « \ »
#   pivot X Y dx dy           frapper le pivot (X,Y) du côté qui fait basculer la salle dans la direction (dx,dy)
#   chant                     frapper la statue chanteuse       melodie   jouer la mélodie sur les cloches
#   dalles X,Y X,Y ...        rendre bleues les dalles listées, dans cet ordre (un seul trait)
#   bloc_en X Y               attendre qu'un bloc soit sur la case (X,Y)       plot X Y baisse|leve   attendre qu'un plot change
#   attendre S                attendre S secondes
#   fin DRAPEAU | fin -       le drapeau qui termine l'aide de la salle (par défaut : la plume / le fragment de la salle, sinon le drapeau de sa porte) ; `fin -` = seulement quand toutes les étapes sont faites
# Chaque étape sait si elle est déjà faite (état de la salle) : le marqueur va toujours à la première étape non faite.
# Si le joueur s'écarte du plan (mauvais pivot, dalle de travers, arrêt sur la glace au mauvais endroit...), le marqueur montre le recommencement (touche R / borne).

const TUILE := 16
const OR := Color(1.0, 0.86, 0.32)
const OR_PALE := Color(1.0, 0.96, 0.72)
const CONTOUR := Color(0.08, 0.05, 0.02, 0.95)
const DIRECTIONS := {"haut": Vector2i.UP, "bas": Vector2i.DOWN, "gauche": Vector2i.LEFT, "droite": Vector2i.RIGHT}
const SON_ETAPE := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Accept2.wav"   # petit « ding » quand une étape est réussie (aide affichée)
const DELAI_EVENEMENT := 0.6   # la lance touche pendant plusieurs images : un seul coup compte par 0,6 s

var salle: Room
var etapes: Array[Dictionary] = []
var _etape := 0
var _actif := false
var _auto_donnee := false
var _ecart := false
var _chante := false
var _prog_vue := -1   # progression de la mélodie au moment où l'indice a été demandé
var _t := 0.0
var _t_evt := -10.0
var _case_joueur_connue := Vector2i(-99, -99)
var _repos := 0.0
var _cases_strictes: Array[Vector2i] = []
var _fin := ""
var _fin_defini := false
var _calque: CanvasLayer
var _marqueur: Node2D


func initialiser(une_salle: Room, lignes: PackedStringArray) -> void:
	salle = une_salle
	for ligne in lignes:
		var mots: PackedStringArray = ligne.strip_edges().split(" ", false)
		if mots.is_empty():
			continue
		var e: Dictionary = {"v": mots[0], "fait": false, "debut": -1.0}
		match mots[0]:
			"frapper", "allumer", "bruler", "aller", "aller!":
				e["c"] = Vector2i(int(mots[1]), int(mots[2]))
				if mots.size() > 3:
					e["depuis"] = DIRECTIONS.get(mots[3], Vector2i.ZERO)
				if mots[0] == "aller!":
					_cases_strictes.append(e["c"])
			"pousser":
				var depart := Vector2i(int(mots[1]), int(mots[2]))
				var dir: Vector2i = DIRECTIONS.get(mots[3], Vector2i.ZERO)
				e["c"] = depart
				e["dir"] = dir
				e["n"] = int(mots[4])
				e["final"] = depart + dir * int(mots[4])
			"miroir":
				e["c"] = Vector2i(int(mots[1]), int(mots[2]))
				e["oblique"] = mots[3] == "slash"
			"pivot":
				e["c"] = Vector2i(int(mots[1]), int(mots[2]))
				e["dir"] = Vector2i(int(mots[3]), int(mots[4]))
			"dalles":
				var cases: Array[Vector2i] = []
				for m in mots.slice(1):
					var xy := m.split(",")
					cases.append(Vector2i(int(xy[0]), int(xy[1])))
				e["cases"] = cases
			"bloc_en":
				e["c"] = Vector2i(int(mots[1]), int(mots[2]))
			"plot":
				e["c"] = Vector2i(int(mots[1]), int(mots[2]))
				e["leve"] = mots[3] == "leve"
			"attendre":
				e["s"] = float(mots[1])
			"chant", "melodie":
				pass
			"fin":
				_fin = "" if mots[1] == "-" else mots[1]
				_fin_defini = true
				continue
			_:
				continue
		etapes.append(e)
	# le marqueur est dans un calque au-dessus de l'obscurité (visible aussi dans les salles sombres)
	_calque = CanvasLayer.new()
	_calque.follow_viewport_enabled = true
	_calque.visible = false
	add_child(_calque)
	_marqueur = Node2D.new()
	_marqueur.position = salle.position
	_marqueur.draw.connect(_dessiner)
	_calque.add_child(_marqueur)
	Etat.coup_porte.connect(_sur_coup)


func possede_etapes() -> bool:
	return not etapes.is_empty()


# Le joueur demande de l'aide (ou 50 s se sont écoulées) : le marqueur montre UN SEUL geste (l'étape en cours) et s'éteint dès qu'il est fait.
# Pour voir le geste suivant il faut REDEMANDER un indice (menu pause). L'aide automatique (50 s) ne se déclenche qu'une fois par salle.
func activer(a_la_demande := true) -> void:
	if not a_la_demande:
		if _auto_donnee:
			return
		_auto_donnee = true
	_actif = true
	_prog_vue = salle._progression   # mélodie : on se souvient de la cloche montrée


# La salle est remise à zéro (R, borne, retour dans la salle) : on reprend au début du plan.
func remettre() -> void:
	_etape = 0
	_actif = false
	_auto_donnee = false
	_ecart = false
	_repos = 0.0
	for e in etapes:
		e["fait"] = false
		e["debut"] = -1.0


func _resolue() -> bool:
	var drapeau: String = _fin if _fin_defini else salle.aide_drapeau_final()
	return drapeau != "" and Etat.est(drapeau)


func _process(delta: float) -> void:
	if salle == null or not is_instance_valid(salle):
		return
	if salle.grille != Etat.salle_courante:
		_actif = false
		_calque.visible = false
		return
	_t += delta
	_suivre_joueur(delta)
	if _resolue():
		_actif = false
		_calque.visible = false
		return
	_avancer()
	var montrer: bool = _actif and not Etat.en_dialogue and (_etape < etapes.size() or _ecart)
	_calque.visible = montrer
	if montrer:
		_marqueur.queue_redraw()


func _avancer() -> void:
	var avant := _etape
	while _etape < etapes.size() and _fait(etapes[_etape]):
		_etape += 1
		_ecart = false
	if _etape > avant and _actif and not _resolue():
		_ding()
		_actif = false   # un seul indice à la fois : le suivant se redemande
	# Mélodie : l'étape dure jusqu'à la dernière cloche, mais l'indice ne montre QU'UNE cloche :
	# dès que la progression bouge (bonne ou mauvaise note), il s'éteint.
	elif _actif and _etape < etapes.size() and etapes[_etape]["v"] == "melodie" and salle._progression != _prog_vue:
		_ding()
		_actif = false


func _ding() -> void:
	var flux = load(SON_ETAPE)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -10.0
	add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)


# Sur la glace, s'immobiliser à un endroit qui n'est pas dans le plan = on s'est écarté (R pour recommencer).
func _suivre_joueur(delta: float) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return
	var c: Vector2i = salle.case_des_pieds(joueur.global_position)
	if c != _case_joueur_connue:
		_case_joueur_connue = c
		_repos = 0.0
		return
	_repos += delta
	if _repos > 0.8 and not _cases_strictes.is_empty() and salle.est_glace(c) and not _cases_strictes.has(c):
		_ecart = true


func _case_joueur() -> Vector2i:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return Vector2i(-99, -99)
	return salle.case_des_pieds(joueur.global_position)


func _fait(e: Dictionary) -> bool:
	match e["v"]:
		"aller", "aller!":
			return _case_joueur() == e["c"]
		"pousser":
			return salle.aide_case_faite(e["final"])
		"miroir":
			var m := salle._miroirs.get(e["c"]) as Miroir
			return m == null or m.oblique == e["oblique"]
		"allumer":
			var b := salle._occupe.get(e["c"]) as Brasero
			return b == null or b.allume
		"bruler":
			var br := salle._barricades.get(e["c"]) as Barricade
			return br == null or not is_instance_valid(br) or br.phase != Barricade.FRAIS
		"melodie":
			return Etat.est(salle.drapeau_melodie)
		"chant":
			return _chante or salle._en_chant
		"dalles":
			_ecart = false   # recalculé à chaque image par _premiere_rouge
			return _premiere_rouge(e) < 0
		"bloc_en":
			return salle.aide_bloc_en(e["c"])
		"plot":
			var p: Plot = salle.aide_plot(e["c"])
			return p == null or p.leve == e["leve"]
		"attendre":
			if e["debut"] < 0.0:
				e["debut"] = _t
			return _t - float(e["debut"]) >= float(e["s"])
	return e["fait"]


# Un coup d'épée vient de toucher `noeud` : les étapes « frapper », « chant » et « pivot » se valident ainsi.
func _sur_coup(noeud: Node) -> void:
	if salle == null or not is_instance_valid(salle) or not (noeud is Node2D) or not salle.is_ancestor_of(noeud):
		return
	if noeud is Chanteur:
		_chante = true
	if _etape >= etapes.size():
		return
	var maintenant := Time.get_ticks_msec() / 1000.0
	if maintenant - _t_evt < DELAI_EVENEMENT:
		return
	var e: Dictionary = etapes[_etape]
	var p: Vector2 = salle.to_local((noeud as Node2D).global_position)
	var c := Vector2i(floori(p.x / TUILE), floori(p.y / TUILE))
	if e["v"] == "frapper" and c == e["c"] and _bon_cote(e):
		e["fait"] = true
		_t_evt = maintenant
	elif e["v"] == "pivot" and noeud is Pivot:
		_t_evt = maintenant
		if _direction_pivot(noeud as Node2D) == e["dir"]:
			e["fait"] = true
		else:
			_ecart = true


# `depuis` : le joueur doit se trouver de ce côté de l'objet (ex. « bas » = au sud).
func _bon_cote(e: Dictionary) -> bool:
	if not e.has("depuis"):
		return true
	var d: Vector2i = e["depuis"]
	var j: Vector2i = _case_joueur() - e["c"]
	if d.x != 0:
		return signi(j.x) == d.x
	return signi(j.y) == d.y


# Même calcul que pivot.gd : la salle bascule à l'opposé du côté d'où l'on frappe.
func _direction_pivot(pivot: Node2D) -> Vector2i:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return Vector2i.ZERO
	var d: Vector2 = (pivot.global_position + Vector2(8, 8)) - joueur.global_position
	if absf(d.x) > absf(d.y):
		return Vector2i(int(signf(d.x)), 0)
	return Vector2i(0, int(signf(d.y)))


# Indice de la première dalle du tracé encore rouge (-1 : toutes bleues). Un écart (une dalle bleue AVANT une rouge du tracé) active le recommencement.
func _premiere_rouge(e: Dictionary) -> int:
	var cases: Array = e["cases"]
	var premiere := -1
	for i in cases.size():
		var d := salle._dalles.get(cases[i]) as Dalle
		if d == null:
			continue
		if not d.bleue and premiere < 0:
			premiere = i
		elif d.bleue and premiere >= 0:
			_ecart = true
	return premiere


# ---------------------------------------------------------------------------------------------------
# Dessin du marqueur (coordonnées de la salle)

func _centre(c: Vector2i) -> Vector2:
	return Vector2(c * TUILE) + Vector2(8, 8)


func _pulse() -> float:
	return 0.5 + 0.5 * sin(_t * 5.0)


func _hauteur_de(c: Vector2i) -> float:
	var n: Variant = salle._occupe.get(c)
	if n is Cloche or n is Chanteur or n is Miroir or n is Brasero:
		return 26.0
	return 14.0


func _poly(points: PackedVector2Array, couleur: Color) -> void:
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var decale := PackedVector2Array()
		for p in points:
			decale.append(p + d)
		_marqueur.draw_colored_polygon(decale, CONTOUR)
	_marqueur.draw_colored_polygon(points, couleur)


# Grosse flèche dorée dont la POINTE est en `pointe` et qui regarde dans la direction `vers`.
func _fleche(pointe: Vector2, vers: Vector2, longueur := 13.0) -> void:
	var t := Transform2D(vers.angle(), pointe - vers * (2.0 + 2.0 * sin(_t * 6.0)))
	var gabarit := PackedVector2Array([Vector2(0, 0), Vector2(-5.5, -5), Vector2(-5.5, -2), Vector2(-longueur, -2),
		Vector2(-longueur, 2), Vector2(-5.5, 2), Vector2(-5.5, 5)])
	var points := PackedVector2Array()
	for p in gabarit:
		points.append(t * p)
	_poly(points, OR)


func _anneau(centre: Vector2, rayon := 9.0) -> void:
	var a: float = 0.55 + 0.4 * _pulse()
	_marqueur.draw_arc(centre, rayon + 2.0 * _pulse(), 0.0, TAU, 28, Color(CONTOUR, a), 3.5)
	_marqueur.draw_arc(centre, rayon + 2.0 * _pulse(), 0.0, TAU, 28, Color(OR, a), 1.8)


func _chevrons(depart: Vector2, vers: Vector2, nombre: int, ecart: float = 12.0) -> void:
	var t := Transform2D(vers.angle(), Vector2.ZERO)
	for i in nombre:
		var alpha: float = clampf(0.35 + 0.65 * (0.5 + 0.5 * sin(_t * 7.0 - i * 1.1)), 0.0, 1.0)
		var base: Vector2 = depart + vers * (ecart * i)
		var pts := PackedVector2Array([base + t * Vector2(-3.5, -4.5), base + t * Vector2(1.5, 0), base + t * Vector2(-3.5, 4.5)])
		_marqueur.draw_polyline(pts, Color(CONTOUR, alpha), 4.0)
		_marqueur.draw_polyline(pts, Color(OR, alpha), 2.2)


func _cadre(c: Vector2i, couleur: Color) -> void:
	var r := Rect2(Vector2(c * TUILE) + Vector2(1, 1), Vector2(TUILE - 2, TUILE - 2))
	_marqueur.draw_rect(r, Color(couleur, 0.18 + 0.2 * _pulse()), true)
	_marqueur.draw_rect(r, Color(couleur, 0.6 + 0.4 * _pulse()), false, 1.5)


# Flèche posée au-dessus d'une case (pointe vers le bas) : « c'est ici ».
func _ici(c: Vector2i) -> void:
	var haut := _hauteur_de(c)
	_anneau(_centre(c) + Vector2(0, 5), 8.0)
	_fleche(_centre(c) + Vector2(0, -haut + 4.0), Vector2.DOWN)


func _sablier(centre: Vector2, ratio: float) -> void:
	var haut := PackedVector2Array([centre + Vector2(-5, -8), centre + Vector2(5, -8), centre + Vector2(0, 0)])
	var bas := PackedVector2Array([centre + Vector2(0, 0), centre + Vector2(-5, 8), centre + Vector2(5, 8)])
	_poly(haut, Color(OR_PALE, 0.9))
	_poly(bas, Color(OR_PALE, 0.9))
	# sable : la moitié du haut se vide, celle du bas se remplit
	var h: float = clampf(ratio, 0.0, 1.0)
	if h < 0.95:   # (un triangle aplati ferait échouer la triangulation)
		_marqueur.draw_colored_polygon(PackedVector2Array([centre + Vector2(-5 * (1.0 - h), -8 + 8 * h), centre + Vector2(5 * (1.0 - h), -8 + 8 * h), centre + Vector2(0, 0)]), OR)
	_marqueur.draw_line(centre + Vector2(0, 0), centre + Vector2(0, 8.0 * h), OR, 1.0)


func _joueur_local() -> Vector2:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return Vector2.ZERO
	return salle.to_local(joueur.global_position)


func _attente(ratio: float) -> void:
	var p := _joueur_local() + Vector2(0, -34)
	_sablier(p, ratio if ratio >= 0.0 else fmod(_t * 0.5, 1.0))


func _dessiner() -> void:
	if _ecart:
		_dessiner_recommencer()
		return
	if _etape >= etapes.size():
		return
	var e: Dictionary = etapes[_etape]
	match e["v"]:
		"frapper":
			_dessiner_frapper(e["c"], e.get("depuis", Vector2i.ZERO))
		"allumer", "bruler":
			var joueur = get_tree().get_first_node_in_group("joueur")
			if joueur != null and not joueur.a_feu():
				_ici(salle.aide_source_de_feu(e["c"]))   # plus de feu : d'abord retourner à la flamme
				_flamme(_centre(salle.aide_source_de_feu(e["c"])) + Vector2(11, -14))
			else:
				_ici(e["c"])
		"aller", "aller!":
			_dessiner_aller(e["c"])
		"pousser":
			_dessiner_pousser(e)
		"miroir":
			_ici(e["c"])
			_oblique(_centre(e["c"]) + Vector2(12, -18), e["oblique"])
		"pivot":
			_dessiner_pivot(e)
		"chant":
			if salle._chanteur != null:
				_ici(Vector2i(floori(salle._chanteur.position.x / TUILE), floori(salle._chanteur.position.y / TUILE)))
		"melodie":
			_dessiner_melodie()
		"dalles":
			_dessiner_dalles(e)
		"bloc_en", "plot":
			_attente(-1.0)
		"attendre":
			var depuis: float = _t - float(e["debut"]) if e["debut"] >= 0.0 else 0.0
			_attente(depuis / maxf(0.1, float(e["s"])))


func _dessiner_frapper(c: Vector2i, depuis: Vector2i) -> void:
	if depuis == Vector2i.ZERO:
		_ici(c)
		return
	# on frappe d'un côté précis : on montre OÙ se placer, et vers quoi frapper
	var debout := c + depuis
	var vers := Vector2(-depuis)
	_anneau(_centre(debout), 8.0)
	_fleche(_centre(debout) + vers * 10.0, vers)
	_cadre(c, OR)


func _dessiner_aller(c: Vector2i) -> void:
	_anneau(_centre(c), 9.0)
	_cadre(c, OR)
	_fleche(_centre(c) + Vector2(0, -8), Vector2.DOWN)
	# des chevrons partent du joueur vers la case quand elle est dans l'axe (glace : « va tout droit par là »)
	var depart: Vector2i = _case_joueur()
	var d: Vector2i = c - depart
	if (d.x == 0) != (d.y == 0):
		var sens := Vector2(signi(d.x), signi(d.y))
		var longueur: int = maxi(absi(d.x), absi(d.y))
		_chevrons(_centre(depart) + sens * 14.0, sens, mini(3, maxi(1, longueur - 1)), 14.0)


func _dessiner_pousser(e: Dictionary) -> void:
	var dir: Vector2i = e["dir"]
	var vers := Vector2(dir)
	var bloc: Bloc = salle.aide_bloc_sur_chemin(e["c"], dir, e["n"])
	if bloc == null:
		_ecart = true   # plus aucun bloc sur le trajet : il faut recommencer
		return
	var depuis: Vector2i = bloc.case
	var restant: int = maxi(1, absi(e["final"].x - depuis.x) + absi(e["final"].y - depuis.y))
	_cadre(e["final"], OR)
	_anneau(_centre(depuis - dir), 8.0)   # la case où se placer : derrière le bloc
	_chevrons(_centre(depuis) + vers * 6.0, vers, mini(restant, 4), 12.0)


func _dessiner_pivot(e: Dictionary) -> void:
	var dir: Vector2i = e["dir"]
	var debout: Vector2i = e["c"] - dir   # on frappe depuis le côté opposé : les blocs partent dans le sens du coup
	_anneau(_centre(debout), 8.0)
	_fleche(_centre(debout) + Vector2(dir) * 10.0, Vector2(dir))
	_cadre(e["c"], OR)
	_chevrons(_centre(e["c"]) + Vector2(dir) * 12.0, Vector2(dir), 3, 12.0)   # là où la salle va glisser


func _dessiner_melodie() -> void:
	var pos: int = salle._progression
	if pos < 0 or pos >= salle.melodie.length():
		return
	var cloche := salle._cloches.get(int(salle.melodie[pos])) as Node2D
	if cloche == null:
		return
	_ici(Vector2i(floori(cloche.position.x / TUILE), floori(cloche.position.y / TUILE)))


func _dessiner_dalles(e: Dictionary) -> void:
	var cases: Array = e["cases"]
	var i: int = _premiere_rouge(e)
	if i < 0:
		return
	# les 4 prochaines dalles du tracé, reliées par un pointillé
	var points := PackedVector2Array()
	for k in range(i, mini(i + 5, cases.size())):
		points.append(_centre(cases[k]))
	if points.size() > 1:
		_marqueur.draw_polyline(points, Color(CONTOUR, 0.8), 4.0)
		_marqueur.draw_polyline(points, Color(OR, 0.75), 2.0)
	_cadre(cases[i], OR)
	_fleche(_centre(cases[i]) + Vector2(0, -8), Vector2.DOWN)


# Plus rien à faire dans le plan : le joueur s'est écarté. On montre la borne de remise à zéro, ou la touche R.
func _dessiner_recommencer() -> void:
	for c in salle._occupe:
		if salle._occupe[c] is PlaqueReset:
			_ici(c)
			return
	var p := _joueur_local() + Vector2(0, -32)
	_marqueur.draw_arc(p, 7.0, 0.5, TAU - 0.3, 20, CONTOUR, 4.0)
	_marqueur.draw_arc(p, 7.0, 0.5, TAU - 0.3, 20, OR, 2.2)
	_poly(PackedVector2Array([p + Vector2(5, -10), p + Vector2(12, -3), p + Vector2(3, -2)]), OR)
	_marqueur.draw_string(ThemeDB.fallback_font, p + Vector2(-3, 4), "R", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, OR_PALE)


# Petite flamme près de la flèche : « il te faut du feu ».
func _flamme(p: Vector2) -> void:
	_poly(PackedVector2Array([p + Vector2(0, -7), p + Vector2(4, -1), p + Vector2(3, 4), p + Vector2(-3, 4), p + Vector2(-4, -1)]), Color(1.0, 0.55, 0.15))
	_marqueur.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -2), p + Vector2(2, 1), p + Vector2(1, 3), p + Vector2(-1, 3), p + Vector2(-2, 1)]), Color(1.0, 0.9, 0.4))


# Petit trait « / » ou « \ » : l'orientation que le miroir doit avoir.
func _oblique(p: Vector2, slash: bool) -> void:
	var a := Vector2(-5, 5) if slash else Vector2(-5, -5)
	var b := Vector2(5, -5) if slash else Vector2(5, 5)
	_marqueur.draw_line(p + a, p + b, CONTOUR, 4.5)
	_marqueur.draw_line(p + a, p + b, OR, 2.5)
