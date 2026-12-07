extends Node2D
class_name Ecran
# Ce qui est COMMUN à tous les écrans du jeu : une salle de donjon (room.gd) ou un écran
# extérieur (exterieur.gd). Chaque écran fait 25 x 14 cases de 16 px (= 400 x 224, la taille
# de l'écran) et a une place dans la grille de sa scène.
# Règle : ne mettre ICI que ce qui sert aux deux. Une mécanique de donjon va dans room.gd,
# une chose d'extérieur dans exterieur.gd : modifier l'un ne casse pas l'autre.

const TUILE := 16
const TAILLE_SALLE := Vector2i(400, 224)
const DOSSIER := "res://Assets/Gemini/tuiles/"

# Plan de l'écran (14 lignes de 25 caractères). Les lettres dépendent du type d'écran.
@export var layout: PackedStringArray
# Position de l'écran dans la grille de sa scène : (0,0), (1,0), (0,-1)...
@export var grille := Vector2i.ZERO
# Teinte de l'écran (blanc = couleurs normales).
@export var teinte := Color.WHITE
@export var sombre := false        # écran plongé dans le noir (seules les lumières éclairent)
@export var indice := ""           # message affiché la première fois qu'on entre dans l'écran
# Habitants de l'écran : "Perso x y direction | Nom | phrase // phrase" (voir l'en-tête de exterieur.gd)
# Musique propre à cet écran (chemin .ogg) ; vide = celle de la scène (ou la musique d'intérieur dans une maison)
@export var musique_ecran := ""
@export var pnjs: PackedStringArray
# Passages (portes de maison...) : "x y Ecran dx dy" = en marchant sur la case (x,y), le joueur
# arrive dans l'écran nommé `Ecran`, sur sa case (dx,dy). "x y ! texte" = simple message (porte fermée).
@export var passages: PackedStringArray
@export var texte_panneau := ""   # texte lu en s'approchant d'un panneau (lettre `n` du plan) : il suit le panneau s'il est déplacé par l'éditeur
# Mini-jeu de cet écran : "tir" (stand de tir) ou "oeufs" (concours d'œufs). Un habitant le lance (4e partie de sa ligne dans `pnjs`).
@export var minijeu := ""
var interieur := false             # vrai dans une maison (pas de vent ni de feuilles)
# RÉVÉLATION : quand ce drapeau est levé, l'écran utilise `layout_revele` et `passages_revele` à la place
# (ex. le parvis : la forêt s'est écartée et le corps du coq est apparu, voir world.gd::_ceremonie_stele).
@export var drapeau_revele := ""
@export var layout_revele: PackedStringArray
var revele_actif := false                  # vrai une fois l'écran passé à son plan « révélé » (voir _appliquer_revelation)
@export var teinte_revele := Color.WHITE   # teinte de l'écran une fois révélé (ex. le Parvis au crépuscule, comme l'image du château)
@export var passages_revele: PackedStringArray
@export var pnjs_revele: PackedStringArray   # habitants de l'écran une fois le drapeau levé (vide = plus personne : ex. le garde qui s'écarte)

# Cache des images déjà chargées (partagé entre tous les écrans)
static var _cache := {}


# Réglages posés par l'éditeur de décor (F2), lus dans ajustements_decor.json :
var sol_dessous := {}    # case -> ":" ou ";" : chemin / pavé qui reste sous un objet posé là (l'objet ne l'efface plus)
var herbes_plus := {}    # cases où l'on a AJOUTÉ une touffe d'herbe à couper
var herbes_moins := {}   # cases où l'on a RETIRÉ une touffe
var deco_moins := {}     # cases où l'on a RETIRÉ un petit décor du sol (brindille, pierre plate, fleur fantaisie...)

# Éditeur de décor (F2) : si le développeur a déplacé des objets dans cet écran, on prend son plan (ajustements_decor.json).
func _enter_tree() -> void:
	EditeurDecor.surcharger(self)


# Si le drapeau de révélation est levé, on prend le plan « révélé » (à appeler AVANT de construire l'écran).
func _appliquer_revelation() -> void:
	if drapeau_revele != "" and Etat.est(drapeau_revele) and not layout_revele.is_empty():
		layout = layout_revele
		revele_actif = true
		EditeurDecor.surcharger(self, true)   # plan « révélé » ajusté par l'éditeur de décor (F2), s'il existe
		passages = passages_revele
		pnjs = pnjs_revele
		teinte = teinte_revele


