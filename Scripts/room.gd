extends Ecran
class_name Room
const Braises := preload("res://Scripts/braises.gd")   # chargé directement (pas besoin du cache des classes de l'éditeur)
# Une SALLE DE DONJON (voir ecran.gd pour ce qui est commun avec les écrans extérieurs).
# Une salle de 25x14 tuiles de 16 px (= 400x224, la taille de l'écran).
# Le plan de la salle est écrit en texte dans `layout` :
#   #  = mur (bloque le joueur)       .  = sol
#   T  = sol avec tapis               B  = brasero (bloque)
#   S  = statue de chevalier (bloque) O  = statue d'oiseau (bloque)
#   V  = pot cassable à coups de lance (bloque tant qu'il est entier)
#   P  = plaque de pression orange (sol, ne bloque pas)   F = dalle à flèches (sol)
#   X  = bloc à pousser (sur le sol)  D = porte fermée (s'ouvre quand `drapeau_porte` est levé)
#   G  = plume dorée à ramasser (lève `drapeau_gemme`)
#   K  = cristal à frapper à la lance (lève `drapeau_cristal`)
#   L  = brasero à allumer à la lance, dans une salle `sombre` (voir `drapeau_braseros`)
#   l  = FOYER (salle `braseros_feu`) : brasero allumé en permanence, un coup de lance enflamme la lance quelques secondes
#   w  = flaque d'eau (ne bloque pas) : y entrer avec la lance enflammée l'éteint
#   x  = PALISSADE de bois (bloque) : une lance enflammée y met le feu, la flamme gagne les palissades voisines, tout part en cendres (voir barricade.gd)
#   P  = bouton de sol : s'enfonce quand un bloc est dessus (voir `drapeau_plaque`)
#   1 à 5 = cloche à frapper à la lance (le chiffre = sa note, 1 = la plus grave)
#   C  = statue du coq chanteur : frappée, elle joue la `melodie` de la salle
#   R  = soleil incrusté dans le mur : le rayon de lumière part de là (vers la seule case de sol voisine)
#   M  = miroir « / »   N = miroir « \\ » : un coup de lance le fait pivoter ; le rayon rebondit dessus
#   Y  = réceptacle du rayon (lève `drapeau_rayon`)   W = fragment d'aile à ramasser (lève `drapeau_gemme`)
#   H  = porte fermée qui s'ouvre avec `drapeau_porte2` (une 2e porte dans la même salle)
#   ^ v < > = sentinelle (statue de garde) qui regarde dans cette direction (voir `periodes_sentinelles`)
#   o  = plot ORANGE (levé au départ)   u = plot BLEU (baissé au départ). Dans une salle à plots,
#        le cristal K est un commutateur : chaque coup de lance inverse les plots (voir plot.gd).
#   z  = dalle de couleur : chaque pas la retourne (rouge <-> bleue). Toutes bleues = `drapeau_fragile` (voir dalle.gd).
#        Si `motif_dalles` est rempli : il faut au contraire reproduire ce DESSIN (cases listées bleues, les autres rouges).
#   m  = stèle du MOTIF : le dessin à reproduire, gravé en petites cases (voir tableau_motif.gd)
#   Q  = coffre (un coup de lance l'ouvre, lève `drapeau_coffre` ; ex. une clé)      J = levier (lève `drapeau_levier`)
#   E  = porte à serrure (porte de bois) : s'ouvre si le joueur la touche avec la clé `drapeau_cle` (lève `drapeau_serrure`)
#   Z  = pics qui sortent du sol en boucle (sortis = retour à `retour`)              ~ = eau (bloque)
#   k  = pilier givré (solide)   c = statue prise dans la glace (solide) : obstacles des salles de glace
#   p  = marque GELÉE (comme P, mais c'est de la glace : un bloc qui glisse ne s'y arrête pas tout seul)
#   i  = GLACE : le joueur (et un bloc poussé) glisse tout droit jusqu'à un obstacle ou jusqu'au sol normal
#        (un plot baissé n'est pas de la glace : on s'arrête dessus). R = retour au début de la salle.
#   r  = départ du REFLET (double fantôme aux gestes inversés gauche/droite, voir reflet.gd) ; il appuie aussi sur les boutons P
#   a  = dalle du reflet : quand TOUTES sont occupées en même temps (par le joueur ou le reflet) -> `drapeau_reflet`
#   h  = SABLIER (plume D4, voir sablier.gd) : un coup de lance retient l'instant ; quand le sable est écoulé (ou au 2e coup),
#        les blocs, les plots et les trous REVIENNENT à cet instant, mais pas le joueur. Dans une salle à sablier, les boutons P
#        retiennent les plots (orange baissés, bleus levés) TANT QU'UN BLOC est dessus. Réussie = `drapeau_sortie`.
# Portes : un groupe 3x2 sur le mur du HAUT = arche animée (herse, ou bois pour E) ; 3x1 dans un mur intérieur
# = herse basse ; les autres (bas, côtés) gardent l'ancienne grille.
# Une ouverture dans le mur du bord = une porte vers la salle voisine.
# Les graphismes sont les petites images de Assets/Gemini/tuiles/ (voir Outils/traiter_gemini.py).


# Caractères qui bloquent le joueur (en plus des murs)
# Décor de donjon isolé : lettre -> image (solide : & $ @ * =, traversable : % }).
const DECOR_DONJON := {"%": "dj_os", "&": "dj_gravats", "$": "dj_tonneau", "@": "dj_colonne", "*": "dj_etagere", "=": "dj_bougies", "}": "dj_sac"}
const SOLIDES := "#SOBR~Imkc&$@*=!"
# Épaisseur des murs du bord (en tuiles)
const EPAISSEUR := 2
# Son d'une fausse note (pack Ninja Adventure)
const SON_ERREUR := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Cancel.wav"
# Regard des sentinelles : un CÔNE de vision (portée en cases, demi-ouverture en radians) et ses couleurs
const PORTEE_REGARD := 7
const DEMI_ANGLE := 0.4538   # 26 degrés (en radians)
const RAYONS_CONE := 24   # nombre de rayons lancés pour dessiner le cône (plus = plus lisse)
const COULEUR_REGARD := Color(1.0, 0.9, 0.45, 0.42)   # près de l'œil (le bout du cône est plus transparent)
const COULEUR_REPERE := Color(1.0, 0.2, 0.15, 0.55)
const PORTEE_FLAMME := 9.0    # une flamme n'attire que les sentinelles à moins de 9 cases (elles la voient)
const PORTEE_BRUIT := 11.0    # un bruit n'est entendu que par les sentinelles à moins de 11 cases
const DELAI_REFORME := 1.5   # secondes après la fin du bruit avant qu'un pot sonore brisé se reforme
const PREAVIS_BRUIT := 0.9   # le cône clignote pendant les dernières secondes du bruit : les gardes vont se retourner
# Colonnes (en tuiles) des torches et des bannières sur le mur du haut
const COLONNES_TORCHES := [4, 20]
const COLONNES_BANNIERES := [7, 17]
const COLONNES_NICHES := [9, 14]   # niches voûtées à barreaux (2 colonnes de large) : donnent du relief au mur du haut
# Images animées (pack donjon Craftpix, voir Outils/traiter_pack_donjon.py). Le brasero fait 20x26 :
# sa case de 16x16 est en bas au centre, d'où le décalage.
const BRASERO := ["brasero_1", "brasero_2", "brasero_3", "brasero_4", "brasero_5", "brasero_6"]
const TORCHE := ["torche_1", "torche_2", "torche_3", "torche_4", "torche_5", "torche_6"]
const DECALAGE_BRASERO := Vector2(-2, -10)
const HAUTEUR_RAYON := -4.0   # le rayon est dessiné 4 px au-dessus du centre des cases (= centre du verre des miroirs, voir miroir.gd)

# Énigmes : noms de drapeaux (voir etat.gd). Vide = rien.
@export var fond_image := ""      # salle dont le sol et les murs sont UNE image peinte (Assets/Gemini/tuiles/<nom>.png, 400x224) : formes non carrées (éventail du vestibule du donjon final) ; le plan sert aux collisions
@export var drapeau_plumes_gravees := ""   # quand ce drapeau est levé (la plume de cette colonne est ramassée), les plumes gravées deviennent dorées
@export var fenetres := false      # fenêtres en arche dans le mur du haut (épines = le rempart de la façade)
@export var plumes_gravees := 0   # nombre de plumes de pierre gravées dans le mur du haut (= numéro de la plume : 1 à 5, comme sur le HUD) ; 0 = aucune
@export var ciel_etoile := false   # (avec ciel_ouvert) murs en CRÉNEAUX et CIEL ÉTOILÉ au-delà des remparts au lieu de briques pleines (arène du boss)
@export var ciel_ouvert := false   # salle SANS TOIT (cour du château, couloirs de la queue) : ombres de nuages, oiseaux, lumière de lune, feuilles (Scripts/ciel_ouvert.gd)
@export var drapeau_plaque := ""   # levé quand TOUTES les plaques P portent un bloc
@export var reponses := PackedStringArray()   # devinette : lignes "x y mot" (tablettes-réponses frappées à l'épée ; x et y en cases, fractions permises)
@export var reponses_peintes := false          # vrai : les stèles sont PEINTES dans le fond (fond_image) : on n'écrit que le mot au-dessus
@export var monstres_blessent := false   # salles de la force (Forteresse) : les monstres retirent des cœurs ; plus de cœurs = retour au début de la salle
@export var tunnels := PackedStringArray()     # fond peint : passages de côté "x0 y0 x1 y1 o|e" (cases ; o = vers l'ouest) : le héros s'y efface (world.gd)
@export var feux_peints := PackedStringArray() # fond peint : flammes de l'image "x y genre" (pixels ; o = feu orange, b = feu bleu, v = vitrail) -> lueur qui vacille (+ braises)
@export var bonne_reponse := 0                # index (0, 1...) de la bonne tablette ; elle lève `drapeau_porte`
@export var ennemis := PackedStringArray()   # salle de COMBAT (fin de la Forteresse) : lignes "type x y" ; les battre tous lève `drapeau_ennemis` (aucun dégât : un coup te ramène au début de la salle)
@export var drapeau_ennemis := ""
@export var voie_si_entree := ""   # « force » ou « sagesse » : la 1re fois qu'on entre ici, c'est le CHOIX de la voie (drapeau voie_force / voie_sagesse, le 1er choix compte)
@export var discours := PackedStringArray()   # parole prononcée automatiquement à la 1re visite (boîte de dialogue) : lignes de texte
@export var nom_discours := ""
@export var drapeau_porte := ""    # les portes D de cette salle s'ouvrent quand ce drapeau est levé
@export var drapeau_gemme := ""    # levé quand on ramasse la plume G de cette salle
@export var drapeau_cristal := ""  # levé quand on frappe le cristal K de cette salle
@export var drapeau_braseros := "" # levé quand TOUS les braseros L sont allumés en même temps
@export var duree_braseros := 14.0 # secondes avant qu'un brasero L s'éteigne
@export var braseros_feu := false   # mode « lance enflammée » : les braseros L ne s'allument qu'avec une lance enflammée (au contact d'un foyer `l` ou d'un brasero déjà allumé)
@export var chemin_braseros: PackedStringArray   # mode « tête de coq » : cases "x y" des braseros L DANS L'ORDRE où il faut les allumer (vide = mode normal)
@export var duree_chemin := 24.0   # mode chemin : secondes pour allumer toute la série avant que tout s'éteigne
@export var melodie := ""          # notes à rejouer sur les cloches, dans l'ordre (ex. "132")
@export var drapeau_melodie := ""  # levé quand on a rejoué toute la mélodie sans faute
# Sentinelles : temps (s) entre deux quarts de tour de chaque sentinelle, dans l'ordre de lecture du plan
# (de gauche à droite, de haut en bas). 0 ou absent = elle ne tourne pas.
@export var periodes_sentinelles: PackedFloat32Array
@export var retour := Vector2.ZERO   # où un garde ramène le joueur repéré (position dans le monde)
@export var drapeau_repos := ""      # quand ce drapeau est levé, les sentinelles ne surveillent plus
@export var duree_sablier := 8.0     # secondes de sable : après ce temps, tout revient à l'instant retenu (lettre `h`)
@export var drapeau_sortie := ""     # levé quand le joueur atteint la rangée `rangee_sortie` (ou plus haut) : la salle est réussie
@export var rangee_sortie := -1
@export var colonne_pont := -1       # salle à sablier réussie : un pont de pierre rebouche le gouffre dans cette colonne (on peut revenir)
@export var duree_bruit := 3.0      # secondes pendant lesquelles les sentinelles fixent un pot sonore brisé (lettre `U`)
@export var drapeau_porte2 := ""     # les portes H de cette salle s'ouvrent quand ce drapeau est levé
@export var drapeau_rayon := ""      # levé quand le rayon de lumière touche le réceptacle Y
@export var chanteur_au_soleil := false   # la statue du coq ne chante que si le rayon l'éclaire
@export var drapeau_fragile := ""    # levé quand TOUTES les dalles de couleur z sont bleues (ou quand le motif est reproduit)
@export var motif_dalles := PackedStringArray()   # "x y" : cases qui doivent être BLEUES (les autres rouges) ; vide = tout bleu
@export var drapeau_coffre := ""     # levé quand on ouvre le coffre Q
@export var texte_coffre := "Tu as trouvé une petite clé !"
@export var drapeau_levier := ""     # levé quand on bascule le levier J
@export var drapeau_cle := ""        # la clé qui ouvre les portes à serrure E de cette salle
@export var drapeau_serrure := ""    # levé quand une porte E est ouverte (elle s'ouvre avec ce drapeau)
@export var periode_pics := 2.4      # durée d'un cycle des pics Z (secondes)
# PICS « DOUX » (salle 3c) : chaque BANDE de pics (groupe de cases Z voisines) sort d'un bloc, une bande sur deux décalée d'un demi-cycle ;
# un bloc poussé dans une bande la COINCE (elle ne sort plus) ; des pics sortis renvoient seulement sur la dernière case sûre (rien n'est remis à zéro).
@export var pics_doux := false
@export var trou_interrupteur := ""   # "x y" : un trou `q` avec un interrupteur au fond ; un bloc qui y tombe fait rentrer pour de bon les pics fixes (salle 3c)
@export var colonnes_pics_fixes := PackedInt32Array()   # colonnes où les pics restent TOUJOURS sortis (un mur de pics : seul un bloc peut les écraser)
@export var drapeau_reflet := ""     # levé quand toutes les dalles du reflet `a` sont occupées en même temps
@export var sol_style := ""           # sol propre à la salle : claire, suie, notes, nuit, gris, doree (images sol_<style>*, Outils/traiter_lot4.py) ; vide = sol gris-bleu commun
@export var emblemes_tapis := PackedStringArray()   # "x y" = coin haut-gauche d'un emblème de coq 3x3 posé sur un tapis
@export var niches := true           # niches voûtées à barreaux dans le mur du haut (faux = mur nu : évite de confondre avec une herse)
# CHEMIN DE RUNES (énigme sans texte) : cases "x y" d'une ligne de runes gravées au sol, DANS L'ORDRE (du mécanisme vers la porte).
# Quand `drapeau_runes` est levé, l'énergie court d'une rune à l'autre (elles se remplissent d'or), PUIS les portes s'ouvrent.
@export var chemin_runes: PackedStringArray
@export var drapeau_runes := ""
@export var aide_etapes := PackedStringArray()   # AIDE GUIDÉE : la solution de l'énigme en étapes (voir aide_guidee.gd pour la liste des mots) ; écrite par les générateurs d'ailes

# Lueur des flammes (texture et matériau partagés par toutes les lumières)
static var _tex_lumiere: GradientTexture2D
static var _mat_lumiere: CanvasItemMaterial

# Éléments animés : chaque entrée = { "sprite", "images", "decalage" }
var _animes: Array[Dictionary] = []
var _temps := 0.0
var _lumieres: Array[Sprite2D] = []
# Ce qui occupe une case : { Vector2i : noeud } (pots, blocs, portes). Sert à savoir si une case est libre.
var _occupe := {}
var _blocs: Array[Bloc] = []
var _plaques: Array[Vector2i] = []
var _braseros: Array[Brasero] = []
var _barricades := {}      # { case : Barricade } palissades à brûler (lettre x)
var _flaques := {}         # { case : vrai } flaques d'eau (éteignent la lance enflammée)
var _ordre := 0            # mode chemin : combien de braseros sont déjà allumés dans l'ordre
var _t_chemin := 0.0       # mode chemin : temps écoulé depuis le premier brasero
var _echec_t := 0.0        # mode chemin : l'éclair rouge après une erreur
var _calque_chemin: Node2D
var _marques_vides := {}   # { case : vrai } marques encore libres : elles pulsent pour attirer l'oeil
var _boutons := {}   # { case : Sprite2D } image de chaque bouton (relevé / enfoncé)
var _portes: Array[Porte] = []
var _portes2: Array[Porte] = []
# Rayon de lumière
var _source := Vector2i(-1, -1)   # case du soleil R (-1 = pas de rayon dans cette salle)
var _dir_source := Vector2i.RIGHT
var _miroirs := {}                # { case : Miroir }
var _cible: Cible
var _case_cible := Vector2i(-1, -1)
var _case_chanteur := Vector2i(-1, -1)
var _points_rayon := PackedVector2Array()   # le trajet du rayon (centres des cases), pour le dessin
var _calque_rayon: Node2D
var _lumieres_rayon: Array[PointLight2D] = []
var _statue_au_soleil := false
var _chanteur: Chanteur
var aide: AideGuidee   # aide guidée de la salle (si `aide_etapes` est renseigné)
var _interrupteur: Dictionary = {}   # trou à interrupteur : {case, sprite}
var _a_pivot := false       # la salle a un pivot (lettre !) : elle bascule
var _pivot_en_cours := false
var _pont_fini := false     # une colonne du gouffre est entièrement rebouchée : le pont est acquis (sauvegardé, plus remis à zéro)
var _etait_visitee := false # la caméra était dans cette salle à l'image précédente
var _eaux_a_combler := {}   # { case : {corps, pont} } eau « q » qu'un bloc comble
var _cloches := {}         # { note (int) : Cloche }
var _progression := 0      # combien de notes de la mélodie ont déjà été rejouées
var _en_chant := false     # vrai pendant que la statue chante
var _sentinelles: Array[Sentinelle] = []
var _cones: Array[PackedVector2Array] = []   # un cône par sentinelle : [œil, puis les bouts des rayons]
var _cones_clignotent: Array[bool] = []      # vrai si la sentinelle va bientôt tourner
var _calque_regards: Node2D   # dessine les cônes AU-DESSUS de l'obscurité (dans un CanvasLayer)
var _pots_sonores: Array[Vector2i] = []   # cases des pots sonores (pour les remettre en place quand la salle recommence)
var _bruit_reste := 0.0                   # secondes restantes pendant lesquelles les sentinelles regardent vers le bruit
var _bruit_case := Vector2i.ZERO          # où le bruit a été fait
var _flamme_vue := false      # le message « la flamme attire le regard » n'est montré qu'une fois
var _repere := false       # le joueur vient d'être repéré (on attend que le garde le ramène)
var _plots: Array[Plot] = []
var _commutateurs: Array[Cristal] = []
var _orange_leves := true  # vrai = les plots orange bloquent, les bleus sont baissés
var _dalles := {}          # { case : Dalle } dalles de couleur
var _tableau: TableauMotif   # stèle du motif (lettre m), s'il y en a une
var _case_pied := Vector2i(-1, -1)   # case où le joueur avait les pieds à l'image précédente
var _portes_cle: Array[Porte] = []
var _pics := {}            # { case : Pics }
var _pique := false        # le joueur vient d'être touché par des pics (on attend le retour)
var _chargement := true    # vrai pendant _ready : les portes déjà ouvertes s'ouvrent sans bruit
var _a_glace := false      # la salle contient de la glace (lettre i)
var _case_reflet := Vector2i(-1, -1)   # départ du reflet (lettre r) ; -1 = pas de reflet
var _reflet: Reflet
var _plots_baisses := false  # salle du SABLIER réussie : tous les plots baissés pour de bon
var _dalles_reflet := {}   # { case : Sprite2D }
var _sablier: Sablier      # le sablier de la salle (lettre h), s'il y en a un
var _instant := {}         # l'instant retenu par le sablier : {"orange": bool, "blocs": [{bloc, case, tombe}]}
var _fantomes: Array[Sprite2D] = []   # copies violettes des blocs, là où ils reviendront
var _calque_temps: Node2D  # cercles violets sur les plots qui vont changer
var _temps_resolu := false # salle du sablier réussie
var _retours_en_attente := []   # blocs qui n'ont pas pu revenir (le joueur était sur leur case) : ils reviennent dès qu'il s'en va
var _etait_courante := false