# Remet l'écran dans son état de départ (touche R). Rien à faire par défaut.
# Le sol sous `pos` (position monde) pour le bruit des pas : « dalle », « herbe », « terre » ou « bois ». Redéfini par les écrans extérieurs et intérieurs.
func surface_pas(_pos: Vector2) -> String:
	return "dalle"


func reinitialiser() -> void:
	pass


# Une porte de maison s'ouvre (voir exterieur.gd) : rien à faire dans les autres écrans.
func ouvrir_porte(_case: Vector2i, _duree := 1.4) -> void:
	pass


# Une case où poser le joueur (mode développeur, retours rapides). Par défaut : le centre.
func point_arrivee() -> Vector2:
	return position + Vector2(TAILLE_SALLE) / 2.0


# Le point `pos` (position du joueur, en pixels monde) est-il dans un obstacle ? Par défaut non ; exterieur.gd le redéfinit.
func position_bloquee(_pos: Vector2) -> bool:
	return false


# IMAGES « HD » (belle 2D, moins pixelisée) : si `Assets/HD/<nom>.png` existe, c'est elle qu'on prend. Elle est dessinée
# FACTEUR_HD fois plus grande (ex. un tonneau de 15x22 -> 45x66) ; la texture annonce sa taille « jeu » (set_size_override),
# donc tout le placement reste identique, mais la fenêtre (1200x672 = 3 fois l'écran de jeu) affiche tous ses détails, lissés.
# Fabriquées par Outils/traiter_hd.py. Une image sans version HD reste en pixels nets.
const DOSSIER_HD := "res://Assets/HD/"
const FACTEUR_HD := 3
static var _textures_hd := {}


# Une image existe-t-elle ? (importée par Godot OU simple fichier PNG pas encore importé, ex. juste après un Pull)
static func existe(chemin: String) -> bool:
	return ResourceLoader.exists(chemin) or FileAccess.file_exists(chemin)


# Charge une image à sa vraie taille, même si Godot ne l'a pas encore importée.
static func charger_brut(chemin: String) -> Texture2D:
	if ResourceLoader.exists(chemin):
		var t = load(chemin)
		if t is Texture2D:
			return t
	if FileAccess.file_exists(chemin):
		var img := Image.load_from_file(ProjectSettings.globalize_path(chemin))
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


static func charger_hd(nom: String) -> Texture2D:
	var chemin := DOSSIER_HD + nom + ".png"
	var img: Image = null
	if ResourceLoader.exists(chemin):
		var t = load(chemin)
		if t != null:
			img = t.get_image()
	if img == null and FileAccess.file_exists(chemin):
		img = Image.load_from_file(ProjectSettings.globalize_path(chemin))
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	tex.set_size_override(Vector2i(maxi(1, roundi(img.get_width() / float(FACTEUR_HD))), maxi(1, roundi(img.get_height() / float(FACTEUR_HD)))))
	_textures_hd[tex] = true
	return tex


static func est_hd(tex: Texture2D) -> bool:
	return tex != null and _textures_hd.has(tex)


# --- PIXELS NETS (harmonie du rendu) -------------------------------------------------------------------------------------------------
# Les images HD (décor, héros) sont plus fines que les habitants, aux gros pixels nets. Ce petit shader recompose une image en BLOCS
# de `bloc` pixels (chaque bloc prend la couleur de son centre) : les contours deviennent nets, les dégradés se simplifient, et tout
# le jeu parle la même langue. 2 = très léger (décor), 3 = un peu plus marqué (héros, ~ la taille des pixels des habitants).
# Pour tout remettre lisse : PIXEL_DECOR = false (décor) ou PIXEL_HEROS = 0.0 (player.gd).
const PIXEL_DECOR := true
const BLOC_DECOR := 2.0
const SHADER_PIXEL := """
shader_type canvas_item;
uniform float bloc = 2.0;
varying vec4 teinte;
void vertex() {
	teinte = COLOR;   // la couleur de modulation (transparence, teinte...) est conservée
}
void fragment() {
	vec2 taille = vec2(textureSize(TEXTURE, 0));   // taille réelle de l'image (HD), pas sa taille « jeu »
	vec2 origine = floor(UV * taille / bloc) * bloc;   // coin du bloc qui contient ce point
	vec3 somme = vec3(0.0);
	float alpha = 0.0;
	for (int i = 0; i < 3; i++) {
		for (int j = 0; j < 3; j++) {
			vec4 c = textureLod(TEXTURE, (origine + (vec2(float(i), float(j)) + 0.5) / 3.0 * bloc) / taille, 0.0);
			somme += c.rgb * c.a;   // moyenne pondérée par la transparence : un contour fin reste un contour, les bords ne bavent pas
			alpha += c.a;
		}
	}
	COLOR = teinte * vec4(somme / max(alpha, 0.0001), alpha / 9.0);
}
"""
static var _materiels_pixel := {}


static func materiel_pixel(bloc: float) -> ShaderMaterial:
	if not _materiels_pixel.has(bloc):
		var shader := Shader.new()
		shader.code = SHADER_PIXEL
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("bloc", bloc)
		_materiels_pixel[bloc] = m
	return _materiels_pixel[bloc]


# Recompose une image HD en gros pixels nets (voir plus haut). Sans effet si l'image a déjà un matériau à elle.
static func pixeliser(n: CanvasItem, bloc := BLOC_DECOR) -> void:
	if PIXEL_DECOR and bloc > 0.0 and n.material == null:
		n.material = materiel_pixel(bloc)


# Lisse (filtre linéaire + mipmaps) toutes les images HD posées sous `racine` (le reste du jeu garde ses pixels nets).
static func lisser_hd(racine: Node) -> void:
	for n in racine.get_children():
		if n is Sprite2D and est_hd(n.texture):
			n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			pixeliser(n)
		if n.get_child_count() > 0:
			lisser_hd(n)


func _image(nom: String) -> Texture2D:
	if not _cache.has(nom):
		var hd := charger_hd(nom)
		if hd != null:
			_cache[nom] = hd
			return hd
		var chemin := DOSSIER + nom + ".png"
		var tex = load(chemin) if ResourceLoader.exists(chemin) else null
		if tex == null:
			# Image pas encore importée par Godot : on la lit directement dans le fichier
			var img := Image.load_from_file(ProjectSettings.globalize_path(chemin))
			if img != null:
				tex = ImageTexture.create_from_image(img)
			else:
				push_error("Ecran : image introuvable " + chemin)
		_cache[nom] = tex
	return _cache[nom]