# Une sortie vers une autre scène (ex. le vestibule de la Forteresse vers le village) : la lumière du jour entre par la porte,
# pour que le joueur voie qu'on peut ressortir par là. Un halo doré qui respire, au bord de l'écran, sur les cases du passage.
func _poser_lueur_sortie() -> void:
	var cases: Array[Vector2i] = []
	for ligne in passages:
		var m := ligne.split(" ", false, 3)
		if m.size() >= 3 and m[2].begins_with("@"):
			cases.append(Vector2i(int(m[0]), int(m[1])))
	if cases.is_empty():
		return
	var mini := Vector2(cases[0]) ; var maxi := Vector2(cases[0])
	for c in cases:
		mini = mini.min(Vector2(c)) ; maxi = maxi.max(Vector2(c))
	var bas := maxi.y >= 13
	var degrade := Gradient.new()
	degrade.set_color(0, Color(1.0, 0.92, 0.7, 0.0))
	degrade.set_color(1, Color(1.0, 0.9, 0.62, 1.0))
	var tex := GradientTexture2D.new()
	tex.gradient = degrade
	tex.width = 8
	tex.height = 64
	tex.fill_from = Vector2(0.5, 0.0) if bas else Vector2(0.5, 1.0)
	tex.fill_to = Vector2(0.5, 1.0) if bas else Vector2(0.5, 0.0)
	var lueur := Sprite2D.new()
	lueur.texture = tex
	lueur.centered = false
	var largeur := (maxi.x - mini.x + 1.0) * TUILE + 8.0
	var hauteur := 4.0 * TUILE
	lueur.scale = Vector2(largeur / 8.0, hauteur / 64.0)
	lueur.position = Vector2(mini.x * TUILE - 4.0, (maxi.y + 1.0) * TUILE - hauteur if bas else mini.y * TUILE)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lueur.material = mat
	lueur.z_index = 5
	add_child(lueur)
	var t := lueur.create_tween().set_loops()
	t.tween_property(lueur, "modulate:a", 0.55, 1.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(lueur, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	# grains de lumière qui entrent par la porte
	var grains := CPUParticles2D.new()
	grains.amount = 16
	grains.lifetime = 2.2
	grains.position = Vector2((mini.x + maxi.x + 1.0) * 0.5 * TUILE, (maxi.y + 1.0) * TUILE if bas else mini.y * TUILE)
	grains.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	grains.emission_rect_extents = Vector2(largeur * 0.5, 2)
	grains.direction = Vector2(0, -1) if bas else Vector2(0, 1)
	grains.spread = 15.0
	grains.gravity = Vector2.ZERO
	grains.initial_velocity_min = 6.0
	grains.initial_velocity_max = 14.0
	grains.scale_amount_min = 0.8
	grains.scale_amount_max = 1.4
	grains.color = Color(1.0, 0.95, 0.75, 0.7)
	grains.material = mat
	grains.z_index = 5
	add_child(grains)


func _ready() -> void:
	# On place la salle à sa case de la grille (chaque case = une salle entière)
	position = Vector2(grille * TAILLE_SALLE)
	modulate = teinte  # ne teinte que cette salle (le joueur est ailleurs dans la scène)
	_creer_decor()
	_creer_collisions()
	_poser_passages()   # sorties vers un autre écran / une autre scène (ex. la porte du vestibule du donjon final vers le village)
	_poser_lueur_sortie()
	Etat.drapeau_change.connect(_sur_drapeau)
	for d in [drapeau_porte, drapeau_porte2, drapeau_serrure]:
		if Etat.est(d):
			_sur_drapeau(d)  # drapeau déjà levé : les portes sont ouvertes d'emblée, sans bruit
	if drapeau_porte != "" and Etat.est(drapeau_porte):
		for b in _barricades.values():
			b.finir_instantane()   # salle déjà résolue : les palissades sont déjà en cendres
	_chargement = false
	if _cible != null and Etat.est(drapeau_rayon):
		_cible.allumer()
	if Etat.est(drapeau_melodie):
		for cloche in _cloches.values():
			cloche.dorer()
	_preparer_motif()
	if not aide_etapes.is_empty():
		aide = AideGuidee.new()
		add_child(aide)
		aide.initialiser(self, aide_etapes)
	if _sablier != null:
		_maj_poids()     # au chargement (sans onde) : un bloc posé d'emblée sur un bouton baisse les plots
		if Etat.est(drapeau_sortie):
			_resoudre_temps(true)
	if Etat.est(drapeau_fragile):
		for dalle in _dalles.values():
			dalle.valider(false)


# Motif des dalles (plume D2b) : chaque dalle sait si elle doit finir bleue ou rouge ; la stèle du motif connaît le champ.
func _preparer_motif() -> void:
	if motif_dalles.is_empty() or _dalles.is_empty():
		return
	var motif := {}
	for t in motif_dalles:
		var p := t.split(" ")
		motif[Vector2i(int(p[0]), int(p[1]))] = true
	var mini := Vector2i(999, 999)
	var maxi := Vector2i(-1, -1)
	for c in _dalles:
		_dalles[c].cible_bleue = motif.has(c)
		mini = Vector2i(mini.x if mini.x < c.x else c.x, mini.y if mini.y < c.y else c.y)
		maxi = Vector2i(maxi.x if maxi.x > c.x else c.x, maxi.y if maxi.y > c.y else c.y)
	if _tableau != null:
		_tableau.salle = self
		_tableau.motif = motif
		_tableau.origine = mini
		_tableau.taille = maxi - mini + Vector2i.ONE


# --- Aide guidée : questions que se pose aide_guidee.gd sur l'état de la salle -------------------------
# Le drapeau qui dit « cette salle est finie » : la plume / le fragment si la salle en donne un, sinon ce qui ouvre la porte.
func aide_drapeau_final() -> String:
	for d in [drapeau_gemme, drapeau_porte, drapeau_sortie, drapeau_serrure, drapeau_levier, drapeau_coffre]:
		if d != "":
			return d
	return ""


# Un bloc est arrivé sur la case `c` (ou le trou `c` est comblé, ou le bloc a enfoncé l'interrupteur du trou).
func aide_case_faite(c: Vector2i) -> bool:
	if _eaux_a_combler.has(c):
		return _eaux_a_combler[c]["pont"] != null
	if not _interrupteur.is_empty() and c == _interrupteur["case"]:
		return _interrupteur.get("actionne", false) or Etat.est("interr_%d_%d" % [grille.x, grille.y])
	for b in _blocs:
		if b.case == c and b.visible:
			return true
	return false


func aide_bloc_en(c: Vector2i) -> bool:
	for b in _blocs:
		if b.case == c and b.visible:
			return true
	return false


# Le bloc qui est sur le trajet « de `depart`, `n` cases dans la direction `dir` » (le plus avancé d'abord) ; null s'il n'y en a plus.
func aide_bloc_sur_chemin(depart: Vector2i, dir: Vector2i, n: int) -> Bloc:
	for k in range(n, -1, -1):
		var c := depart + dir * k
		if _eaux_a_combler.has(c) and _eaux_a_combler[c]["pont"] != null:
			continue
		for b in _blocs:
			if b.case == c and b.visible:
				return b
	return null


func aide_plot(c: Vector2i) -> Plot:
	for p in _plots:
		if p.case == c:
			return p
	return null


# Case du brasero allumé (ou du foyer) le plus proche de `cible` : là où reprendre le feu.
func aide_source_de_feu(cible: Vector2i) -> Vector2i:
	var meilleur := cible
	var d_min := INF
	for c in _occupe:
		var b := _occupe[c] as Brasero
		if b == null or not b.allume or c == cible:
			continue
		var d: float = Vector2(c).distance_to(Vector2(cible))
		if d < d_min:
			d_min = d
			meilleur = c
	return meilleur


# Anime torches et braseros en alternant leurs images.
func _process(delta: float) -> void:
	_temps += delta
	var courante := grille == Etat.salle_courante
	if courante and not _etait_visitee and (not _eaux_a_combler.is_empty() or _sablier != null or _a_pivot) and not _pont_fini and not _temps_resolu and not (_a_pivot and drapeau_porte != "" and Etat.est(drapeau_porte)):
		reinitialiser()      # comme dans les Zelda 2D : un puzzle de blocs non résolu se remet à zéro quand on quitte la salle puis qu'on y revient (évite les blocages)
	if courante and not _etait_visitee and voie_si_entree != "" and not Etat.est("voie_force") and not Etat.est("voie_sagesse"):
		Etat.noter("voie_" + voie_si_entree)   # la porte franchie détermine l'issue de l'épreuve (le Gardien s'en souviendra)
	if _etait_visitee and not courante:
		renvoyer_squelettes()   # tu as quitté la salle : les squelettes retournent sous terre
		_remettre_ennemis()     # (salle de combat non nettoyée : les monstres reviennent à leur place)
	_etait_visitee = courante
	for a in _animes:
		var images: Array = a["images"]
		a["sprite"].texture = images[int(_temps * 6.0 + a["decalage"]) % images.size()]
	if not chemin_braseros.is_empty():
		_gerer_chemin(delta)
	if not _flaques.is_empty() and grille == Etat.salle_courante:
		_surveiller_flaques()
	# Les marques encore vides pulsent doucement (« il y a quelque chose à poser ici »)
	for cellule in _boutons:
		var v := 1.0
		if _marques_vides.get(cellule, true):
			v = 1.0 + 0.45 * (0.5 + 0.5 * sin(_temps * 3.5))
		_boutons[cellule].modulate = Color(v, v, v)
	# Les lueurs vacillent doucement
	for i in _lumieres.size():
		_lumieres[i].modulate.a = 0.8 + 0.2 * sin(_temps * 7.0 + i * 1.7) * sin(_temps * 3.1 + i)
	# Les sentinelles ne surveillent que la salle où se trouve le joueur
	if not _sentinelles.is_empty() and grille == Etat.salle_courante:
		_surveiller(delta)
	if _source.x >= 0 and grille == Etat.salle_courante:
		_tracer_rayon()
	if not _dalles.is_empty() and grille == Etat.salle_courante:
		_suivre_pas()
	if not _pics.is_empty() and grille == Etat.salle_courante:
		_surveiller_pics()
	if _a_glace:
		_annoncer_glace()
	if _case_reflet.x >= 0:
		_gerer_reflet()
	if _sablier != null:
		_gerer_sablier()


# --- Chargement ---------------------------------------------------------------

# --- Décor --------------------------------------------------------------------

func _creer_decor() -> void:
	for ligne in layout:
		if ligne.contains("i"):
			_a_glace = true
	if fond_image != "":
		_poser(fond_image, Vector2.ZERO)
		_poser_feux_peints()
	for y in layout.size():
		if fond_image != "":
			break   # (le fond peint remplace les tuiles de sol et de mur)
		for x in layout[y].length():
			var pos := Vector2(x * TUILE, y * TUILE)
			if not _est_mur(x, y):
				_poser(_nom_sol(x, y), pos)
				# Case de porte (sur le bord de la salle) : sol assombri = passage
				if x < EPAISSEUR or y < EPAISSEUR or x >= layout[y].length() - EPAISSEUR or y >= layout.size() - EPAISSEUR:
					_poser_rect(pos, Vector2(TUILE, TUILE), Color(0, 0, 0, 0.35))
			else:
				_poser_mur(x, y)
	if ciel_ouvert:   # fleurs et cailloux dans l'herbe de la cour (décor, sans collision)
		for y in layout.size():
			for x in layout[y].length():
				if layout[y][x] == ";":
					var h := (x * 17 + y * 29 + x * y * 5) % 23
					if h == 0 or h == 9:
						_poser("v_fleur_rouge", Vector2(x * TUILE, y * TUILE) + Vector2(0, 1))
					elif h == 4:
						_poser("v_roche", Vector2(x * TUILE, y * TUILE) + Vector2(0, 1))
	_poser_runes()
	_poser_ombres_portees()
	_poser_objets()
	for e in emblemes_tapis:   # emblème du coq doré au centre d'un tapis
		var xy := e.split(" ")
		_poser("tapis_embleme_48", Vector2(int(xy[0]) * TUILE, int(xy[1]) * TUILE))
	_poser_portes()
	_poser_reponses()
	_poser_ennemis()
	_poser_pnjs()
	_poser_details()
	_poser_vie_gouffre()
	_poser_vie_salle()
	if layout.size() > 0 and "".join(layout).contains("i"):
		var vie_glace := VieGlace.new()
		add_child(vie_glace)
		vie_glace.initialiser(self)
	if ciel_ouvert:
		var ciel := CielOuvert.new()
		ciel.cases_etoiles = _cases_ciel
		add_child(ciel)
	if _source.x >= 0:
		_calque_rayon = Node2D.new()
		_calque_rayon.z_index = 1
		var additif := CanvasItemMaterial.new()
		additif.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD   # le rayon "éclaire" ce qu'il traverse
		_calque_rayon.material = additif
		_calque_rayon.draw.connect(_dessiner_rayon)
		add_child(_calque_rayon)


# Tuile de sol (pack donjon Craftpix) : gris-bleu uni comme dans Zelda SNES, avec de rares dalles gravées. Le calcul est fixe (pas de hasard) : une salle a toujours le même aspect.
func _nom_sol(x: int, y: int) -> String:
	if "ikcp".contains(layout[y][x]):
		# glace UNIE (Outils/traiter_glace_decor.py : pas de bordure, pas de quadrillage) ; un reflet de temps en temps
		return "glace_lisse_2" if (x * 3 + y * 5) % 11 == 0 else "glace_lisse_1"
	var h := (x * 7 + y * 13 + x * y * 3) % 37
	var lettre := layout[y][x]
	if (lettre == "P" or lettre == "X") and _salle_de_glace():   # îlot de la marque, case de départ d'un bloc (sol, pas glace) : dalle enneigée
		return "sol_neige"
	if ciel_etoile and lettre == ".":   # cour du château : dalles de pierre claire et chaude, joints décalés (Outils/fabriquer_sol_corps.py)
		return "sol_dalle_cour" + ["", "_b", "", "_c", "_b", ""][(x + y * 2 + h) % 6]
	if lettre == "," or lettre == ";":   # donjon final : terre battue de la queue, herbe de la cour (Outils/fabriquer_sol_corps.py)
		var base := "sol_terre" if lettre == "," else "sol_herbe"
		return base + ("" if h % 3 else ("_b" if h % 2 else "_c"))
	if sol_style != "" and lettre != "i":   # sol de plume : dalle de base (retournée une case sur deux) + 2 variantes rares
		var base_style := "sol_" + sol_style
		if h == 0 or h == 18:
			return base_style + "_c"
		if h == 9 or h == 27:
			return base_style + "_d"
		return base_style + ("_b" if (x + y) % 2 == 0 else "")
	if h == 0:
		return "sol_plat_c"
	if h == 18:
		return "sol_plat_d"
	return "sol_plat"


# MUR (vue de 3/4, comme dans Zelda SNES) :
# - un mur avec du sol juste EN DESSOUS montre sa FACE de briques (`mur_face_bas`), et le mur juste
#   au-dessus de cette face aussi (`mur_face_haut`) : le mur du haut de la salle fait 2 rangées de briques ;
# - les autres murs sont vus DE DESSUS : sombres, avec un rebord de briques du côté du sol ;
# - un mur isolé d'une seule case est un petit pilier (`pilier`, 8 px plus haut que sa case).
# Images : Outils/traiter_pack_donjon.py.
var _piliers := {}                     # case -> Sprite2D des petits piliers (le rayon de soleil y laisse une brûlure dorée)
var _pilier_brule := Vector2i(-99, -99)  # le pilier sur lequel le rayon s'arrête en ce moment
var _cases_ciel: Array[Vector2] = []   # cases de ciel étoilé (étoiles qui scintillent : ciel_ouvert.gd)


func _nom_ciel(x: int, y: int) -> String:
	return "ciel_nuit_" + ["a", "b", "c", "a", "b"][(x * 5 + y * 11) % 5]


func _face_bas(x: int, y: int) -> bool:
	return _est_mur(x, y) and y + 1 < layout.size() and _est_sol(x, y + 1)


func _poser_mur(x: int, y: int) -> void:
	var pos := Vector2(x * TUILE, y * TUILE)
	if not (_est_mur(x - 1, y) or _est_mur(x + 1, y) or _est_mur(x, y - 1) or _est_mur(x, y + 1)):
		_poser(_nom_sol(x, y), pos)
		_piliers[Vector2i(x, y)] = _poser("pilier", pos - Vector2(0, _image("pilier").get_height() - TUILE))   # pilier Gemini (dépasse vers le haut)
		return
	var bas := _face_bas(x, y)
	if bas or (_face_bas(x, y + 1) and _est_mur(x, y - 1)):
		var nom := "mur_face_bas" if bas else "mur_face_haut"
		if not _est_mur(x - 1, y):
			nom += "_g"   # bout gauche de la face
		elif not _est_mur(x + 1, y):
			nom += "_d"   # bout droit
		if bas:
			_poser("sol_plat", pos)   # le bas de la face est transparent (ombre portée sur le sol)
		if ciel_etoile and nom == "mur_face_haut" and y == 0:
			_poser(_nom_ciel(x, y), pos)   # créneaux : entre les merlons on voit le ciel
			_cases_ciel.append(pos)
			_poser("mur_creneaux", pos)
			return
		_poser(nom, pos)
		return
	if ciel_etoile:
		_poser(_nom_ciel(x, y), pos)   # au-delà du rempart : le ciel du soir (les liserés posés plus bas dessinent le parapet)
		_cases_ciel.append(pos)
	else:
		_poser("mur_fond", pos)
	var n := _est_sol(x, y - 1)
	var s := _est_sol(x, y + 1)
	var e := _est_sol(x + 1, y)
	var o := _est_sol(x - 1, y)
	# Coins d'abord (deux côtés de sol), puis les côtés restants
	var utilise := {"n": false, "s": false, "e": false, "o": false}
	for coin in [["n", "o", n, o], ["n", "e", n, e], ["s", "o", s, o], ["s", "e", s, e]]:
		if coin[2] and coin[3]:
			_poser("mur_coin_" + coin[0] + coin[1], pos)
			utilise[coin[0]] = true
			utilise[coin[1]] = true
	for cote in [["n", n], ["s", s], ["e", e], ["o", o]]:
		if cote[1] and not utilise[cote[0]]:
			_poser("mur_bord_" + cote[0], pos)
	# Angle rentrant : sol seulement en diagonale
	if not (n or s or e or o):
		for d in [["se", 1, 1], ["so", -1, 1], ["ne", 1, -1], ["no", -1, -1]]:
			if _est_sol(x + d[1], y + d[2]):
				_poser("mur_dot_" + d[0], pos)


# --- Chemin de runes (exports `chemin_runes`, `drapeau_runes`) ------------------------------
var _runes: Array[Sprite2D] = []   # la rune dorée de chaque case (invisible tant que l'énergie n'est pas passée)
var _runes_allumees := false
const PAS_RUNES := 0.09            # secondes entre deux runes qui s'allument


func _poser_runes() -> void:
	for i in chemin_runes.size():
		var m := chemin_runes[i].split(" ", false)
		if m.size() != 2:
			continue
		var pos := Vector2(int(m[0]) * TUILE, int(m[1]) * TUILE)
		var k := 1 + (int(m[0]) * 7 + int(m[1]) * 3) % 3
		_poser("rune_sol_%d" % k, pos)
		var dore := _poser("rune_sol_on_%d" % k, pos)
		dore.modulate.a = 0.0
		_runes.append(dore)


# Les runes se remplissent d'or l'une après l'autre (instantane = salle déjà résolue au chargement).
func _allumer_runes(instantane: bool) -> void:
	if _runes_allumees:
		return
	_runes_allumees = true
	for i in _runes.size():
		var rune := _runes[i]
		if instantane:
			rune.modulate.a = 1.0
			continue
		var tween := create_tween()
		rune.modulate = Color(2.2, 2.0, 1.4, 0.0)   # éclat blanc-doré qui retombe vers l'or
		tween.tween_property(rune, "modulate", Color(2.2, 2.0, 1.4, 1.0), 0.08)
		tween.tween_property(rune, "modulate", Color.WHITE, 0.35)
		_poser_lumiere(rune.position + Vector2(8, 8), 14.0)
		await get_tree().create_timer(PAS_RUNES).timeout
	if instantane:
		for rune in _runes:
			_poser_lumiere(rune.position + Vector2(8, 8), 14.0)
	else:
		await get_tree().create_timer(0.15).timeout


# Tapis, statues, braseros, vases posés d'après les lettres du plan.
func _poser_objets() -> void:
	var a_plots := false
	for ligne in layout:
		if ligne.contains("o") or ligne.contains("u"):
			a_plots = true
	for y in layout.size():
		for x in layout[y].length():
			var pos := Vector2(x * TUILE, y * TUILE)
			match layout[y][x]:
				"T":
					_poser(_nom_tapis(x, y), pos)
				"S":
					_poser("statue_chevalier", pos + Vector2(-3, TUILE - 34))
				"%", "&", "$", "@", "*", "=", "}":   # décor de donjon isolé (Outils/traiter_donjon_isole.py) : posé bas-centre sur sa case
					var nom_dj: String = DECOR_DONJON[layout[y][x]]
					var img_dj := _image(nom_dj)
					_poser(nom_dj, pos + Vector2(TUILE / 2.0 - img_dj.get_width() / 2.0, TUILE - img_dj.get_height()))
					if layout[y][x] == "=":
						_poser_lumiere(pos + Vector2(TUILE / 2.0, TUILE - 18), 30.0)   # les bougies éclairent autour d'elles
				"O":
					_poser("statue_oiseau", pos + Vector2(-3, TUILE - 34))
				"m":
					var tableau := TableauMotif.new()
					tableau.position = pos
					add_child(tableau)
					_tableau = tableau
				"I":
					_poser("stele_inscription", pos + Vector2(-1, TUILE - _image("stele_inscription").get_height()))   # stèle à inscription : le texte se lit en marchant devant (passage « ! »)
				"x":
					_poser_barricade(Vector2i(x, y))
				"V":
					var pot := Pot.new()
					pot.position = pos
					add_child(pot)
					# pots Gemini (Outils/traiter_pots.py) : couleur et forme variées, aucun motif qui se répète
					var h := (x * 73 + y * 151 + grille.x * 31 + grille.y * 17) % 10
					var teinte_pot := 1 if h < 5 else (0 if h < 8 else 2)        # 0 ocre, 1 bleu, 2 vert (surtout bleus)
					var haut_pot := (x * 5 + y * 3) % 3 == 0                       # un tiers de pots hauts et étroits
					pot.initialiser(_image("pot_%d" % (teinte_pot + 1 + (3 if haut_pot else 0))), Pot.COULEURS[teinte_pot])
					_suivre(pot, Vector2i(x, y))
				"U":
					_pots_sonores.append(Vector2i(x, y))
					_creer_pot_sonore(Vector2i(x, y))
				"B":
					_poser_anime(BRASERO, pos + DECALAGE_BRASERO, x + y)
					_poser_lumiere(pos + Vector2(8, 6), 44.0)
					add_child(Braises.creer_braises(pos + Vector2(8, 2), 3.0))
				"P", "p":   # p = marque GELÉE : posée sur la glace, un bloc qui glisse passe par-dessus sans s'arrêter
					_boutons[Vector2i(x, y)] = _poser(_nom_bouton(false), pos)
					_plaques.append(Vector2i(x, y))
				"L":
					var brasero := Brasero.new()
					brasero.position = pos
					add_child(brasero)
					var flammes: Array[Texture2D] = []
					for nom in BRASERO:
						flammes.append(_image(nom))
					brasero.initialiser(self, duree_braseros, _image("brasero_eteint"), flammes)
					brasero.ordonne = not chemin_braseros.is_empty()
					brasero.mode_feu = braseros_feu
					_braseros.append(brasero)
					_occupe[Vector2i(x, y)] = brasero
				"l":
					var foyer := Brasero.new()
					foyer.position = pos
					add_child(foyer)
					var flammes_foyer: Array[Texture2D] = []
					for nom in BRASERO:
						flammes_foyer.append(_image(nom))
					flammes_foyer.clear()
					for nom in ["foyer_2", "foyer_3", "foyer_4", "foyer_3"]:   # grande vasque de pierre (Outils/traiter_lot4.py)
						flammes_foyer.append(_image(nom))
					foyer.decalage = Vector2(-3, TUILE - 40)
					foyer.initialiser(self, duree_braseros, _image("foyer_1"), flammes_foyer)
					foyer.allumer_foyer()   # pas dans `_braseros` : il est déjà allumé, il ne compte pas dans l'énigme
					_occupe[Vector2i(x, y)] = foyer
				"w":
					_flaques[Vector2i(x, y)] = true
					_poser_canal(x, y, pos, "w")
					if sombre:   # on doit voir les flaques dans le noir : une faible lueur bleue
						var l := Lumiere.creer(Color(0.4, 0.65, 1.0), 0.5, 0.6)
						l.position = pos + Vector2(8, 8)
						add_child(l)
				"K":
					var cristal := Cristal.new()
					cristal.position = pos
					add_child(cristal)
					cristal.initialiser(drapeau_cristal, "", self if a_plots else null)
					if a_plots:
						cristal.colorer(true)
						_commutateurs.append(cristal)
					_occupe[Vector2i(x, y)] = cristal
				"Q":
					var coffre := Coffre.new()
					coffre.position = pos
					add_child(coffre)
					coffre.initialiser(drapeau_coffre, texte_coffre, _images_serie("coffre_", 5), _image("cle"))
					_occupe[Vector2i(x, y)] = coffre
				"!":
					var pivot := Pivot.new()
					pivot.position = pos
					add_child(pivot)
					pivot.initialiser(self)
					_occupe[Vector2i(x, y)] = pivot
					_a_pivot = true
				"j":
					var borne := PlaqueReset.new()
					borne.position = pos
					add_child(borne)
					borne.initialiser(self)
					_occupe[Vector2i(x, y)] = borne
				"J":
					var levier := Levier.new()
					levier.position = pos
					add_child(levier)
					levier.initialiser(drapeau_levier, _images_serie("levier_", 5))
					_occupe[Vector2i(x, y)] = levier
				"Z":
					var pics := Pics.new()
					pics.position = pos
					add_child(pics)
					# une colonne sur deux est décalée d'un demi-cycle : on passe entre elles au bon moment
					var dec := fposmod(x * 0.5, 1.0)
					if pics_doux:
						dec = 0.0 if x < TAILLE_SALLE.x / TUILE / 2 else 0.5   # bande de gauche / bande de droite, en alternance
					pics.initialiser(_images_serie("pics_", 5), periode_pics, dec, y == _premiere_rangee_pics(x))
					pics.fixe = colonnes_pics_fixes.has(x)
					pics.image_ecrase = _image("pics_ecrase")
					if pics_doux:
						_rainurer_pics(x, y, pos)
					_pics[Vector2i(x, y)] = pics
				"~":
					_poser_canal(x, y, pos, "~")   # eau (bloque), même rendu que les flaques
				"q":
					# TROU (bloque) : un bloc poussé dedans le COMBLE et devient un pont (on peut alors marcher dessus)
					# bits comme les canaux : 1 nord, 2 sud, 4 ouest, 8 est ; un voisin « gouffre » OU un mur prolonge le gouffre (pas de lèvre)
					var bits_trou := 0
					if _trou_ou_mur(x, y - 1): bits_trou |= 1
					if _trou_ou_mur(x, y + 1): bits_trou |= 2
					if _trou_ou_mur(x - 1, y): bits_trou |= 4
					if _trou_ou_mur(x + 1, y): bits_trou |= 8
					var sprite_trou := _poser("trou_gem_vide" if FileAccess.file_exists("res://Assets/HD/trou_gem_vide.png") else "trou_%d_%d" % [bits_trou, (x * 5 + y * 3) % 3], pos)   # puits à cadre de pierre (planche Gemini telle quelle)
					var corps := StaticBody2D.new()
					corps.position = pos
					var forme := RectangleShape2D.new()
					forme.size = Vector2(TUILE, TUILE)
					var coll := CollisionShape2D.new()
					coll.shape = forme
					coll.position = Vector2(TUILE / 2.0, TUILE / 2.0)
					corps.add_child(coll)
					add_child(corps)
					if sprite_trou.texture.get_size() == Vector2(TUILE, TUILE) and FileAccess.file_exists("res://Assets/HD/trou_gem_vide.png"):
						_agrandir_puits(sprite_trou, pos)
					var sprite_dalle := _poser("trou_comble", pos)
					if FileAccess.file_exists("res://Assets/HD/trou_gem_vide.png"):
						_agrandir_puits(sprite_dalle, pos)     # la case rebouchée (cachée tant que le trou est ouvert), SOUS les blocs
					sprite_dalle.visible = false
					_eaux_a_combler[Vector2i(x, y)] = {"corps": corps, "pont": null, "sprite": sprite_trou, "dalle": sprite_dalle}
					if trou_interrupteur != "" and Vector2i(x, y) == _case_interrupteur():
						# l'interrupteur dort au fond du puits : image Gemini (vue de dessus, voyant éteint) à la place du trou générique
						sprite_trou.visible = false
						var bouton := _poser("interrupteur_off", pos)
						_interrupteur = {"case": Vector2i(x, y), "sprite": bouton}
				"r":
					_case_reflet = Vector2i(x, y)
				"h":
					_sablier = Sablier.new()
					_sablier.position = pos
					add_child(_sablier)
					_sablier.initialiser(self, _images_serie("sablier_", 5), duree_sablier)
					_occupe[Vector2i(x, y)] = _sablier
				"a":
					_dalles_reflet[Vector2i(x, y)] = _poser("dalle_reflet", pos)
					if sombre:   # on doit les voir dans le noir
						var lueur := Lumiere.creer(Color(0.5, 0.8, 1.0), 0.35, 0.5)
						lueur.position = pos + Vector2(8, 8)
						add_child(lueur)
				"z", "y":   # y = dalle déjà bleue au départ
					var dalle := Dalle.new()
					dalle.textures = [_image("dalle_rouge"), _image("dalle_bleue"), _image("dalle_doree")]
					add_child(dalle)
					dalle.initialiser(Vector2i(x, y), layout[y][x] == "y")
					_dalles[Vector2i(x, y)] = dalle
				"o", "u":
					var plot := Plot.new()
					add_child(plot)
					plot.initialiser(self, Vector2i(x, y), layout[y][x] == "o")
					_plots.append(plot)
				"X":
					var bloc := Bloc.new()
					add_child(bloc)
					bloc.lourd = _layout_a_pivot()   # salle qui pivote : les blocs sont trop lourds pour être poussés à la main
					bloc.initialiser(self, Vector2i(x, y), _image("bloc_pierre"), _image("bloc_pierre_actif"), _image("bloc_pierre_enfonce"))
					_occupe[Vector2i(x, y)] = bloc
					_blocs.append(bloc)
				"D":
					pass  # les portes sont créées plus bas, par groupes de cases voisines (_poser_portes)
				"G" when not Etat.est(drapeau_gemme):   # déjà ramassée (partie sauvegardée) : pas de plume
					var plume := Ramassable.new()
					plume.position = pos
					add_child(plume)
					plume.initialiser(drapeau_gemme, "Plume obtenue !")
				"k", "c":   # k = pilier givré, c = statue de chevalier prise dans la glace (solides, dépassent vers le haut)
					var nom_glace := "pilier_givre" if layout[y][x] == "k" else "statue_glace"
					var img_glace := _image(nom_glace)
					_poser(nom_glace, pos + Vector2(floorf((TUILE - img_glace.get_width()) / 2.0), TUILE - img_glace.get_height()))
				"F":
					_poser("dalle_fleches", pos)
				"1", "2", "3", "4", "5":
					var cloche := Cloche.new()
					cloche.position = pos
					add_child(cloche)
					cloche.initialiser(self, int(layout[y][x]), sombre, _image("plaque_cloche_" + layout[y][x]), _image("cloche_" + layout[y][x]))
					_cloches[int(layout[y][x])] = cloche
					_occupe[Vector2i(x, y)] = cloche
				"^", "v", "<", ">":
					var sentinelle := Sentinelle.new()
					sentinelle.position = pos
					add_child(sentinelle)
					var directions := {"^": Vector2i.UP, "v": Vector2i.DOWN, "<": Vector2i.LEFT, ">": Vector2i.RIGHT}
					var n := _sentinelles.size()
					var periode: float = periodes_sentinelles[n] if n < periodes_sentinelles.size() else 0.0
					sentinelle.initialiser(Vector2i(x, y), directions[layout[y][x]], periode, sombre, _calque_sentinelles())
					_sentinelles.append(sentinelle)
					_occupe[Vector2i(x, y)] = sentinelle
				"R":
					_source = Vector2i(x, y)
					for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
						if not _est_mur(x + d.x, y + d.y):
							_dir_source = d
					_poser("source_soleil", pos + Vector2(0, HAUTEUR_RAYON))   # le soleil est à la hauteur du rayon : le laser part de son centre
					_poser_halo_soleil(pos + Vector2(8, 8 + HAUTEUR_RAYON))
				"M", "N":
					var miroir := Miroir.new()
					miroir.position = pos
					add_child(miroir)
					miroir.initialiser(layout[y][x] == "M", _image("miroir_m"), _image("miroir_n"))
					_miroirs[Vector2i(x, y)] = miroir
					_occupe[Vector2i(x, y)] = miroir
				"Y":
					_cible = Cible.new()
					_cible.position = pos
					add_child(_cible)
					_cible.initialiser(_image("cible"), _image("cible_allumee"))
					_case_cible = Vector2i(x, y)
					_occupe[Vector2i(x, y)] = _cible
				"W" when not Etat.est(drapeau_gemme):
					var fragment := Ramassable.new()
					fragment.position = pos
					add_child(fragment)
					var quelle := "droite" if drapeau_gemme.ends_with("droite") else "gauche"
					fragment.initialiser(drapeau_gemme, "Fragment de l'aile " + quelle + " obtenu !", _image("fragment_aile"))
					if quelle == "gauche":
						fragment.scale.x = -1.0   # l'image de base est une aile DROITE : celle de gauche est retournée
						fragment.position.x += TUILE
				"C":
					_case_chanteur = Vector2i(x, y)
					var chanteur := Chanteur.new()
					chanteur.position = pos
					add_child(chanteur)
					chanteur.initialiser(self, _image("statue_oiseau"), sombre)
					if chanteur_au_soleil:
						chanteur.attendre_soleil(_image("disque_solaire_eteint"), _image("disque_solaire"))   # un halo solaire éteint derrière sa tête : il attend la lumière
					_chanteur = chanteur
					_occupe[Vector2i(x, y)] = chanteur


# Portes D (drapeau_porte) et H (drapeau_porte2).
# Devinette : une tablette par ligne de `reponses` ("x y mot", case du centre).
func _poser_reponses() -> void:
	for i in reponses.size():
		var m := reponses[i].split(" ", false, 2)
		if m.size() < 3:
			continue
		var tablette := Reponse.new()
		tablette.position = Vector2(float(m[0]) * TUILE + 8, float(m[1]) * TUILE + 8)
		tablette.peinte = reponses_peintes
		tablette.rang = i
		add_child(tablette)
		tablette.initialiser(m[2], i == bonne_reponse, drapeau_porte)


func _poser_portes() -> void:
	_poser_portes_lettre("D", _portes)
	_poser_portes_lettre("H", _portes2)
	_poser_portes_lettre("E", _portes_cle)
	for porte in _portes_cle:
		porte.activer_serrure(drapeau_cle, drapeau_serrure)


# Regroupe les cases voisines portant la lettre : chaque groupe devient UNE porte, dessinée avec l'image porte_LxH.
func _poser_portes_lettre(lettre: String, liste: Array[Porte]) -> void:
	var vues := {}
	for y in layout.size():
		for x in layout[y].length():
			var depart := Vector2i(x, y)
			if layout[y][x] != lettre or vues.has(depart):
				continue
			var groupe: Array[Vector2i] = []
			var a_voir: Array[Vector2i] = [depart]
			while not a_voir.is_empty():
				var c: Vector2i = a_voir.pop_back()
				if vues.has(c) or c.y < 0 or c.y >= layout.size() or c.x < 0 or c.x >= layout[c.y].length() or layout[c.y][c.x] != lettre:
					continue
				vues[c] = true
				groupe.append(c)
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					a_voir.append(c + d)
			var haut_gauche := groupe[0]
			var bas_droite := groupe[0]
			for c in groupe:
				haut_gauche = Vector2i(mini(haut_gauche.x, c.x), mini(haut_gauche.y, c.y))
				bas_droite = Vector2i(maxi(bas_droite.x, c.x), maxi(bas_droite.y, c.y))
			var taille := Vector2(bas_droite - haut_gauche + Vector2i.ONE) * TUILE
			var porte := Porte.new()
			porte.position = Vector2(haut_gauche * TUILE)
			add_child(porte)
			# Arche animée du pack donjon : porte 3x2 du mur du haut, ou porte 3x1 dans un mur intérieur
			var images: Array[Texture2D] = []
			var herse_peinte := "herse_peinte_%dx%d" % [int(taille.x), int(taille.y)]
			if fond_image != "" and (ResourceLoader.exists(DOSSIER + herse_peinte + ".png") or ResourceLoader.exists(DOSSIER_HD + herse_peinte + ".png")
					or FileAccess.file_exists(DOSSIER + herse_peinte + ".png")):
				porte.initialiser(taille, _image(herse_peinte))   # fond peint : une herse de fer qui se relève dans l'arche de l'image
				liste.append(porte)
				for c in groupe:
					_suivre(porte, c)
				continue
			if taille == Vector2(48, 32) and haut_gauche.y == 0:
				images = _images_serie("arche_bois_" if lettre == "E" else "arche_herse_", 5)
			elif taille == Vector2(48, 16) and haut_gauche.y >= EPAISSEUR and haut_gauche.y < layout.size() - EPAISSEUR:
				images = _images_serie("arche_basse_", 5)
			porte.initialiser(taille, _image("porte_%dx%d" % [int(taille.x), int(taille.y)]), images)
			liste.append(porte)
			for c in groupe:
				_suivre(porte, c)


# --- Énigmes : cases occupées, plaques, portes ---------------------------------

# Note qu'un noeud occupe une case ; la case se libère toute seule quand le noeud disparaît.
func _suivre(noeud: Node, cellule: Vector2i) -> void:
	_occupe[cellule] = noeud
	var rappel := _oublier.bind(cellule, noeud)
	if not noeud.tree_exiting.is_connected(rappel):   # un noeud peut être suivi plusieurs fois sur la même case
		noeud.tree_exiting.connect(rappel)


func _oublier(cellule: Vector2i, noeud: Node) -> void:
	if _occupe.get(cellule) == noeud:
		_occupe.erase(cellule)


func occuper(cellule: Vector2i, noeud: Node) -> void:
	_occupe[cellule] = noeud


func liberer(cellule: Vector2i) -> void:
	_occupe.erase(cellule)


# Une case est libre pour un bloc si c'est du sol (pas un mur ni une statue) et que rien ne l'occupe.
# Pose une case d'eau qui se raccorde à ses voisines (bits : 1 nord, 2 sud, 4 ouest, 8 est) ; `lettres` = lettres du plan comptées comme eau.
func _poser_canal(x: int, y: int, pos: Vector2, lettres: String) -> void:
	var bits := 0
	if y > 0 and lettres.contains(layout[y - 1][x]): bits |= 1
	if y < layout.size() - 1 and lettres.contains(layout[y + 1][x]): bits |= 2
	if x > 0 and lettres.contains(layout[y][x - 1]): bits |= 4
	if x < layout[y].length() - 1 and lettres.contains(layout[y][x + 1]): bits |= 8
	var v := (x * 3 + y * 5) % 4   # 4 variantes pour que l'eau ne se répète pas
	var f1 := "flaque_%d_%d_1" % [bits, v]
	var f2 := "flaque_%d_%d_2" % [bits, v]
	_poser_anime([f1, f1, f1, f1, f2, f2, f2, f2], pos, x + y)


# Vrai si les trois cases de la colonne x du gouffre sont rebouchées (on peut traverser).
func _colonne_rebouchee(x: int) -> bool:
	var vu := 0
	for c in _eaux_a_combler.keys():
		if c.x == x and _eaux_a_combler[c]["pont"] != null:
			vu += 1
	return vu >= 3


# Au chargement d'une partie : si le pont a déjà été fait, on le remet instantanément (sinon le joueur resterait coincé de l'autre côté du gouffre).
func _restaurer_pont() -> void:
	if not _interrupteur.is_empty() and Etat.est("interr_%d_%d" % [grille.x, grille.y]):
		_actionner_interrupteur(true)
		for b in get_tree().get_nodes_in_group("poussable"):
			if b is Bloc and is_ancestor_of(b):
				liberer(b.case)
				b.case = _interrupteur["case"]
				b.poser_au_fond(b.case, true)
				break
	var prefixe := "pont_%d_%d_" % [grille.x, grille.y]
	for nom in Etat.drapeaux.keys():
		if not String(nom).begins_with(prefixe):
			continue
		var x := int(String(nom).substr(prefixe.length()))
		for c in _eaux_a_combler.keys():
			if c.x == x:
				var trou: Dictionary = _eaux_a_combler[c]
				trou["pont"] = true
				trou["corps"].process_mode = Node.PROCESS_MODE_DISABLED
				for k in trou["corps"].get_children():
					k.set_deferred("disabled", true)
				trou["sprite"].visible = false
				trou["dalle"].visible = true
		for bloc in _blocs:
			liberer(bloc.case)
			bloc.hide()
			bloc._collision.set_deferred("disabled", true)
			bloc._comble = true
		_pont_fini = true
	_maj_levres()


# Un trou encore OUVERT (pas rebouché).
func _trou_vide(c: Vector2i) -> bool:
	return _eaux_a_combler.has(c) and _eaux_a_combler[c]["pont"] == null


# Montre / cache les lèvres selon l'état des cases : la lèvre sud d'un trou ouvert apparaît dès que la case au sud n'est plus un trou ouvert ;
# une dalle rebouchée a une lèvre sur chaque côté qui touche un trou resté ouvert.
func _maj_levres() -> void:
	for c in _eaux_a_combler.keys():
		var e: Dictionary = _eaux_a_combler[c]
		var rempli: bool = e["pont"] != null
		if e.has("levre"):
			e["levre"].visible = false     # les puits Gemini ont leur propre cadre de pierre : plus de lèvres rajoutées
			e["levre_o"].visible = false
			e["levre_e"].visible = false


# Les puits Gemini sont dessinés un peu plus grands que leur case (x1,3, centrés) : l'ouverture est assez large pour le bloc.
const ECHELLE_PUITS := 1.3

func _agrandir_puits(sprite: Sprite2D, pos: Vector2) -> void:
	sprite.scale = Vector2(ECHELLE_PUITS, ECHELLE_PUITS)
	sprite.position = pos - Vector2(TUILE, TUILE) * (ECHELLE_PUITS - 1.0) / 2.0


# Remet l'image du puits vide (après une animation de remplissage interrompue ou une remise à zéro).
func _puits_vide(puits: Sprite2D) -> void:
	if FileAccess.file_exists("res://Assets/HD/trou_gem_vide.png"):
		puits.texture = _image("trou_gem_vide")


# Le puits se remplit avec les images de la planche Gemini : le bloc au fond (très loin, puis plus près, puis presque à fleur), puis le puits comblé.
func _remplir_puits(c: Vector2i) -> void:
	if not (_eaux_a_combler.has(c) and _eaux_a_combler[c]["pont"] != null):
		return
	var puits: Sprite2D = _eaux_a_combler[c]["sprite"]
	for nom in ["trou_gem_7", "trou_gem_6", "trou_gem_2"]:
		if not FileAccess.file_exists("res://Assets/HD/%s.png" % nom):
			break
		puits.texture = _image(nom)
		await get_tree().create_timer(0.09).timeout
		if not is_instance_valid(puits) or _eaux_a_combler[c]["pont"] == null:
			return    # la salle a été remise à zéro pendant l'animation
	_afficher_dalle(c)


func _afficher_dalle(c: Vector2i) -> void:
	if _eaux_a_combler.has(c) and _eaux_a_combler[c]["pont"] != null:
		var dalle: Sprite2D = _eaux_a_combler[c]["dalle"]
		dalle.visible = true
		_eaux_a_combler[c]["sprite"].visible = false
		# le bloc reste visible par-dessus et finit avec la même image que cette dalle : le pont se lit comme fait du bloc
		Etat.secousse.emit()


func _trou_ou_mur(x: int, y: int) -> bool:
	if y < 0 or y >= layout.size() or x < 0 or x >= layout[y].length():
		return true
	return layout[y][x] == "q" or layout[y][x] == "#"


# Un bloc poussé dans un trou « q » TOMBE dedans (derrière le bord, avec de la poussière) et le REBOUCHE : la case devient une dalle de sol, le bloc a disparu.
func bloc_arrive(bloc: Bloc) -> void:
	var cellule := bloc.case
	if not _interrupteur.is_empty() and cellule == _interrupteur["case"]:
		# le bloc tombe sur l'interrupteur : le bouton s'enfonce et les pics fixes rentrent (pour de bon)
		liberer(cellule)
		bloc.poser_au_fond(cellule)
		get_tree().create_timer(0.3).timeout.connect(_jouer_effet.bind("res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Impact4.wav", -4.0))
		get_tree().create_timer(0.4).timeout.connect(_actionner_interrupteur.bind(false))
		return
	if not _eaux_a_combler.has(cellule) or _eaux_a_combler[cellule]["pont"] != null:
		return
	var trou: Dictionary = _eaux_a_combler[cellule]
	liberer(cellule)
	bloc.tomber(trou["dalle"].texture)
	trou["corps"].process_mode = Node.PROCESS_MODE_DISABLED
	for c in trou["corps"].get_children():
		c.set_deferred("disabled", true)
	trou["pont"] = bloc
	_maj_levres()
	get_tree().create_timer(0.14).timeout.connect(_remplir_puits.bind(cellule))   # juste après la fin de l'enfoncement du bloc (0,26 s)
	if _colonne_rebouchee(cellule.x):
		_pont_fini = true
		Etat.noter("pont_%d_%d_%d" % [grille.x, grille.y, cellule.x])     # sauvegardé : au rechargement, le pont est déjà là
	_jouer_effet("res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Impact4.wav", -4.0)


func _jouer_effet(chemin: String, volume: float) -> void:
	var flux = load(chemin)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = volume
	add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)


func case_libre(cellule: Vector2i) -> bool:
	if cellule.y < 0 or cellule.y >= layout.size() or cellule.x < 0 or cellule.x >= layout[cellule.y].length():
		return false
	if _occupe.has(cellule):
		return false
	if _eaux_a_combler.has(cellule):
		return true   # un trou : le bloc y entre et le comble ; une fois comblé, c'est du sol
	return ".TPFXVouziarpe".contains(layout[cellule.y][cellule.x])


# Appelé après chaque poussée : si toutes les plaques portent un bloc, on lève le drapeau.
func verifier_plaques() -> void:
	_maj_boutons()
	_maj_poids()
	if drapeau_plaque == "" or _plaques.is_empty():
		return
	for plaque in _plaques:
		if not (_occupe.get(plaque) is Bloc or _reflet_sur(plaque)):
			return
	Etat.poser(drapeau_plaque)


# Image d'un bouton `P` : dans une salle à REFLET (lettre `r`), bouton rond de pierre à voyant bleu (c'est le reflet qui l'enfonce) ;
# ailleurs, marque dorée au sol (on y pousse un bloc).
func _nom_bouton(appuye: bool) -> String:
	var reflet := false
	for ligne in layout:
		if ligne.contains("r"):
			reflet = true
	if reflet:
		return "bouton_reflet_on" if appuye else "bouton_reflet"
	return "marque_active" if appuye else "marque"


# Chaque bouton s'enfonce quand un bloc est dessus, et remonte sinon.
func _maj_boutons() -> void:
	for cellule in _boutons:
		var appuye: bool = _occupe.get(cellule) is Bloc or _reflet_sur(cellule)
		_boutons[cellule].texture = _image(_nom_bouton(appuye))
		_boutons[cellule].visible = not (_occupe.get(cellule) is Bloc)   # un bloc posé cache la marque (sinon elle se dessinait PAR-DESSUS le bloc)
		_marques_vides[cellule] = not appuye
	# un bloc posé sur une marque s'illumine (rune dorée) : on voit que c'est bon sans aucun texte
	for bloc in _blocs:
		bloc.briller(_boutons.has(bloc.case))


# Touche R : les blocs reviennent à leur place de départ.
# Drapeaux d'énigme de CETTE salle déjà levés (pour la touche R dans une salle réussie, voir world.gd::_rejouer_salle).
# Jamais les drapeaux de progression (plumes, fragments) : ce qui est ramassé reste ramassé.
func drapeaux_a_rejouer(tout := false) -> Array:   # tout = mode développeur : plumes et fragments aussi
	var liste := []
	for nom in [drapeau_ennemis, drapeau_sortie, drapeau_plaque, drapeau_porte, drapeau_cristal, drapeau_braseros, drapeau_melodie, drapeau_porte2, drapeau_rayon,
			drapeau_fragile, drapeau_coffre, drapeau_levier, drapeau_cle, drapeau_serrure, drapeau_reflet, drapeau_runes]:
		if nom != "" and Etat.est(nom) and (tout or (not nom.begins_with("plume") and not nom.begins_with("fragment"))) and not liste.has(nom):
			liste.append(nom)
	var prefixe := "pont_%d_%d_" % [grille.x, grille.y]   # gouffre rebouché (plume 3b)
	for nom in Etat.drapeaux.keys():
		if String(nom).begins_with(prefixe) and Etat.est(nom):
			liste.append(nom)
	return liste


# --- Squelettes (mauvaise réponse à une devinette : des squelettes surgissent du sol et te poursuivent) ---
const SQUELETTES_MAX := 4

func invoquer_squelettes(n: int) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	var vivants := get_tree().get_nodes_in_group("squelettes").filter(func(e): return is_instance_valid(e) and e.get_parent() == self and not e._mort).size()
	var libres: Array[Vector2] = []
	for y in layout.size():
		for x in layout[y].length():
			var pos := Vector2(x * TUILE + 8, y * TUILE + 8)
			if case_libre(Vector2i(x, y)) and (joueur == null or joueur.global_position.distance_to(global_position + pos) > 70.0):
				libres.append(pos)
	libres.shuffle()
	for i in mini(n, SQUELETTES_MAX - vivants):
		if i >= libres.size():
			break
		var e := Ennemi.creer(self, "squelette", libres[i])
		e.add_to_group("squelettes")
		_nuage_squelette(libres[i])
	_jouer_effet("res://Assets/Ninja_adventure/Audio/Sounds/Magic & Skill/Magic2.wav", -4.0)


# Petit nuage d'os et de poussière à l'endroit où un squelette surgit.
func _nuage_squelette(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.emitting = true
	p.amount = 16
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 40.0
	p.scale_amount_min = 1.4
	p.scale_amount_max = 2.6
	p.color = Color(0.85, 0.85, 0.8, 0.8)
	add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


# Un squelette (ou un monstre de la Forteresse) te touche : aucun dégât, retour au début de la salle ; les monstres se relèvent / reviennent.
func sanction_squelette() -> void:
	if retour == Vector2.ZERO or Etat.est(drapeau_porte):
		return
	Etat.annoncer("Ils t'ont attrapé !")
	var r := retour
	renvoyer_squelettes()
	Etat.pique.emit(r)


# --- Salle de combat : les monstres de la liste `ennemis` ; tous battus = drapeau_ennemis (la porte s'ouvre) ---
var _ennemis_vivants := 0
var _ennemis_salle: Array = []
var _vagues: Array = []
var _vague := 0
var _generation_ennemis := 0

func _poser_ennemis() -> void:
	if ennemis.is_empty() or (drapeau_ennemis != "" and Etat.est(drapeau_ennemis)):
		return
	_generation_ennemis += 1
	# VAGUES : une ligne peut avoir un 4e mot = le numéro de la vague (0 par défaut). Une vague arrive quand la précédente est battue.
	_vagues.clear()
	for ligne in ennemis:
		var m := ligne.split(" ", false)
		if m.size() < 3:
			continue
		var n := int(m[3]) if m.size() >= 4 else 0
		while _vagues.size() <= n:
			_vagues.append([])
		_vagues[n].append(ligne)
	_vague = 0
	_lancer_vague()


func _lancer_vague() -> void:
	_ennemis_vivants = 0
	if _vagues.is_empty():
		return
	for ligne in _vagues[_vague]:
		var m: PackedStringArray = ligne.split(" ", false)
		var e := Ennemi.creer(self, m[0], Vector2(int(m[1]), int(m[2])) * TUILE + Vector2(8, 8))
		e.sanction_force = not monstres_blessent
		e.vue_forcee = 400.0
		e.add_to_group("monstres_salle")
		e.vaincu.connect(_ennemi_de_salle_vaincu)
		_ennemis_vivants += 1


func _ennemi_de_salle_vaincu() -> void:
	_ennemis_vivants -= 1
	if _ennemis_vivants > 0:
		return
	if _vague + 1 < _vagues.size():   # une vague de plus arrive dans un instant
		var generation := _generation_ennemis
		get_tree().create_timer(1.2).timeout.connect(func() -> void:
			if generation != _generation_ennemis or not is_inside_tree():
				return   # la salle a été remise à zéro entre-temps
			_vague += 1
			_jouer_effet("res://Assets/Ninja_adventure/Audio/Sounds/Whoosh & Slash/Whoosh2.wav", -4.0)
			Etat.secousse.emit()
			Etat.annoncer("Une nouvelle vague ! (%d / %d)" % [_vague + 1, _vagues.size()])
			_lancer_vague())
	elif drapeau_ennemis != "":
		Etat.poser(drapeau_ennemis)


func _renvoyer_ennemis_de_salle() -> void:
	for e in get_tree().get_nodes_in_group("monstres_salle"):
		if is_instance_valid(e) and e.get_parent() == self:
			e.queue_free()


# Les monstres reviennent à leur place (le joueur a été pris, a quitté la salle ou a recommencé) tant que la salle n'est pas nettoyée.
func _remettre_ennemis() -> void:
	if ennemis.is_empty() or (drapeau_ennemis != "" and Etat.est(drapeau_ennemis)):
		return
	_renvoyer_ennemis_de_salle()
	_poser_ennemis()


func renvoyer_squelettes() -> void:
	for e in get_tree().get_nodes_in_group("squelettes"):
		if is_instance_valid(e) and e.get_parent() == self:
			e.queue_free()


func reinitialiser() -> void:
	if aide != null:
		aide.remettre()   # l'aide guidée reprend au début du plan
	renvoyer_squelettes()
	_remettre_ennemis()
	if _sablier != null:
		if _temps_resolu:
			return   # salle réussie : rien ne bouge plus (pont posé, plots baissés)
		_sablier.annuler()
		_oublier_instant()
		_retours_en_attente.clear()
	if not _pont_fini:
		for eau in _eaux_a_combler.values():   # les trous se rouvrent (les blocs sont remis à leur place plus bas)
			if eau["pont"] != null:
				eau["pont"] = null
				eau["sprite"].visible = true
				_puits_vide(eau["sprite"])
				eau["dalle"].visible = false
				eau["corps"].process_mode = Node.PROCESS_MODE_INHERIT
				for c in eau["corps"].get_children():
					c.set_deferred("disabled", false)
	if _reflet != null and is_instance_valid(_reflet):
		_reflet.reinitialiser()
	for bloc in _blocs:
		if not _pont_fini:     # le pont est fait : les blocs ont servi, on ne les remet pas
			bloc.reinitialiser()
	if not _pont_fini:
		for bloc in _blocs:   # un bloc a pu libérer la case de départ d'un autre : on les réinscrit tous
			if bloc.visible:
				occuper(bloc.case, bloc)
	_maj_levres()
	_maj_boutons()
	_progression = 0
	for c in _cloches.values():
		c.eteindre()
	_bruit_reste = 0.0
	for c in _pots_sonores:
		if not _occupe.has(c):   # un pot sonore brisé revient quand la salle recommence
			_creer_pot_sonore(c)
	for sentinelle in _sentinelles:
		sentinelle.reinitialiser()
	for miroir in _miroirs.values():
		miroir.reinitialiser()
	if _cible != null:
		_cible.eteindre()   # même résolue, la salle des miroirs se rejoue (la porte reste ouverte)
	for brasero in _braseros:
		if brasero.allume and not brasero.verrouille:
			brasero.eteindre()
	_ordre = 0
	_t_chemin = 0.0
	for b in _barricades.values():
		b.remettre()
	if braseros_feu:
		var joueur = get_tree().get_first_node_in_group("joueur")
		if joueur != null:
			joueur.eteindre_feu()
	if _calque_chemin != null and not _braseros.is_empty() and not _braseros[0].verrouille:
		_rearmer_chemin()
	_repere = false
	if not _plots.is_empty() and not _orange_leves:
		basculer_plots()   # les plots reprennent leur place de départ (orange levés)
	for dalle in _dalles.values():
		dalle.remettre()
	_case_pied = Vector2i(-1, -1)
	if _lisere != null:
		_lisere.visible = false
	_pique = false
	for pics in _pics.values():
		if not (pics.fixe and _interrupteur.get("actionne", false)):   # l'interrupteur enfoncé est définitif
			pics.decoincer()
	_maj_poids()


# --- Dalles de couleur -----------------------------------------------------------

# Chaque image : sur quelle case sont les pieds du joueur ? En arrivant sur une dalle, elle se retourne
# (rouge <-> bleue). Quand toutes sont bleues, c'est gagné.
func _suivre_pas() -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return
	var pied := to_local(joueur.global_position) + Vector2(0, 5)
	var c := Vector2i(floori(pied.x / TUILE), floori(pied.y / TUILE))
	if c == _case_pied:
		return
	# On ne change de case que si les pieds sont bien dedans (à 3 px du bord) : passer en diagonale
	# par le coin d'une dalle, ou longer sa bordure, ne la retourne pas.
	var dans := pied - Vector2(c * TUILE)
	if _case_pied.x >= 0 and (dans.x < 3 or dans.y < 3 or dans.x > TUILE - 3 or dans.y > TUILE - 3):
		return
	_case_pied = c
	_placer_lisere()
	if not _dalles.has(c) or _dalles_resolues():
		return
	_dalles[c].retourner()
	for d in _dalles.values():
		if d.bleue != d.cible_bleue:
			return
	for d in _dalles.values():
		d.valider()
	Etat.poser(drapeau_fragile)
	_placer_lisere()


# LISERÉ sous les pieds : un cadre clair entoure la dalle que le jeu considère « sous les pieds » (celle qui vient de se retourner).
# Couper un coin ne retourne rien (règle des 3 px) : le liseré reste alors sur l'ancienne dalle, on voit ce qui compte.
var _lisere: Line2D

func _placer_lisere() -> void:
	if _lisere == null:
		_lisere = Line2D.new()
		_lisere.points = PackedVector2Array([Vector2(1, 1), Vector2(15, 1), Vector2(15, 15), Vector2(1, 15), Vector2(1, 1)])
		_lisere.width = 1.0
		_lisere.default_color = Color(1.0, 0.97, 0.8, 0.85)
		add_child(_lisere)
	_lisere.visible = _dalles.has(_case_pied) and not _dalles_resolues()
	_lisere.position = Vector2(_case_pied * TUILE)


# Aide visuelle (world.gd, après 50 s sans rien résoudre) : les dalles encore rouges pulsent. Vrai si la salle a des dalles à finir.
func aide_dalles() -> bool:
	if _dalles.is_empty() or _dalles_resolues():
		return false
	for d in _dalles.values():
		d.signaler()
	return true


func _dalles_resolues() -> bool:
	return drapeau_fragile == "" or Etat.est(drapeau_fragile)


# --- Glace ----------------------------------------------------------------------
# Le joueur (player.gd) demande à la salle où il est : est-ce de la glace ? jusqu'où glisse-t-on ?
# Les règles sont les mêmes que celles du solveur qui a vérifié les salles (voir Outils/generer_aile_droite.py).

func a_de_la_glace() -> bool:
	return _a_glace


# Salle où la touche R ramène le joueur au début (on peut s'y coincer : glace, reflet décalé).
# Borne de remise à zéro (lettre `j`) : remet les dalles de couleur à leur départ (énigme non résolue seulement).
func remise_a_zero_joueur() -> void:
	if _a_pivot or (not _eaux_a_combler.is_empty() and not _pont_fini):
		reinitialiser()   # blocs à leur place, trous rouverts
		return
	if _dalles.is_empty():
		for bloc in _blocs:   # salle de blocs : chacun reprend sa place de départ
			bloc.reinitialiser()
		for bloc in _blocs:   # un bloc a pu libérer la case de départ d'un autre : on les réinscrit tous
			occuper(bloc.case, bloc)
		_maj_boutons()
		return
	if _dalles_resolues():
		return
	for dalle in _dalles.values():
		dalle.remettre()
	_case_pied = Vector2i(-1, -1)


func _layout_a_pivot() -> bool:
	for ligne in layout:
		if ligne.contains("!"):
			return true
	return false


# --- Salle qui pivote (plume D5) ------------------------------------------------------------
# Le pivot bascule la salle dans la direction `dir` : chaque bloc glisse jusqu'à l'obstacle (mur, pilier, autre bloc, pivot, héros)
# ou jusqu'à un trou, qu'il comble. Le bloc le plus avancé part le premier.
func pivoter(dir: Vector2i) -> void:
	if _pivot_en_cours:
		return
	_pivot_en_cours = true
	Etat.secousse.emit()
	_jouer_effet("res://Assets/Ninja_adventure/Audio/Sounds/Whoosh & Slash/Whoosh2.wav", -4.0)
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	var c_joueur := Vector2i(-99, -99)
	if joueur != null:
		var p := to_local(joueur.global_position)
		c_joueur = Vector2i(floori(p.x / TUILE), floori(p.y / TUILE))
	var actifs: Array[Bloc] = []
	for b in _blocs:
		if b.visible and not b.en_mouvement:
			actifs.append(b)
	actifs.sort_custom(func(a: Bloc, b: Bloc) -> bool: return a.case.x * dir.x + a.case.y * dir.y > b.case.x * dir.x + b.case.y * dir.y)
	for b in actifs:
		var cible := b.case
		while true:
			var suivant := cible + dir
			if suivant == c_joueur or not case_libre(suivant):
				break
			cible = suivant
			if _eaux_a_combler.has(suivant) and _eaux_a_combler[suivant]["pont"] == null:
				break   # un trou : le bloc s'y arrête et le comble
		if cible != b.case:
			await b.glisser(cible)
	_pivot_en_cours = false
	_verifier_pivot()


# Marques toutes couvertes ET trous tous rebouchés : la porte de la salle s'ouvre.
func _verifier_pivot() -> void:
	var fait := true
	for plaque in _plaques:
		if not (_occupe.get(plaque) is Bloc):
			fait = false
	for eau in _eaux_a_combler.values():
		if eau["pont"] == null:
			fait = false
	if fait and drapeau_porte != "":
		Etat.poser(drapeau_porte)


func recommence_au_debut() -> bool:
	if _sablier != null and not _temps_resolu:
		return true   # on a pu se coincer (bloc dans le couloir, entre deux barrières) : R ramène au début
	if _a_pivot and not Etat.est(drapeau_porte):
		return true   # un bloc a pu rester coincé contre un mur : R ramène au début
	return _a_glace or (_case_reflet.x >= 0 and not Etat.est(drapeau_reflet)) or (not _eaux_a_combler.is_empty() and not _pont_fini)


# --- Sablier (plume D4) ----------------------------------------------------------
# Le sablier RETIENT un instant (marquer_temps) ; quand le sable est écoulé, tout revient à cet instant (rembobiner) :
# blocs (même ceux tombés dans un trou), plots. Le joueur, lui, reste où il est.
const VIOLET_TEMPS := Color(0.78, 0.42, 1.0)


func _gerer_sablier() -> void:
	if not _instant.is_empty():
		var v := 0.5 + 0.5 * sin(_temps * 5.0)
		for f in _fantomes:
			f.modulate.a = 0.6 + 0.4 * v
		if _calque_temps != null:
			_calque_temps.queue_redraw()
	if not _retours_en_attente.is_empty() and not _temps_resolu:
		var restent := []
		for e in _retours_en_attente:
			if not _ramener_bloc(e):
				restent.append(e)
		if restent.size() != _retours_en_attente.size():
			_retours_en_attente = restent
			_maj_levres()
			verifier_plaques()
	if _temps_resolu or drapeau_sortie == "" or grille != Etat.salle_courante:
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur != null and case_des_pieds(joueur.global_position).y <= rangee_sortie:
		Etat.poser(drapeau_sortie)
		_resoudre_temps(false)


# Bouton P d'une salle à sablier : il retient les plots (orange baissés, bleus levés) TANT QU'UN BLOC est dessus.
func _poids_mode() -> bool:
	return _sablier != null and not _plaques.is_empty() and not _plots.is_empty()


func _maj_poids() -> void:
	if not _poids_mode() or _plots_baisses:
		return
	var charge := false
	var origine := _origine_bouton()
	for p in _plaques:
		if _occupe.get(p) is Bloc:
			charge = true
			origine = Vector2(p * TUILE) + Vector2(8, 8)
	if charge == _orange_leves:
		basculer_plots(origine)


# 1er coup de lance sur le sablier : on retient l'instant ; une copie violette de chaque bloc reste à sa place.
func marquer_temps() -> void:
	_oublier_instant()
	_retours_en_attente.clear()
	var blocs := []
	for bloc in _blocs:
		blocs.append({"bloc": bloc, "case": bloc.case, "tombe": bloc._comble})
		var f := Sprite2D.new()
		f.texture = bloc._texture_normale
		f.centered = false
		f.position = Vector2(bloc.case * TUILE) + Vector2(0, TUILE - f.texture.get_height())
		f.z_index = 1
		f.material = _materiau_fantome()
		add_child(f)
		_fantomes.append(f)
	_instant = {"orange": _orange_leves, "blocs": blocs}
	if _calque_temps == null:
		_calque_temps = Node2D.new()
		_calque_temps.z_index = 2
		_calque_temps.draw.connect(_dessiner_temps)
		add_child(_calque_temps)
	_calque_temps.visible = true


# Copie « fantôme » : le bloc repeint tout en violet translucide, avec un liseré clair (on voit tout de suite que ce n'est pas un vrai bloc).
var _mat_fantome: ShaderMaterial
func _materiau_fantome() -> ShaderMaterial:
	if _mat_fantome == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec2 px = TEXTURE_PIXEL_SIZE;
	float voisins = texture(TEXTURE, UV + vec2(px.x, 0)).a + texture(TEXTURE, UV - vec2(px.x, 0)).a
		+ texture(TEXTURE, UV + vec2(0, px.y)).a + texture(TEXTURE, UV - vec2(0, px.y)).a;
	float bord = c.a > 0.5 && voisins < 3.5 ? 1.0 : 0.0;
	vec3 violet = vec3(0.62, 0.32, 0.95) * (0.55 + 0.9 * l);
	COLOR = vec4(mix(violet, vec3(1.0, 0.85, 1.0), bord), c.a * mix(0.55, 1.0, bord) * COLOR.a);
}"""
		_mat_fantome = ShaderMaterial.new()
		_mat_fantome.shader = sh
	return _mat_fantome


func _oublier_instant() -> void:
	for f in _fantomes:
		f.queue_free()
	_fantomes.clear()
	_instant = {}
	if _calque_temps != null:
		_calque_temps.visible = false


# Les plots seront-ils orange levés à l'instant retenu ?
func _futur_orange() -> bool:
	if _poids_mode():
		for e in _instant["blocs"]:
			if _plaques.has(e["case"]) and not e["tombe"]:
				return false
		return true
	return _instant["orange"]


# Pendant que le sable coule : chaque plot qui va CHANGER est cerclé de violet (plein s'il va se lever).
func _dessiner_temps() -> void:
	if _instant.is_empty():
		return
	var futur := _futur_orange()
	var v := 0.5 + 0.5 * sin(_temps * 5.0)
	for plot in _plots:
		var leve_futur: bool = (plot.couleur == Plot.ORANGE) == futur
		if leve_futur == plot.leve:
			continue
		var r := Rect2(plot.position + Vector2(1, 1), Vector2(14, 14))
		if leve_futur:
			_calque_temps.draw_rect(r, Color(VIOLET_TEMPS, 0.18 + 0.15 * v))
		_calque_temps.draw_rect(r, Color(1.0, 0.8, 1.0, 0.45 + 0.4 * v), false, 1.0)


# Le sable est écoulé (ou le sablier est frappé à nouveau) : tout revient à l'instant retenu, sauf le joueur.
func rembobiner() -> void:
	if _instant.is_empty() or _temps_resolu:
		return
	var instant := _instant
	_oublier_instant()
	_sablier.remonter()
	_eclair_temps()
	_retours_en_attente.clear()
	for e in instant["blocs"]:
		if not _ramener_bloc(e):
			_retours_en_attente.append(e)   # il reviendra dès que le joueur aura quitté sa case
	if not _poids_mode() and _orange_leves != instant["orange"]:
		basculer_plots(_sablier.position + Vector2(8, 8))
	_maj_levres()
	verifier_plaques()


# Ramène un bloc à sa place de l'instant retenu ; faux s'il ne peut pas encore (le joueur est sur sa case ou sur son trou).
func _ramener_bloc(e: Dictionary) -> bool:
	var bloc: Bloc = e["bloc"]
	var cible: Vector2i = e["case"]
	if bloc.case == cible and bloc._comble == e["tombe"]:
		return true
	# jamais un bloc qui réapparaît sous les pieds du joueur, ni un trou qui se rouvre sous lui
	if _joueur_touche(cible) or (bloc._comble and _joueur_touche(bloc.case)):
		return false
	if not e["tombe"] and _occupe.has(cible) and _occupe[cible] != bloc:
		return true   # la place est prise par autre chose : le bloc reste où il est
	var depuis := bloc.position
	if bloc._comble:
		_rouvrir_trou(bloc.case)
	elif _occupe.get(bloc.case) == bloc:
		liberer(bloc.case)
	bloc.revenir(cible)
	_trainee_temps(depuis + Vector2(8, 8), Vector2(cible * TUILE) + Vector2(8, 8))
	occuper(cible, bloc)
	if e["tombe"]:
		bloc_arrive(bloc)   # à l'instant retenu, il était dans un trou : il y retombe
	return true


func _rouvrir_trou(c: Vector2i) -> void:
	var trou: Dictionary = _eaux_a_combler[c]
	trou["pont"] = null
	trou["sprite"].visible = true
	_puits_vide(trou["sprite"])
	trou["dalle"].visible = false
	trou["corps"].process_mode = Node.PROCESS_MODE_INHERIT
	for k in trou["corps"].get_children():
		k.set_deferred("disabled", false)


# La boîte des pieds du joueur (8 x 6) touche-t-elle cette case ?
func _joueur_touche(c: Vector2i) -> bool:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return false
	var pieds := to_local(joueur.global_position) + Vector2(0, 5)
	return Rect2(pieds - Vector2(4, 3), Vector2(8, 6)).intersects(Rect2(Vector2(c * TUILE), Vector2(TUILE, TUILE)))


# Traînée violette entre l'ancienne et la nouvelle place d'un bloc qui remonte le temps.
func _trainee_temps(a: Vector2, b: Vector2) -> void:
	var ligne := Line2D.new()
	ligne.points = PackedVector2Array([a, b])
	ligne.width = 10.0
	ligne.default_color = Color(VIOLET_TEMPS, 0.7)
	ligne.begin_cap_mode = Line2D.LINE_CAP_ROUND
	ligne.end_cap_mode = Line2D.LINE_CAP_ROUND
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ligne.material = m
	ligne.z_index = 2
	add_child(ligne)
	var t := ligne.create_tween()
	t.tween_property(ligne, "width", 2.0, 0.5)
	t.parallel().tween_property(ligne, "modulate:a", 0.0, 0.5)
	t.tween_callback(ligne.queue_free)
	# poussière de sable violette le long du trajet
	var p := CPUParticles2D.new()
	p.position = b
	p.one_shot = true
	p.explosiveness = 0.8
	p.amount = 16
	p.lifetime = 0.7
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 6.0
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, -10)
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 18.0
	p.color = Color(0.9, 0.7, 1.0, 0.9)
	p.z_index = 2
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


# Un voile violet traverse la salle : le temps recule.
func _eclair_temps() -> void:
	var voile := ColorRect.new()
	voile.size = Vector2(TAILLE_SALLE)
	voile.color = Color(VIOLET_TEMPS, 0.0)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voile.z_index = 3
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	voile.material = m
	add_child(voile)
	var t := voile.create_tween()
	t.tween_property(voile, "color:a", 0.32, 0.12)
	t.tween_property(voile, "color:a", 0.0, 0.6)
	t.tween_callback(voile.queue_free)
	Etat.secousse.emit()


# Salle du sablier réussie : le sablier s'éteint, les plots restent baissés, un pont de pierre rebouche le gouffre (`colonne_pont`).
func _resoudre_temps(instantane: bool) -> void:
	_temps_resolu = true
	_oublier_instant()
	_sablier.endormir()
	_plots_baisses = true
	for plot in _plots:
		plot.regler(false)
	if colonne_pont >= 0:
		for c in _eaux_a_combler.keys():
			var trou: Dictionary = _eaux_a_combler[c]
			if c.x != colonne_pont or trou["pont"] != null or _occupe.has(c):
				continue
			trou["pont"] = true
			trou["corps"].process_mode = Node.PROCESS_MODE_DISABLED
			for k in trou["corps"].get_children():
				k.set_deferred("disabled", true)
			trou["sprite"].visible = false
			var dalle: Sprite2D = trou["dalle"]
			dalle.visible = true
			if not instantane:
				dalle.modulate = Color(2.0, 1.4, 2.4)
				dalle.create_tween().tween_property(dalle, "modulate", Color(1, 1, 1), 0.8)
		_maj_levres()


# --- Reflet ----------------------------------------------------------------------

# Le reflet est créé à la 1re image où le joueur est dans la salle (il copie son apparence),
# remis à son départ à chaque entrée dans la salle ; il presse les boutons et occupe les dalles du reflet.
func _gerer_reflet() -> void:
	var courante := grille == Etat.salle_courante
	var resolu := Etat.est(drapeau_reflet)
	if courante and not _etait_courante and not resolu:
		var joueur := get_tree().get_first_node_in_group("joueur")
		if _reflet == null and joueur != null:
			_reflet = Reflet.new()
			add_child(_reflet)
			_reflet.initialiser(self, _case_reflet, joueur, sombre)
		elif _reflet != null and is_instance_valid(_reflet):
			_reflet.reinitialiser()
	_etait_courante = courante
	if not courante or _reflet == null or not is_instance_valid(_reflet):
		return
	if not _boutons.is_empty():
		# Boutons : le reflet les enfonce (un bouton enfoncé une fois suffit à ouvrir pour de bon)
		verifier_plaques()
	# Dalles du reflet : allumées quand quelqu'un est dessus ; toutes à la fois = gagné
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	var case_joueur := case_des_pieds(joueur.global_position) if joueur != null else Vector2i(-99, -99)
	var toutes := not _dalles_reflet.is_empty()
	for c in _dalles_reflet:
		var occupee: bool = c == case_joueur or _reflet_sur(c)
		_dalles_reflet[c].texture = _image("dalle_reflet_on" if occupee else "dalle_reflet")
		toutes = toutes and occupee
	if toutes and not resolu and drapeau_reflet != "":
		Etat.poser(drapeau_reflet)
		_reflet.disparaitre()
		Etat.annoncer("Le reflet se fond dans la lumière...")


# Le joueur a-t-il les pieds sur cette case ?
func _joueur_sur(c: Vector2i) -> bool:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	return joueur != null and case_des_pieds(joueur.global_position) == c


# Centre du premier bouton (l'onde des plots part de là quand on le relâche).
func _origine_bouton() -> Vector2:
	for cellule in _boutons:
		return Vector2(cellule * TUILE) + Vector2(8, 8)
	return Vector2(-1, -1)


# Le reflet a-t-il les pieds sur cette case ?
func _reflet_sur(c: Vector2i) -> bool:
	if _reflet == null or not is_instance_valid(_reflet) or not _reflet.is_physics_processing():
		return false
	var pied := _reflet.position + Vector2(0, 5)
	return Vector2i(floori(pied.x / TUILE), floori(pied.y / TUILE)) == c


# La salle prévient le joueur qu'il est sur un terrain glacé (seulement la salle où il se trouve).
func _annoncer_glace() -> void:
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur == null:
		return
	if grille == Etat.salle_courante:
		joueur.terrain = self
	elif joueur.terrain == self:
		joueur.terrain = null


# Case (de cette salle) sous les pieds d'un personnage dont on donne la position dans le monde.
func case_des_pieds(position_monde: Vector2) -> Vector2i:
	var pied := to_local(position_monde) + Vector2(0, 5)
	return Vector2i(floori(pied.x / TUILE), floori(pied.y / TUILE))


# Position (dans le monde) du joueur debout au centre de la case : ses pieds sont 5 px sous son centre.
func position_sur_case(c: Vector2i) -> Vector2:
	return global_position + Vector2(c * TUILE) + Vector2(8, 3)


var _glace_connue := -1
func _salle_de_glace() -> bool:
	if _glace_connue < 0:
		_glace_connue = 1 if "".join(layout).contains("i") else 0
	return _glace_connue == 1


func est_glace(c: Vector2i) -> bool:
	return c.y >= 0 and c.y < layout.size() and c.x >= 0 and c.x < layout[c.y].length() and "ip".contains(layout[c.y][c.x])


# Une case où l'on ne peut pas entrer en glissant : mur, objet solide, bloc, plot levé, porte fermée...
func case_bloquee(c: Vector2i) -> bool:
	if c.y < 0 or c.y >= layout.size() or c.x < 0 or c.x >= layout[c.y].length():
		return true
	if _est_mur(c.x, c.y) or SOLIDES.contains(layout[c.y][c.x]):
		return true
	var occupant = _occupe.get(c)
	if occupant == null or not is_instance_valid(occupant):
		return false
	return not (occupant is Porte and occupant.ouverte)


# Depuis la case de glace `c`, on glisse dans la direction `d` : on avance tant que la case suivante
# est libre et glacée ; une case libre NON glacée (sol, plot baissé) arrête la glissade dessus.
func destination_glissade(c: Vector2i, d: Vector2i) -> Vector2i:
	for _i in 100:
		var suivante := c + d
		if case_bloquee(suivante):
			return c
		c = suivante
		if not est_glace(c):
			return c
	return c


# Le joueur, arrêté sur la glace, pousse vers la case `c` : s'il y a un bloc, il le pousse (le bloc glisse aussi).
func pousser_bloc(c: Vector2i, d: Vector2i) -> bool:
	var occupant = _occupe.get(c)
	if occupant is Bloc:
		occupant.pousser(d)
		return true
	return false


# --- Pics, séries d'images ------------------------------------------------------

# Les pieds du joueur sur des pics sortis : retour au début de la salle (comme une chute).
func _surveiller_pics() -> void:
	if _pique:
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return
	var pied := to_local(joueur.global_position) + Vector2(0, 5)
	var c := Vector2i(floori(pied.x / TUILE), floori(pied.y / TUILE))
	if _pics.has(c) and _pics[c].dangereux:
		_pique = true
		if pics_doux:
			_piquer_doucement(joueur)
		else:
			Etat.pique.emit(retour)
	elif pics_doux and not _pics.has(c):
		_case_sure = c


# --- Pics doux (salle 3c) -----------------------------------------------------------

# Rainure de pierre sur les bords d'une bande de pics (côtés sans pics) : on lit un mécanisme encastré dans le sol.
func _rainurer_pics(x: int, y: int, pos: Vector2) -> void:
	for cote in [-1, 1]:
		var v := Vector2i(x + cote, y)
		if v.y < layout.size() and v.x >= 0 and v.x < layout[v.y].length() and layout[v.y][v.x] == "Z":
			continue
		var bord := 0.0 if cote < 0 else TUILE - 2.0
		var sombre_r := ColorRect.new()
		sombre_r.color = Color(0.06, 0.06, 0.09, 0.75)
		sombre_r.size = Vector2(1, TUILE)
		sombre_r.position = pos + Vector2(bord + (1.0 if cote < 0 else 0.0), 0)
		sombre_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(sombre_r)
		var clair := ColorRect.new()
		clair.color = Color(0.75, 0.78, 0.85, 0.35)
		clair.size = Vector2(1, TUILE)
		clair.position = pos + Vector2(bord + (0.0 if cote < 0 else 1.0), 0)
		clair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(clair)
var _case_sure := Vector2i(-1, -1)   # dernière case hors des pics où le joueur avait les pieds

# Touché : petit cri, éclair rouge, le joueur est ramené sur sa dernière case sûre. La mélodie et le bloc ne bougent pas.
func _piquer_doucement(joueur: Node2D) -> void:
	_jouer_effet("res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Hit1.wav", -2.0)
	joueur.set_physics_process(false)
	joueur.velocity = Vector2.ZERO
	var sprite: Node2D = joueur.get("sprite")
	if sprite != null:
		sprite.modulate = Color(1.0, 0.35, 0.35)
	var cible := joueur.global_position
	if _case_sure.x >= 0:
		cible = to_global(Vector2(_case_sure) * TUILE + Vector2(TUILE / 2.0, TUILE / 2.0 - 5.0))
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(joueur, "global_position", cible, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if sprite != null:
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.25)
	tw.tween_callback(func() -> void:
		joueur.set_physics_process(true)
		_pique = false)


# Le bloc est entré dans une bande de pics : toute la bande (cases Z voisines) se bloque, rentrée, pour de bon (jusqu'à R).
func _case_interrupteur() -> Vector2i:
	var morceaux := trou_interrupteur.split(" ")
	return Vector2i(int(morceaux[0]), int(morceaux[1]))


# L'interrupteur est enfoncé : voyant allumé, une onde dorée court du trou vers les pics fixes, qui s'enfoncent dans le sol les uns après les autres. Définitif (sauvegardé).
func _actionner_interrupteur(instantane: bool) -> void:
	if _interrupteur.is_empty() or _interrupteur.get("actionne", false):
		return
	_interrupteur["actionne"] = true
	Etat.noter("interr_%d_%d" % [grille.x, grille.y])
	var bouton: Sprite2D = _interrupteur["sprite"]
	bouton.texture = _image("interrupteur_on")
	var lueur := Lumiere.creer(Color(0.4, 1.0, 0.5), 0.3, 0.5)
	lueur.position = Vector2(_interrupteur["case"] * TUILE) + Vector2(8, 11)
	add_child(lueur)
	var origine: Vector2 = Vector2(_interrupteur["case"] * TUILE) + Vector2(8, 8)
	for c in _pics.keys():
		var p: Pics = _pics[c]
		if p.fixe and not p.coince:
			var delai := 0.0 if instantane else origine.distance_to(Vector2(c * TUILE) + Vector2(8, 8)) / 140.0
			p.rentrer(delai, instantane)
	if not instantane:
		_jouer_effet("res://Assets/Ninja_adventure/Audio/Sounds/Magic & Skill/Magic2.wav", -4.0)
		_jouer_effet("res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Impact5.wav", -8.0)
		Etat.secousse.emit()


func _coincer_bande(depart: Vector2i) -> void:
	var a_voir := [depart]
	var vus := {depart: true}
	while not a_voir.is_empty():
		var c: Vector2i = a_voir.pop_back()
		_pics[c].coincer(c == depart)
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var v: Vector2i = c + d
			if _pics.has(v) and not vus.has(v):
				vus[v] = true
				a_voir.append(v)
	_jouer_effet("res://Assets/Ninja_adventure/Audio/Sounds/Hit & Impact/Impact5.wav", -3.0)
	Etat.secousse.emit()


# La rangée la plus haute d'une colonne de pics (c'est elle qui fait le bruit).
func _premiere_rangee_pics(x: int) -> int:
	for y in layout.size():
		if layout[y][x] == "Z":
			return y
	return -1


# Images numérotées : prefixe1, prefixe2... prefixeN.
func _images_serie(prefixe: String, n: int) -> Array[Texture2D]:
	var liste: Array[Texture2D] = []
	for i in n:
		liste.append(_image(prefixe + str(i + 1)))
	return liste


# Un coup sur le cristal commutateur : les plots levés se baissent, les baissés se lèvent.
# `origine` (position du cristal dans la salle) : si elle est donnée, le changement GAGNE les plots de proche en proche
# (onde de couleur, 600 px/s) au lieu d'être instantané. Sans origine (touche R) : tout d'un coup.
func basculer_plots(origine := Vector2(-1.0, -1.0)) -> void:
	if _plots_baisses:
		return   # salle du sablier réussie : les plots restent baissés
	_orange_leves = not _orange_leves
	var avec_onde := origine.x >= 0.0 and not _chargement
	if avec_onde:
		OndePlots.jouer(self, origine, _orange_leves)
	for plot in _plots:
		if avec_onde:
			var delai := origine.distance_to(plot.position + Vector2(8, 8)) / OndePlots.VITESSE
			_regler_plot_apres(plot, delai)
		else:
			plot.regler((plot.couleur == Plot.ORANGE) == _orange_leves)
	for cristal in _commutateurs:
		cristal.colorer(_orange_leves)


# L'état voulu est relu au moment où l'onde arrive (deux coups rapprochés restent cohérents).
func _regler_plot_apres(plot: Plot, delai: float) -> void:
	await get_tree().create_timer(delai).timeout
	if is_instance_valid(plot):
		plot.regler((plot.couleur == Plot.ORANGE) == _orange_leves)


# --- Les mèches (plume 2b : « La mèche ») ------------------------------------------------------
func _poser_barricade(c: Vector2i) -> void:
	if _barricades.has(c):
		return
	var b := Barricade.new()
	b.position = Vector2(c.x * TUILE, c.y * TUILE)
	add_child(b)
	b.initialiser(self, c)
	_barricades[c] = b


func barricade_en(c: Vector2i):
	return _barricades.get(c)


# Appelé par une palissade qui prend feu (rien à faire pour l'instant : le passage s'ouvre case par case).
func barricade_allumee(_b: Barricade) -> void:
	pass


# L'eau éteint la lance enflammée du joueur.
func _surveiller_flaques() -> void:
	var joueur = get_tree().get_first_node_in_group("joueur")
	if joueur != null and joueur.a_feu() and _flaques.has(case_des_pieds(joueur.global_position)):
		joueur.eteindre_feu(true)


# --- Les braseros « tête de coq » : on les allume dans l'ordre du tracé, avant qu'ils s'éteignent -------------
# Un trait doré pâle est gravé au sol entre les braseros (visible même dans le noir). Le prochain à allumer pulse ;
# un mauvais brasero, ou trop de lenteur, éteint tout. Quand le dessin est complet, il s'embrase et la porte s'ouvre.

# Met les braseros dans l'ordre du chemin (une seule fois, au premier appel).
func _ordonner_braseros() -> void:
	var rang := {}
	for i in chemin_braseros.size():
		var xy := chemin_braseros[i].split(" ")
		rang[Vector2i(int(xy[0]), int(xy[1]))] = i
	_braseros.sort_custom(func(a: Brasero, b: Brasero) -> bool:
		return rang.get(Vector2i(a.position / TUILE), 0) < rang.get(Vector2i(b.position / TUILE), 0))
	if _calque_chemin == null:
		var calque := CanvasLayer.new()
		calque.follow_viewport_enabled = true   # au-dessus de l'obscurité : le dessin se voit dans le noir
		add_child(calque)
		_calque_chemin = Node2D.new()
		_calque_chemin.position = position
		_calque_chemin.draw.connect(_dessiner_chemin)
		calque.add_child(_calque_chemin)
		_braseros[0].attendu = true


# Appelé par un brasero frappé : vrai s'il est bien le prochain de la série.
func brasero_frappe(b: Brasero) -> bool:
	var rang := _braseros.find(b)
	if rang != _ordre:
		_echouer()
		return false
	if _ordre == 0:
		_t_chemin = 0.0
	b.attendu = false
	_ordre += 1
	if _ordre < _braseros.size():
		_braseros[_ordre].attendu = true
	return true


# Erreur ou temps écoulé : tout s'éteint, on recommence.
func _echouer() -> void:
	_echec_t = 0.6
	_ordre = 0
	_t_chemin = 0.0
	for brasero in _braseros:
		if brasero.allume and not brasero.verrouille:
			brasero.eteindre()
	_rearmer_chemin()
	var son = load(SON_ERREUR)
	if son:
		var lecteur := AudioStreamPlayer.new()
		lecteur.stream = son
		lecteur.volume_db = -4.0
		add_child(lecteur)
		lecteur.play()
		lecteur.finished.connect(lecteur.queue_free)


# Tout est éteint : seul le premier brasero de la série pulse.
func _rearmer_chemin() -> void:
	for brasero in _braseros:
		brasero.attendu = false
		brasero.vie = 1.0
	if not _braseros.is_empty():
		_braseros[0].attendu = true


func _gerer_chemin(delta: float) -> void:
	if _calque_chemin == null:
		if _braseros.is_empty():
			return
		_ordonner_braseros()
	if _braseros[0].verrouille:
		if grille == Etat.salle_courante:
			_calque_chemin.queue_redraw()
		return
	if _ordre > 0:
		_t_chemin += delta
		var vie := clampf(1.0 - _t_chemin / duree_chemin, 0.0, 1.0)
		for brasero in _braseros:
			brasero.vie = vie
		if _t_chemin >= duree_chemin:
			_echouer()
	_echec_t = maxf(0.0, _echec_t - delta)
	if grille == Etat.salle_courante:
		_calque_chemin.queue_redraw()


# Le tracé de la tête de coq : pointillé pâle ; les segments déjà reliés brillent ; l'anneau marque le prochain brasero.
func _dessiner_chemin() -> void:
	var n := _braseros.size()
	if n < 2:
		return
	var pts: Array[Vector2] = []
	for b in _braseros:
		pts.append(b.position + Vector2(8, 8))
	var resolu := _braseros[0].verrouille
	var pulse := 0.5 + 0.5 * sin(_temps * 4.0)
	var pale := Color(1.0, 0.8, 0.35, 0.30)
	if _echec_t > 0.0:
		pale = Color(1.0, 0.25, 0.2, 0.3 + 0.7 * _echec_t / 0.6)
	var contour := n - 1   # le dernier brasero est l'œil : il n'est pas relié par un trait
	for i in contour:
		var a := pts[i]
		var c := pts[(i + 1) % contour]   # le dernier trait referme le contour (cou)
		var allume_a: bool = _braseros[i].allume
		var allume_c: bool = _braseros[(i + 1) % contour].allume
		var relie := resolu or (i + 1 < contour and allume_a and allume_c) or (i + 1 == contour and resolu)
		if relie:
			var force := 0.85 + (0.15 * pulse if resolu else 0.0)
			_calque_chemin.draw_line(a, c, Color(1.0, 0.7, 0.2, 0.30 * force), 6.0)
			_calque_chemin.draw_line(a, c, Color(1.0, 0.92, 0.6, 0.95 * force), 2.0)
		else:
			_calque_chemin.draw_dashed_line(a, c, pale, 1.0, 3.0)
	# l'œil
	var oeil := pts[n - 1]
	if _braseros[n - 1].allume:
		_calque_chemin.draw_circle(oeil, 5.0, Color(1.0, 0.85, 0.4, 0.5))
	else:
		_calque_chemin.draw_arc(oeil, 6.0, 0, TAU, 20, pale, 1.0)
	# prochain brasero à allumer : anneau qui pulse
	if not resolu and _ordre < n:
		_calque_chemin.draw_arc(pts[_ordre], 9.0 + 2.0 * pulse, 0, TAU, 24, Color(1.0, 0.9, 0.5, 0.5 + 0.4 * pulse), 1.5)


# Appelé par un brasero qui vient de s'allumer : si tous brûlent en même temps, c'est gagné.
func verifier_braseros() -> void:
	if drapeau_braseros == "":
		return   # braseros sans énigme (ex. pour détourner le regard des sentinelles)
	for brasero in _braseros:
		if not brasero.allume:
			return
	for brasero in _braseros:
		brasero.verrouiller()
	Etat.poser(drapeau_braseros)


# Mode développeur : une case libre où poser le joueur, le plus près possible de l'entrée du bas (12, 11).
# Renvoie la position (dans le monde) du centre du joueur.
func point_arrivee() -> Vector2:
	var meilleure := Vector2i(12, 11)
	var meilleure_distance := 1000000
	for y in range(EPAISSEUR, layout.size() - EPAISSEUR):
		for x in range(EPAISSEUR, layout[y].length() - EPAISSEUR):
			var c := Vector2i(x, y)
			if ".TPF".contains(layout[y][x]) and not _occupe.has(c):
				var d := (c - Vector2i(12, 11)).length_squared()
				if d < meilleure_distance:
					meilleure = c
					meilleure_distance = d
	return position + Vector2(meilleure * TUILE) + Vector2(8, 3)   # les pieds du joueur au centre de la case


# --- Sentinelles -----------------------------------------------------------------

# Calque des cônes et des bulles : dans un CanvasLayer qui suit la caméra, pour rester visible
# même dans une salle sombre (l'obscurité, CanvasModulate, ne touche que le monde).
func _calque_sentinelles() -> Node2D:
	if _calque_regards == null:
		var calque := CanvasLayer.new()
		calque.follow_viewport_enabled = true
		add_child(calque)
		_calque_regards = Node2D.new()
		_calque_regards.position = position
		_calque_regards.draw.connect(_dessiner_regards)
		calque.add_child(_calque_regards)
	return _calque_regards


# Chaque image : les sentinelles tournent la tête (ou fixent la flamme la plus proche),
# on calcule leur cône de vision, et si les pieds du joueur sont dedans, il est repéré.
func _surveiller(delta: float) -> void:
	_cones.clear()
	_cones_clignotent.clear()
	var au_repos := Etat.est(drapeau_repos)
	for sentinelle in _sentinelles:
		if au_repos:
			sentinelle.endormir()
			continue
		var entend := _bruit_reste > 0.0 and Vector2(sentinelle.case).distance_to(Vector2(_bruit_case)) <= PORTEE_BRUIT
		var flamme := _direction_vers_bruit(sentinelle) if entend else _direction_attiree(sentinelle)
		var attiree := flamme != Vector2i.ZERO
		sentinelle.regarder(flamme if attiree else sentinelle.direction_normale(), attiree)
		sentinelle.avancer(delta)
		if attiree and not _flamme_vue:
			_flamme_vue = true
			pass   # (aucun texte : la bulle « ? » au-dessus de la sentinelle suffit)
		_cones.append(_cone(sentinelle))
		_cones_clignotent.append(sentinelle.va_tourner() or (entend and _bruit_reste < PREAVIS_BRUIT))
	if _bruit_reste > 0.0:
		_bruit_reste = maxf(0.0, _bruit_reste - delta)
	_calque_regards.queue_redraw()
	if au_repos or _repere:
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return
	var pied := to_local(joueur.global_position) + Vector2(0, 5)   # les pieds du joueur
	for sentinelle in _sentinelles:
		if _voit(sentinelle, pied):
			_repere = true
			sentinelle.alerter()
			Etat.repere.emit(retour)
			return


# Une flamme allumée attire le regard : direction du brasero allumé le plus proche (ZERO s'il n'y en a pas).
func _direction_attiree(sentinelle: Sentinelle) -> Vector2i:
	var meilleur: Brasero = null
	var meilleure_distance := INF
	for brasero in _braseros:
		var d := Vector2(sentinelle.case).distance_squared_to(brasero.position / TUILE)
		if brasero.allume and d <= PORTEE_FLAMME * PORTEE_FLAMME and d < meilleure_distance:
			meilleur = brasero
			meilleure_distance = d
	if meilleur == null:
		return Vector2i.ZERO
	var vers := meilleur.position / TUILE - Vector2(sentinelle.case)
	if absf(vers.x) >= absf(vers.y):
		return Vector2i(signi(roundi(vers.x)), 0)
	return Vector2i(0, signi(roundi(vers.y)))


# Pot sonore : un pot doré dont l'éclat et les ondes disent « je fais du bruit » (Scripts/pot_sonore.gd).
func _creer_pot_sonore(c: Vector2i, avec_effet := false) -> void:
	var pot := PotSonore.new()
	pot.position = Vector2(c * TUILE)
	add_child(pot)
	var image_pot := _image("pot_sonore")   # pot doré Gemini (Outils/traiter_pots_sonores.py) ; repli : un pot ocre teinté
	pot.initialiser(image_pot if image_pot != null else _image("pot_4"), PotSonore.OR)
	pot.decorer(_image("sonore_anneaux"), _image("pot_sonore_brise"), image_pot != null)
	pot.add_to_group("frappable")   # l'anneau d'aide (après 50 s d'inactivité) le montre
	if sombre:
		_poser_lumiere(Vector2(c * TUILE) + Vector2(8, 8), 26.0)   # le pot doré luit dans le noir (il faut pouvoir le repérer)
	pot.bruit_fait.connect(_sur_bruit.bind(c))
	_suivre(pot, c)
	if avec_effet:   # le pot se reforme : il apparaît en fondu, avec une petite onde dorée
		pot.modulate.a = 0.0
		pot.create_tween().tween_property(pot, "modulate:a", 1.0, 0.8)
		OndeSonore.jouer(self, Vector2(c * TUILE) + Vector2(8, 8), 0.3)


# Le pot sonore éclate : l'onde de bruit part du pot, toutes les sentinelles de la salle tournent la tête vers lui un moment.
func _sur_bruit(c: Vector2i) -> void:
	_bruit_case = c
	_bruit_reste = duree_bruit
	OndeSonore.jouer(self, Vector2(c * TUILE) + Vector2(8, 8))
	_reformer_apres(c, duree_bruit + DELAI_REFORME)


# Un pot sonore brisé SE REFORME un peu après la fin du bruit : on ne reste jamais coincé sans pot (ex. pot cassé avant d'avoir allumé le brasero).
func _reformer_apres(c: Vector2i, delai: float) -> void:
	await get_tree().create_timer(delai).timeout
	_reformer_pot(c)


func _reformer_pot(c: Vector2i) -> void:
	if not is_inside_tree() or _occupe.has(c):
		return   # déjà revenu (la salle a recommencé entre-temps)
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur != null and Rect2(Vector2(c * TUILE), Vector2(TUILE, TUILE)).has_point(to_local(joueur.global_position) + Vector2(0, 5)):
		_reformer_apres(c, 0.5)   # le joueur se tient sur la case : on réessaie dans un instant
		return
	_creer_pot_sonore(c, true)


# Vers où regarder pour fixer le bruit : l'axe (haut, bas, gauche, droite) le plus proche de la direction du pot.
func _direction_vers_bruit(sentinelle: Sentinelle) -> Vector2i:
	var vers := Vector2(_bruit_case - sentinelle.case)
	if absf(vers.x) >= absf(vers.y):
		return Vector2i(signi(roundi(vers.x)), 0)
	return Vector2i(0, signi(roundi(vers.y)))


func _oeil(sentinelle: Sentinelle) -> Vector2:
	return Vector2(sentinelle.case * TUILE) + Vector2(8, 8)


# Le cône : on lance des rayons en éventail depuis l'œil ; chacun s'arrête au premier obstacle.
func _cone(sentinelle: Sentinelle) -> PackedVector2Array:
	var oeil := _oeil(sentinelle)
	var points := PackedVector2Array([oeil])
	for i in RAYONS_CONE + 1:
		var a := sentinelle.angle - DEMI_ANGLE + 2.0 * DEMI_ANGLE * i / RAYONS_CONE
		points.append(oeil + Vector2.from_angle(a) * _portee_libre(oeil, a, sentinelle.case))
	return points


# Jusqu'où (en pixels) la vue porte dans cette direction avant de heurter un obstacle.
func _portee_libre(oeil: Vector2, a: float, case_sentinelle: Vector2i) -> float:
	var direction := Vector2.from_angle(a)
	var d := 0.0
	var portee := float(PORTEE_REGARD * TUILE)
	while d < portee:
		d += 2.0
		var p := oeil + direction * d
		var c := Vector2i(floori(p.x / TUILE), floori(p.y / TUILE))
		if c != case_sentinelle and _opaque(c):
			return d - 2.0
	return portee


# Vrai si le point est dans le cône de la sentinelle : assez près, dans l'angle, et rien ne cache la vue.
func _voit(sentinelle: Sentinelle, point: Vector2) -> bool:
	var oeil := _oeil(sentinelle)
	var vers := point - oeil
	if vers.length() > PORTEE_REGARD * TUILE:
		return false
	if absf(angle_difference(sentinelle.angle, vers.angle())) > DEMI_ANGLE:
		return false
	return _portee_libre(oeil, vers.angle(), sentinelle.case) >= vers.length() - 1.0


# Une case cache la vue : murs, statues, braseros, et tout ce qui occupe une case (blocs, pots, portes...).
func _opaque(c: Vector2i) -> bool:
	if c.y < 0 or c.y >= layout.size() or c.x < 0 or c.x >= layout[c.y].length():
		return true
	if "#SOBKRkc".contains(layout[c.y][c.x]):
		return true
	var occupant = _occupe.get(c)
	if occupant == null or not is_instance_valid(occupant):
		return false
	# Une porte ouverte (même si sa grille n'a pas fini de disparaître) laisse passer le regard et le rayon
	return not (occupant is Porte and occupant.ouverte)


# Dessine les cônes : un FAISCEAU DE LUMIÈRE en 3 bandes plates (chaque bande plus pâle que la précédente, comme un projecteur),
# sans contour fil de fer ; seul le bord extérieur est souligné d'un trait léger. Une petite lueur marque l'œil.
# Le faisceau clignote juste avant que la sentinelle tourne, et devient rouge quand le joueur est repéré.
func _dessiner_regards() -> void:
	var portee := float(PORTEE_REGARD * TUILE)
	var respiration := 0.92 + 0.08 * sin(_temps * 2.4)   # le faisceau « respire » doucement
	for n in _cones.size():
		var points := _cones[n]
		var oeil := points[0]
		var couleur := COULEUR_REPERE if _repere else COULEUR_REGARD
		if not _repere and _cones_clignotent[n] and int(_temps * 8.0) % 2 == 0:
			couleur.a *= 0.4
		couleur.a *= respiration
		# 3 bandes emboîtées : la plus lointaine d'abord (la plus pâle), les autres par-dessus s'additionnent
		for bande: int in [3, 2, 1]:
			var limite: float = portee * float(bande) / 3.0
			var teinte := couleur
			teinte.a = couleur.a * 0.5 * (1.0 if bande == 1 else 0.7 if bande == 2 else 0.5)
			var couleurs := PackedColorArray([teinte, teinte, teinte])
			for i in range(1, points.size() - 1):
				var p1 := oeil + (points[i] - oeil).limit_length(limite)
				var p2 := oeil + (points[i + 1] - oeil).limit_length(limite)
				_calque_regards.draw_primitive(PackedVector2Array([oeil, p1, p2]), couleurs, PackedVector2Array())
		# Trait léger sur le bord de la bande la plus lointaine, qui s'estompe vers le bout
		var bord := couleur
		bord.a = minf(1.0, couleur.a * 0.9)
		for i in range(1, points.size() - 1):
			var p1 := oeil + (points[i] - oeil).limit_length(portee)
			var p2 := oeil + (points[i + 1] - oeil).limit_length(portee)
			if (p1 - oeil).length() >= portee - 1.0 or i == 1 or i == points.size() - 2:
				_calque_regards.draw_line(p1, p2, bord, 1.0)
		_calque_regards.draw_line(oeil, oeil + (points[1] - oeil).limit_length(portee), bord, 1.0)
		_calque_regards.draw_line(oeil, oeil + (points[points.size() - 1] - oeil).limit_length(portee), bord, 1.0)
		_calque_regards.draw_circle(oeil, 2.5, Color(1.0, 1.0, 0.9, 0.5 * respiration))


# --- Rayon de lumière --------------------------------------------------------------

# Suit le rayon case par case depuis le soleil : il rebondit sur les miroirs et s'arrête sur le premier obstacle.
func _tracer_rayon() -> void:
	var c := _source
	var dir := _dir_source
	_points_rayon = PackedVector2Array([_centre(c)])
	var cases: Array[Vector2i] = []
	var sur_statue := false
	var bute := Vector2i(-99, -99)
	for _i in 300:   # sécurité : jamais plus de 300 cases (le rayon pourrait tourner en rond entre miroirs)
		var suivante := c + dir
		if _miroirs.has(suivante):
			_points_rayon.append(_centre(suivante))
			dir = _miroirs[suivante].renvoyer(dir)
			c = suivante
			continue
		if suivante == _case_cible:
			_points_rayon.append(_centre(suivante) - Vector2(dir) * 5.0)
			if not _cible.allumee:
				_cible.allumer()
				Etat.poser(drapeau_rayon)
			break
		if suivante == _case_chanteur:
			_points_rayon.append(_centre(suivante) - Vector2(dir) * 5.0)
			sur_statue = true
			break
		if _opaque(suivante):
			_points_rayon.append(_centre(c) + Vector2(dir) * 8.0)
			bute = suivante
			break
		c = suivante
		cases.append(c)
	_bruler_pilier(bute)
	# Le coq chante quand le soleil se lève sur lui !
	if sur_statue and not _statue_au_soleil:
		jouer_melodie()
	if sur_statue != _statue_au_soleil and _chanteur != null:
		_chanteur.soleil(sur_statue)
	_statue_au_soleil = sur_statue
	_calque_rayon.queue_redraw()
	if sombre:
		_eclairer_rayon(cases)


func _centre(c: Vector2i) -> Vector2:
	return Vector2(c * TUILE) + Vector2(8, 8)


# Dans une salle sombre, le rayon éclaire son chemin : une lumière toutes les 2 cases.
# Le pilier qui arrête le rayon montre une brûlure dorée (on comprend pourquoi la lumière s'arrête là).
func _bruler_pilier(c: Vector2i) -> void:
	if c == _pilier_brule:
		return
	if _piliers.has(_pilier_brule):
		_piliers[_pilier_brule].texture = _image("pilier")
	_pilier_brule = c
	if _piliers.has(c):
		_piliers[c].texture = _image("pilier_brule")


func _eclairer_rayon(cases: Array[Vector2i]) -> void:
	var n := 0
	for i in range(0, cases.size(), 2):
		if n >= _lumieres_rayon.size():
			var l := Lumiere.creer(Color(1.0, 0.92, 0.6), 0.5, 0.9)
			add_child(l)
			_lumieres_rayon.append(l)
		_lumieres_rayon[n].position = Vector2(cases[i] * TUILE) + Vector2(8, 8)
		_lumieres_rayon[n].enabled = true
		n += 1
	for j in range(n, _lumieres_rayon.size()):
		_lumieres_rayon[j].enabled = false


# Le rayon : faisceau Gemini (Outils/traiter_rayon.py) répété bout à bout, étincelles qui défilent, éclats aux coudes et à l'arrivée.
# (Des Sprite2D, pas de draw_texture : le dessin direct de textures affichait du blanc sur certains PC.) Repli : traits dorés.
var _sprites_rayon: Array[Sprite2D] = []


func _sprite_rayon(i: int) -> Sprite2D:
	while _sprites_rayon.size() <= i:
		var sp := Sprite2D.new()
		sp.use_parent_material = true   # même matériau additif que le calque
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_calque_rayon.add_child(sp)
		_sprites_rayon.append(sp)
	return _sprites_rayon[i]


func _dessiner_rayon() -> void:
	var scintille := 0.85 + 0.15 * sin(_temps * 12.0)
	# Le rayon passe par le CENTRE DU VERRE des miroirs (qui est plus haut que le centre de leur case : le miroir est monté sur une colonne).
	var h := Vector2(0, HAUTEUR_RAYON)
	var tex_seg := _image("rayon_segment")
	var tex_etin := _image("rayon_etincelles")
	var tex_imp := _image("rayon_impact")
	if tex_seg == null:   # images absentes : anciens traits
		for i in range(_points_rayon.size() - 1):
			_calque_rayon.draw_line(_points_rayon[i] + h, _points_rayon[i + 1] + h, Color(1.0, 0.7, 0.2, 0.35 * scintille), 6.0)
			_calque_rayon.draw_line(_points_rayon[i] + h, _points_rayon[i + 1] + h, Color(1.0, 0.95, 0.7, 0.9 * scintille), 2.0)
		return
	for i in range(_points_rayon.size() - 1):   # halo doux sous le faisceau
		_calque_rayon.draw_line(_points_rayon[i] + h, _points_rayon[i + 1] + h, Color(1.0, 0.7, 0.2, 0.16 * scintille), 9.0)
	var n := 0
	for i in range(_points_rayon.size() - 1):
		var a := _points_rayon[i] + h
		var b := _points_rayon[i + 1] + h
		var longueur := a.distance_to(b)
		if longueur < 1.0:
			continue
		var rot := 0.0 if absf(b.x - a.x) >= absf(b.y - a.y) else PI / 2.0
		var seg := _sprite_rayon(n)
		n += 1
		seg.texture = tex_seg
		seg.region_enabled = true
		seg.region_rect = Rect2(0, 0, longueur, tex_seg.get_height())
		seg.position = (a + b) / 2.0
		seg.rotation = rot
		seg.scale = Vector2.ONE
		seg.modulate = Color(1, 1, 1, scintille)
		seg.visible = true
		if tex_etin != null:   # étincelles qui défilent le long du faisceau
			var et := _sprite_rayon(n)
			n += 1
			et.texture = tex_etin
			et.region_enabled = true
			et.region_rect = Rect2(fposmod(_temps * 40.0, 48.0), 0, longueur, tex_etin.get_height())
			et.position = seg.position
			et.rotation = rot
			et.scale = Vector2.ONE
			et.modulate = Color(1, 1, 1, 0.9)
			et.visible = true
	if tex_imp != null and _points_rayon.size() >= 2:   # éclats : petits aux coudes (miroirs), grand à l'arrivée
		for i in range(1, _points_rayon.size()):
			var imp := _sprite_rayon(n)
			n += 1
			imp.texture = tex_imp
			imp.region_enabled = false
			imp.position = _points_rayon[i] + h
			imp.rotation = _temps * 0.8
			var fin := i == _points_rayon.size() - 1
			imp.scale = Vector2.ONE * ((0.9 + 0.15 * sin(_temps * 9.0)) if fin else 0.5)
			imp.modulate = Color(1, 1, 1, 0.9 * scintille)
			imp.visible = true
	for j in range(n, _sprites_rayon.size()):
		_sprites_rayon[j].visible = false


# La statue du coq a été frappée : elle chante... sauf si elle attend le soleil.
func statue_frappee() -> void:
	if chanteur_au_soleil and not _statue_au_soleil:
		_jouer_son("res://Assets/Ninja_adventure/Audio/Sounds/Menu/Cancel.wav", -8.0)   # la statue reste muette : un son sourd, sans texte
		if _chanteur != null:
			_chanteur.reclamer_soleil()   # son disque solaire vacille : « il me manque la lumière »
		return
	jouer_melodie()


# --- Énigme du chant du coq ----------------------------------------------------

# La statue chante : chaque note de la mélodie fait sonner et briller sa cloche, l'une après l'autre.
func jouer_melodie() -> void:
	if _en_chant:
		return
	_en_chant = true
	_progression = 0
	for c in _cloches.values():
		c.eteindre()
	for i in melodie.length():
		var cloche: Cloche = _cloches.get(int(melodie[i]))
		if cloche != null:
			cloche.sonner(Cloche.ECLAT)
		await get_tree().create_timer(0.6).timeout
	_en_chant = false


# Appelé par une cloche frappée par le joueur.
func cloche_frappee(note: int) -> void:
	if melodie == "" or _en_chant or Etat.est(drapeau_melodie):
		return
	if str(note) == melodie[_progression]:
		_progression += 1
		var juste: Cloche = _cloches.get(note)
		if juste != null:
			juste.activer()
		if _progression == melodie.length():
			_progression = 0
			for cloche in _cloches.values():
				cloche.dorer()
			Etat.poser(drapeau_melodie)
		return
	# Fausse note : toutes les cloches s'éteignent, rougissent, et on recommence depuis le début
	_progression = 0
	for cloche in _cloches.values():
		cloche.eteindre()
		cloche.rougir()
	_jouer_son(SON_ERREUR, -6.0)


func _jouer_son(chemin: String, volume_db: float) -> void:
	var flux = load(chemin)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = volume_db
	add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)


func _sur_drapeau(nom: String) -> void:
	if nom == "":
		return
	if nom == drapeau_runes and not _runes.is_empty():
		await _allumer_runes(_chargement)   # l'énergie court jusqu'à la porte, qui ne s'ouvre qu'ensuite
	for paire in [[drapeau_porte, _portes], [drapeau_porte2, _portes2], [drapeau_serrure, _portes_cle]]:
		if nom != paire[0]:
			continue
		var liste: Array = paire[1]
		if not liste.is_empty() and grille != Etat.salle_courante and not _chargement:
			pass   # (aucun texte : la secousse et le bruit sourd de la porte suffisent)
		for porte in liste:
			if is_instance_valid(porte):
				porte.ouvrir(_chargement)


# Torches et bannières sur le mur du haut (seulement là où il y a du mur au-dessus du sol).
func _poser_details() -> void:
	if fond_image == "" and not ciel_ouvert:
		_poser_frise()
	if sombre or fond_image != "":
		return  # pas de torches dans une salle sombre
	for x in COLONNES_BANNIERES:
		if _mur_haut_libre(x):
			_poser("banniere", Vector2(x * TUILE, EPAISSEUR * TUILE - 26))
	if ciel_ouvert:   # pas de barreaux de cachot en plein air : une seule grande arche au fond (la porte vers la tour de tête)
		if _mur_haut_libre(11) and _mur_haut_libre(12):
			_poser("niche_grille", Vector2(11 * TUILE, EPAISSEUR * TUILE - 21))
	else:
		for x in (COLONNES_NICHES if niches else []):
			if _mur_haut_libre(x) and _mur_haut_libre(x + 1):
				pass   # plus de niche ni de meurtrière : elles ne s'intégraient pas au mur
	_poser_decor_mural()
	for x in COLONNES_TORCHES:
		if _mur_haut_libre(x):
			_poser_anime(TORCHE, Vector2(x * TUILE + 2, EPAISSEUR * TUILE - 24), x)
			_poser_lumiere(Vector2(x * TUILE + 8, EPAISSEUR * TUILE + 2), 52.0)
			_poser_lumiere(Vector2(x * TUILE + 8, EPAISSEUR * TUILE + 18), 44.0)   # flaque de lumière au sol, sous la torche
			_lumieres[-1].scale.y *= 0.55
			add_child(Braises.creer_braises(Vector2(x * TUILE + 8, EPAISSEUR * TUILE - 14), 2.0))


# Petits décors collés au mur du haut (planche Gemini `decor_mural.jpg`) : chaînes, fissure, toile, grille, plaque, bannière en lambeaux.
# Choix fixé par la position de la salle (jamais deux fois pareil de suite), jamais sur une torche, une bannière, une porte ou une salle d'énigme à fenêtres.
const DECOR_MURAL := ["dm_chaines", "dm_fissure", "dm_plaque", "dm_banniere", "dm_toile"]
const HAUTEUR_MURALE := {"dm_chaines": 4, "dm_fissure": 2, "dm_grille": 8, "dm_plaque": 10, "dm_banniere": 4, "dm_toile": 1}
func _poser_decor_mural() -> void:
	var graine: int = absi(grille.x * 7919 + grille.y * 104729 + 13)
	var libres: Array[int] = []
	for x in range(3, 22):
		if x in COLONNES_BANNIERES or x in COLONNES_TORCHES or (x - 1) in COLONNES_TORCHES or (x + 1) in COLONNES_TORCHES:
			continue
		if _mur_haut_libre(x) and _mur_haut_libre(x + 1):
			libres.append(x)
	if libres.is_empty():
		return
	for k in 2:
		var nom: String = DECOR_MURAL[(graine + k * 3) % DECOR_MURAL.size()]
		var x: int = libres[(graine / 3 + k * 7) % libres.size()]
		var img: Texture2D = _image(nom)
		if img == null:
			continue
		var pos := Vector2(x * TUILE + TUILE / 2.0 - img.get_width() / 2.0, EPAISSEUR * TUILE - 14 + HAUTEUR_MURALE[nom])
		if nom == "dm_toile":
			pos = Vector2(x * TUILE, EPAISSEUR * TUILE - 14)
		_poser(nom, pos)


# Décor des ailes repris de la FAÇADE : frise de runes dorées sur la corniche du mur du haut (elle scintille doucement),
# plumes de pierre gravées dans le mur (autant que le numéro de la plume ; elles deviennent DORÉES une fois la plume ramassée),
# fenêtres en arche dans les épines. Dans une salle sombre, la frise luit très faiblement (calque au-dessus de l'obscurité).
const EMPLACEMENTS_PLUMES := [2, 22, 5, 19, 8]
const COLONNES_FENETRES := [3, 9, 15, 21]
var _plumes_murales: Array[Sprite2D] = []

func _poser_frise() -> void:
	var parent: Node = self
	if sombre:
		var calque := CanvasLayer.new()
		calque.follow_viewport_enabled = true   # l'obscurité (CanvasModulate) ne touche pas ce calque
		add_child(calque)
		parent = Node2D.new()
		parent.position = position
		parent.modulate.a = 0.3
		calque.add_child(parent)
	for x in range(2, 23):
		if not fenetres:
			break   # la frise de runes chargeait trop les salles avec objets : on la garde seulement dans les épines (couloirs presque vides)
		var ys := _haut_du_sol(x)
		if ys < 0:
			continue
		# bandeau de symboles dorés (plume, coq, losanges, zigzag) coupé en 7 colonnes qui se suivent ; un bandeau différent tous les 7 cases
		var bandeau := ((x - 2) / 7 + grille.x * 2 + grille.y * 3 + 4000) % 4 + 1
		var rune := _sprite_dans(parent, "frise_%d_%d" % [bandeau, (x - 2) % 7], Vector2(x * TUILE, (ys - 2) * TUILE + 2))
		# aux bords d'une ouverture, le mur se termine par un liseré : on rogne 3 px de frise de ce côté pour qu'elle ne dépasse pas
		var rogne_g := 3 if _haut_du_sol(x - 1) != ys else 0
		var rogne_d := 3 if _haut_du_sol(x + 1) != ys else 0
		if rogne_g > 0 or rogne_d > 0:
			rune.region_enabled = true
			rune.region_rect = Rect2(rogne_g, 0, 16 - rogne_g - rogne_d, rune.texture.get_height())
			rune.position.x += rogne_g
		rune.modulate.a = 0.78
		var tw := create_tween().set_loops()
		tw.tween_interval(x * 0.12)
		tw.tween_property(rune, "modulate:a", 1.0, 1.1)
		tw.tween_property(rune, "modulate:a", 0.78, 1.1)
		tw.tween_interval(maxf(0.1, (23 - x) * 0.12))
	var doree := Etat.est(drapeau_plumes_gravees)
	for i in mini(plumes_gravees, EMPLACEMENTS_PLUMES.size()):
		var x: int = EMPLACEMENTS_PLUMES[i]
		var ys := _haut_du_sol(x)
		if ys >= 0:
			var plume := _sprite_dans(self, "plume_pierre_or" if doree else "plume_pierre", Vector2(x * TUILE, ys * TUILE - 21))
			_plumes_murales.append(plume)
	if not doree and drapeau_plumes_gravees != "" and not _plumes_murales.is_empty():
		Etat.drapeau_change.connect(_sur_drapeau_plumes)
	if fenetres:
		for x in COLONNES_FENETRES:
			var ys := _haut_du_sol(x)
			if ys >= 0:
				_poser("fenetre_arche", Vector2(x * TUILE + 2, ys * TUILE - 20))


# La plume vient d'être ramassée : les plumes gravées de la salle se changent en or, avec un éclat.
func _sur_drapeau_plumes(nom: String) -> void:
	if nom != drapeau_plumes_gravees:
		return
	Etat.drapeau_change.disconnect(_sur_drapeau_plumes)
	for i in _plumes_murales.size():
		var plume := _plumes_murales[i]
		var tw := create_tween()
		tw.tween_interval(0.25 * i)
		tw.tween_callback(func() -> void:
			plume.texture = _image("plume_pierre_or")
			plume.modulate = Color(2.2, 2.0, 1.4))
		tw.tween_property(plume, "modulate", Color.WHITE, 0.6)


# Tapis rouge à bordure dorée (planche Gemini, Outils/traiter_tapis.py) : la tuile dépend des tapis voisins (1 N, 2 S, 4 O, 8 E).
func _nom_tapis(x: int, y: int) -> String:
	var bits := 0
	for v in [[0, -1, 1], [0, 1, 2], [-1, 0, 4], [1, 0, 8]]:
		var yy: int = y + v[1]
		var xx: int = x + v[0]
		if yy >= 0 and yy < layout.size() and xx >= 0 and xx < layout[yy].length() and layout[yy][xx] == "T":
			bits |= v[2]
	return "tapis_%d" % bits


# Rangée du sol le plus haut dans la colonne x, s'il y a au moins 2 rangées de mur au-dessus (la corniche) ; sinon -1.
func _haut_du_sol(x: int) -> int:
	for y in layout.size():
		if _est_sol(x, y):
			return y if y >= 2 and _est_mur(x, y - 1) and _est_mur(x, y - 2) else -1
	return -1


func _sprite_dans(parent: Node, nom: String, pos: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _image(nom)
	sprite.centered = false
	sprite.position = pos
	parent.add_child(sprite)
	return sprite


# Vrai si la dernière ligne du mur du haut en (x) est un mur avec du sol juste en dessous.
# Un gouffre (cases « q ») reçoit de la vie : brume, lueurs, poussière, cailloux (voir gouffre_vie.gd).
func _poser_vie_gouffre() -> void:
	if _eaux_a_combler.is_empty():
		return
	# lèvres de pierre des bords (sud de chaque case ; côtés des dalles rebouchées) : posées APRÈS les blocs, donc DEVANT eux
	for c in _eaux_a_combler.keys():
		var e: Dictionary = _eaux_a_combler[c]
		e["levre"] = _poser("trou_levre", Vector2(c * TUILE) + Vector2(0, 13))
		e["levre_o"] = _poser("trou_levre_o", Vector2(c * TUILE))
		e["levre_e"] = _poser("trou_levre_e", Vector2(c * TUILE) + Vector2(13, 0))
	_maj_levres()
	_restaurer_pont()
	var haut := Vector2(1e9, 1e9)
	var bas := Vector2(-1e9, -1e9)
	for c in _eaux_a_combler.keys():
		haut = Vector2(minf(haut.x, c.x), minf(haut.y, c.y))
		bas = Vector2(maxf(bas.x, c.x + 1), maxf(bas.y, c.y + 1))
	var vie := GouffreVie.new()
	add_child(vie)
	vie.initialiser(Rect2(haut * TUILE, (bas - haut) * TUILE), layout)


# Ombres portées douces sous les objets fixes (statues, miroirs, braseros, piliers givrés...) : posées avant les objets, donc dessinées dessous.
const LETTRES_A_OMBRE := "SOCIkcMNBLl&$@*=}"
static var _tex_ombre: GradientTexture2D

func _poser_ombres_portees() -> void:
	if fond_image != "" or sombre:
		return
	if _tex_ombre == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0.05, 0.42))
		g.set_color(1, Color(0, 0, 0.05, 0.0))
		_tex_ombre = GradientTexture2D.new()
		_tex_ombre.gradient = g
		_tex_ombre.width = 32
		_tex_ombre.height = 32
		_tex_ombre.fill = GradientTexture2D.FILL_RADIAL
		_tex_ombre.fill_from = Vector2(0.5, 0.5)
		_tex_ombre.fill_to = Vector2(1.0, 0.5)
	for y in layout.size():
		for x in layout[y].length():
			if not LETTRES_A_OMBRE.contains(layout[y][x]):
				continue
			var ombre := Sprite2D.new()
			ombre.texture = _tex_ombre
			ombre.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			ombre.position = Vector2(x * TUILE + 8, y * TUILE + 13)
			ombre.scale = Vector2(26.0 / 32.0, 11.0 / 32.0)
			add_child(ombre)


# Vie de la salle (poussière, détails au sol, toiles, gouttes, chauve-souris, rayons) : pas dans les fonds peints ni à ciel ouvert.
func _poser_vie_salle() -> void:
	if fond_image != "" or ciel_ouvert or layout.size() < 8:
		return
	var vie := VieSalle.new()
	add_child(vie)
	vie.initialiser(self)
	if not sombre:   # ombre douce au pied des murs + vignette (les salles sombres ont déjà leur obscurité)
		var eclairage := EclairageSalle.new()
		add_child(eclairage)
		eclairage.initialiser(self)


func _mur_haut_libre(x: int) -> bool:
	return _est_mur(x, EPAISSEUR - 1) and _est_sol(x, EPAISSEUR)


# Lueur orangée (mélangée en "addition") autour d'une flamme.
func _poser_lumiere(centre: Vector2, rayon: float) -> void:
	if _tex_lumiere == null:
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.62, 0.25, 0.5))
		g.set_color(1, Color(1.0, 0.45, 0.1, 0.0))
		_tex_lumiere = GradientTexture2D.new()
		_tex_lumiere.gradient = g
		_tex_lumiere.width = 64
		_tex_lumiere.height = 64
		_tex_lumiere.fill = GradientTexture2D.FILL_RADIAL
		_tex_lumiere.fill_from = Vector2(0.5, 0.5)
		_tex_lumiere.fill_to = Vector2(1.0, 0.5)
		_mat_lumiere = CanvasItemMaterial.new()
		_mat_lumiere.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var lueur := Sprite2D.new()
	lueur.texture = _tex_lumiere
	lueur.material = _mat_lumiere
	lueur.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lueur.position = centre
	lueur.scale = Vector2.ONE * (rayon * 2.0 / 64.0)
	add_child(lueur)
	_lumieres.append(lueur)


# Fond peint : chaque flamme de l'image reçoit une lueur qui vacille (et des braises pour un vrai feu) : la peinture « vit ».
func _poser_feux_peints() -> void:
	for ligne in feux_peints:
		var m := ligne.split(" ", false)
		if m.size() < 3:
			continue
		var centre := Vector2(float(m[0]), float(m[1]))
		var avant := _lumieres.size()
		_poser_lumiere(centre + Vector2(0, 4), 22.0 if m[2] == "o" else 28.0)
		if _lumieres.size() > avant and m[2] != "o":
			_lumieres[-1].modulate = Color(0.35, 0.75, 1.6) if m[2] == "b" else Color(0.45, 0.6, 1.2, 0.7)
		if m[2] != "v":
			var braises := Braises.creer_braises(centre + Vector2(0, -2), 2.0)
			if m[2] == "b":
				braises.modulate = Color(0.4, 0.8, 1.6)
			add_child(braises)


# Pose un élément animé (alternance de plusieurs images).
func _poser_anime(noms: Array, pos: Vector2, decalage: int) -> void:
	var images: Array = []
	for nom in noms:
		images.append(_image(nom))
	var sprite := _poser(noms[0], pos)
	_animes.append({"sprite": sprite, "images": images, "decalage": decalage})


# --- Plan ---------------------------------------------------------------------

# Vrai si la case est un mur (hors de la salle = mur).
func _est_mur(x: int, y: int) -> bool:
	if y < 0 or y >= layout.size() or x < 0 or x >= layout[y].length():
		return true
	return "#R".contains(layout[y][x])


# Vrai si la case est dans la salle et n'est pas un mur (objets compris).
func _est_sol(x: int, y: int) -> bool:
	return not _est_mur(x, y)


# --- Collisions ---------------------------------------------------------------

# Ajoute une boîte de collision à chaque mur et objet solide.
func _creer_collisions() -> void:
	var corps := StaticBody2D.new()
	add_child(corps)
	for y in layout.size():
		for x in layout[y].length():
			if SOLIDES.contains(layout[y][x]):
				var forme := RectangleShape2D.new()
				forme.size = Vector2(TUILE, TUILE)
				var collision := CollisionShape2D.new()
				collision.shape = forme
				collision.position = Vector2(x * TUILE + TUILE / 2.0, y * TUILE + TUILE / 2.0)
				corps.add_child(collision)


# Halo doré qui respire autour du soleil du mur : on le repère tout de suite, même dans l'ombre du rempart.
func _poser_halo_soleil(centre: Vector2) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.85, 0.4, 0.9))
	g.set_color(1, Color(1, 0.7, 0.2, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var halo := Sprite2D.new()
	halo.texture = tex
	halo.position = centre
	halo.z_index = 2
	halo.scale = Vector2.ONE * 0.9
	var additif := CanvasItemMaterial.new()
	additif.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = additif
	add_child(halo)
	var tw := halo.create_tween().set_loops()
	tw.tween_property(halo, "scale", Vector2.ONE * 1.25, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(halo, "scale", Vector2.ONE * 0.9, 1.1).set_trans(Tween.TRANS_SINE)


# Opacité du héros dans un passage de côté peint (1 = hors du passage, 0 = au bord de l'écran).
func opacite_tunnel(p: Vector2) -> float:
	for ligne in tunnels:
		var v := ligne.split(" ")
		var x0 := float(v[0]) * TUILE
		var x1 := float(v[2]) * TUILE
		var y0 := float(v[1]) * TUILE
		var y1 := float(v[3]) * TUILE
		var prof := 0.0
		if v[4] == "n":   # vers le nord : du bas de l'arche (une case sous l'ombre peinte) jusqu'au bord du haut
			if p.x < x0 - 8.0 or p.x > x1 + 8.0:
				continue
			prof = (y1 + TUILE - p.y) / maxf(y1 + TUILE - 4.0, 8.0)
		else:
			if p.y < y0 - 8.0 or p.y > y1 + 8.0:
				continue
			var long := maxf(x1 - x0 - 6.0, 8.0)
			prof = (x1 - p.x) / long if v[4] == "o" else (p.x - x0) / long
		if prof <= 0.0:
			continue
		return 1.0 - smoothstep(0.0, 1.0, clampf(prof, 0.0, 1.0))
	return 1.0