# Pose une image à la position donnée (coin haut-gauche) et la renvoie.
func _poser(nom: String, pos: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _image(nom)
	if est_hd(sprite.texture):
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pixeliser(sprite)
	sprite.centered = false
	sprite.position = pos
	add_child(sprite)
	return sprite


# Rectangle de couleur unie (ombres, passages).
func _poser_rect(pos: Vector2, taille: Vector2, couleur: Color) -> void:
	var r := ColorRect.new()
	r.color = couleur
	r.size = taille
	r.position = pos
	add_child(r)




# Habitants : une ligne par personnage (voir pnj.gd)
func _poser_pnjs() -> void:
	for ligne in pnjs:
		var parties := ligne.split("|")
		var tete := parties[0].strip_edges().split(" ")
		if not parties.size() in [3, 4] or tete.size() != 4:
			push_warning("Ecran : habitant mal écrit : " + ligne)
			continue
		# La partie texte peut contenir plusieurs VERSIONS séparées par « ## » (la première dont la condition est vraie est dite) :
		#   "[drapeau] phrase // phrase >> autre_drapeau ## [!drapeau] phrase ## phrase par défaut"
		#   [drapeau] = seulement si ce drapeau est levé ; [!drapeau] = seulement s'il ne l'est PAS ; sans crochets = par défaut.
		#   ">> nom" à la fin d'une version : ce drapeau est levé (en silence) quand la conversation se termine.
		var versions: Array = []
		for bloc in parties[2].split("##"):
			bloc = bloc.strip_edges()
			var condition := ""
			if bloc.begins_with("["):
				condition = bloc.substr(1, bloc.find("]") - 1).strip_edges()
				bloc = bloc.substr(bloc.find("]") + 1).strip_edges()
			var pose := ""
			if ">>" in bloc:
				pose = bloc.get_slice(">>", 1).strip_edges()
				bloc = bloc.get_slice(">>", 0).strip_edges()
			var texte := PackedStringArray()
			for phrase in bloc.split("//"):
				texte.append(phrase.strip_edges())
			versions.append({"condition": condition, "texte": texte, "pose": pose})
		var pnj := Pnj.new()
		pnj.position = Vector2(int(tete[1]) * TUILE + 8, int(tete[2]) * TUILE + 13)
		add_child(pnj)
		pnj.fixe = tete[3].ends_with("!")   # « haut! » : un garde qui reste à son poste
		pnj.initialiser(tete[0], parties[1].strip_edges(), versions, tete[3].trim_suffix("!"), grille)
		if parties.size() == 4:
			pnj.minijeu = parties[3].strip_edges()


# Cette case de passage est-elle une porte de maison FERMÉE (on ne doit pas pouvoir marcher dessus) ? Redéfini par exterieur.gd.
func _porte_fermee(_case: Vector2i) -> bool:
	return false


# Passages : une petite zone sur la case ; quand le joueur y entre -> changement d'écran (signal Etat.passage)
func _poser_passages() -> void:
	_poser_panneaux()
	for ligne in passages:
		var m := ligne.split(" ", false, 2)
		if m.size() < 3:
			push_warning("Ecran : passage mal écrit : " + ligne)
			continue
		var zone := Area2D.new()
		zone.collision_layer = 0
		zone.collision_mask = 1
		zone.position = Vector2(int(m[0]) * TUILE + 8, int(m[1]) * TUILE + 8)
		if _porte_fermee(Vector2i(int(m[0]), int(m[1]))):
			zone.position.y += TUILE   # porte fermée = case SOLIDE : le message se déclenche juste devant elle
		var forme := RectangleShape2D.new()
		forme.size = Vector2(10, 8)
		var collision := CollisionShape2D.new()
		collision.shape = forme
		zone.add_child(collision)
		add_child(zone)
		if m[2].begins_with("$stele"):   # une stèle-patte (parvis) : "$stele_g" ou "$stele_d" ; on y dépose le symbole d'une aile (en montant vers elle)
			var cote_stele := "droite" if m[2].begins_with("$stele_d") else "gauche"
			zone.body_entered.connect(func(corps): if corps.is_in_group("joueur"): Etat.stele_touchee.emit(cote_stele))
		elif m[2].begins_with("?"):   # porte fermée tant qu'un drapeau n'est pas levé : "?drapeau Ecran dx dy" (ex. la maison achetée)
			var d := m[2].substr(1).split(" ")
			if d.size() >= 4:
				var drapeau_porte := d[0]
				var cible_porte := d[1]
				var case_porte := Vector2i(int(d[2]), int(d[3]))
				zone.body_entered.connect(func(corps):
					if corps.is_in_group("joueur"):
						if Etat.est(drapeau_porte):
							Etat.passage_texte = ""
							Etat.passage.emit(cible_porte, case_porte)
						else:
							Etat.annoncer("C'est fermé à clé : cette maison ne t'appartient pas encore."))
		elif m[2].begins_with("$records"):   # tableau d'honneur : records et rubans des mini-jeux
			zone.body_entered.connect(func(corps): if corps.is_in_group("joueur"): Etat.annoncer(Etat.texte_records()))
		elif m[2].begins_with("!"):
			var texte := m[2].substr(1).strip_edges()
			zone.body_entered.connect(func(corps): if corps.is_in_group("joueur"): Etat.annoncer(texte))
		else:
			var d := m[2].split(" ")
			var cible := d[0]
			var case := Vector2i(int(d[1]), int(d[2]))
			var message := " ".join(d.slice(3))   # texte facultatif affiché à l'arrivée
			# cible "@donjon:Ecran" ou "@village:Ecran" = changement de scène (voir world.gd::_changer_de_scene)
			zone.body_entered.connect(func(corps):
				if corps.is_in_group("joueur"):
					Etat.passage_texte = message
					Etat.passage.emit(cible, case))


# Crée le mini-jeu de l'écran (export `minijeu`)
func _poser_minijeu() -> void:
	var jeu: MiniJeu = null
	match minijeu:
		"tir": jeu = MiniTir.new()
		"oeufs": jeu = load("res://Scripts/mini_oeufs.gd").new()   # load() : marche même si Godot n'a pas encore enregistré la classe MiniOeufs
		"champ": jeu = MiniChamp.new()
	if jeu != null:
		jeu.initialiser(self)
		add_child(jeu)


# Un panneau (lettre `n`) affiche `texte_panneau` quand le héros s'en approche (zone un peu plus large que sa case).
func _poser_panneaux() -> void:
	if texte_panneau == "":
		return
	for y in layout.size():
		for x in layout[y].length():
			if layout[y][x] != "n":
				continue
			var zone := Area2D.new()
			zone.collision_layer = 0
			zone.collision_mask = 1
			zone.position = Vector2(x * TUILE + 8, y * TUILE + 8)
			var forme := RectangleShape2D.new()
			forme.size = Vector2(30, 30)
			var collision := CollisionShape2D.new()
			collision.shape = forme
			zone.add_child(collision)
			add_child(zone)
			var texte := texte_panneau
			zone.body_entered.connect(func(corps): if corps.is_in_group("joueur"): Etat.annoncer(texte))
