extends CanvasLayer
class_name Boutique
# La BOUTIQUE de Romane et Valentine (deux soeurs). Créée par world.gd hors donjon ; s'ouvre quand l'une des soeurs finit de parler
# (sa ligne dans `pnjs` se termine par « | boutique » : Etat.minijeu_demande("boutique")).
# C'est un CATALOGUE D'IMAGES (GrilleDecors) : une case par article avec son prix, des onglets (rayons), la description en bas.
#   Flèches : choisir   Espace / J / A : acheter   Maj / R : changer de rayon   Échap : partir      Souris / doigt : toucher une case, la retoucher = acheter.
# Les meubles achetés vont dans la MALLE de la maison achetée (village ouest) (Etat.decors, x = -1) ; les décors de jardin dans la brouette.

const SON_ACHAT := "res://Assets/Ninja_adventure/Audio/Sounds/Bonus/Coin.wav"
const SON_NON := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Cancel.wav"
const SON_FERME := "res://Assets/Ninja_adventure/Audio/Sounds/Menu/Move2.wav"
const OR := Color(0.98, 0.84, 0.4)
const ROUGE := Color(1.0, 0.45, 0.4)
# Les RAYONS (onglets) : nom affiché, filtre.
const RAYONS := [["Tout", ""], ["Meubles", "meuble"], ["Plantes", "plante"], ["Murs", "mural"], ["Tapis", "tapis"], ["Jardin", "jardin"], ["Légumes", "legume"], ["Fleurs", "fleur"], ["Vendre", "vente"]]
const PRIX_ARMURE := 400

var _ouverte := false
var _choix := 0            # (pour les tests) case choisie dans la liste du rayon `_rayon`
var _rayon := 0            # (pour les tests) rayon choisi
var _achats := 0           # achats faits pendant cette visite
var _achats_jardin := 0    # dont des décors de jardin (livrés dans la brouette)
var _grille: GrilleDecors


func _ready() -> void:
	layer = 5
	Etat.minijeu_demande.connect(func(id): if id == "boutique": ouvrir())


func ouvrir() -> void:
	if _ouverte:
		return
	if not Etat.est(Decors.DRAPEAU_MAISON):   # pas de maison, pas de meubles : la maison orange du village ouest est à vendre
		Etat.annoncer("Romane et Valentine : « Il te faut une maison d'abord ! Le terrain à vendre, au sud de chez Maman. »")
		return
	_ouverte = true
	_achats = 0
	_achats_jardin = 0
	_rayon = 0
	_choix = 0
	Etat.en_dialogue = true
	Etat.en_menu = true
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur:
		joueur.set_physics_process(false)
		joueur.sprite.play("repos_" + joueur.direction)
	_grille = GrilleDecors.ouvrir(self, "Chez Romane et Valentine : Décorations pour la maison", RAYONS, _entrees(), {
		"rubis": true,
		"aide": "Flèches : choisir    Espace : acheter    Maj / R : rayon    Échap : partir",
		"aide_pad": "Croix : choisir    A : acheter    LB / RB : rayon    B : partir",
		"vides": {"vente": "Ton sac est vide. Récolte des légumes dans ton jardin, puis reviens me les vendre !"}})
	_grille.confirme.connect(_acheter)
	_grille.ferme.connect(fermer)


func fermer() -> void:
	if not _ouverte:
		return
	_ouverte = false
	if _grille and is_instance_valid(_grille):
		_grille.fermer_grille()
	_jouer(SON_FERME)
	await get_tree().create_timer(0.15).timeout   # (la touche qui ferme ne doit pas donner un coup d'épée)
	Etat.en_dialogue = false
	Etat.en_menu = false
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur:
		joueur.set_physics_process(true)
	if _achats_jardin > 0 and _achats_jardin == _achats:
		Etat.annoncer("Tes décors de jardin t'attendent dans la brouette de ta propriété. Frappe-la avec ton épée pour les poser !")
	elif _achats > 0:
		Etat.annoncer("Tes meubles t'attendent dans la malle de ta maison (au sud du village). Frappe-la avec ton épée pour décorer !")


# --- Les articles ------------------------------------------------------------------------------------

# Tous les articles de la boutique (clés) : meubles et décors, graines, sac de récoltes, armure.
func _tous() -> Array:
	var liste := []
	for id in Decors.ORDRE:
		liste.append(id)
	for graine in Jardin.ORDRE:
		liste.append("graine:" + graine)
	for graine in Jardin.ORDRE_FLEURS:
		liste.append("graine:" + graine)
	for n in range(1, Decors.PAPIERS.size()):   # les PAPIERS PEINTS (le crème est offert)
		liste.append("papier:%d" % n)
	for id in Jardin.ORDRE:   # le SAC : un article par légume possédé
		if int(Etat.recoltes.get(id, 0)) > 0:
			liste.append("recolte:" + id)
	if not Etat.est("armure_doree"):
		liste.append("tenue:armure")   # l'armure dorée de la garde (aussi offerte à l'adoubement)
	return liste


func _rayon_de(id: String) -> String:
	if _papier(id):
		return "mural"
	if _tenue(id):
		return "meuble"
	if _recolte(id):
		return "vente"
	if _graine(id):
		return "fleur" if Jardin.est_fleur(id.substr(7)) else "legume"
	return Decors.categorie(id)


# Les articles du rayon choisi (pour les tests et le clavier d'avant : même ordre que la grille).
func _articles() -> Array:
	var filtre: String = RAYONS[_rayon][1]
	var liste := []
	for id in _tous():
		var r := _rayon_de(id)
		if (filtre == "" and r != "vente") or filtre == r:
			liste.append(id)
	return liste


func _graine(id: String) -> bool:
	return id.begins_with("graine:")


func _recolte(id: String) -> bool:
	return id.begins_with("recolte:")


func _tenue(id: String) -> bool:
	return id.begins_with("tenue:")


func _papier(id: String) -> bool:
	return id.begins_with("papier:")


func _nom(id: String) -> String:
	if _papier(id):
		return "Papier peint : " + String(Decors.PAPIERS[int(id.substr(7))]["nom"])
	if _tenue(id):
		return "Armure dorée de la garde"
	if _recolte(id):
		return String(Jardin.CULTURES[id.substr(8)]["nom"])
	if _graine(id):
		return "Graines de " + String(Jardin.CULTURES[id.substr(7)]["nom"]).to_lower()
	return Decors.CATALOGUE[id]["nom"]


func _prix(id: String) -> int:
	if _papier(id):
		return int(Decors.PAPIERS[int(id.substr(7))]["prix"])
	if _tenue(id):
		return PRIX_ARMURE
	if _recolte(id):
		return int(Jardin.CULTURES[id.substr(8)]["gain"])   # prix de RACHAT
	return Jardin.CULTURES[id.substr(7)]["prix"] if _graine(id) else Decors.CATALOGUE[id]["prix"]


func _complet(id: String) -> bool:
	if _recolte(id):
		return false
	if _papier(id):
		return int(id.substr(7)) in Etat.papiers
	if _tenue(id):
		return Etat.est("armure_doree")
	if _graine(id):
		return int(Etat.graines.get(id.substr(7), 0)) >= 20
	return Decors.nombre(id) >= Decors.CATALOGUE[id]["max"]


func _texte(id: String) -> String:
	if _papier(id):
		return String(Decors.PAPIERS[int(id.substr(7))]["texte"]) + " Pour l'essayer : frappe la malle de ta maison, « Papier peint »."
	if _recolte(id):
		return "Je te rachète tes légumes frais, un par un (dans le sac : %d). Garde-en pour les commandes des villageois : elles rapportent plus !" % int(Etat.recoltes.get(id.substr(8), 0))
	if _tenue(id):
		return "Un casque à cimier d'or et une armure dorée : la tenue des gardes du roi. Elle te sera aussi offerte à ton adoubement."
	if _graine(id):
		var c: Dictionary = Jardin.CULTURES[id.substr(7)]
		var duree := "%d min %02d s" % [int(c["duree"]) / 60, int(c["duree"]) % 60]
		if Jardin.est_fleur(id.substr(7)):
			return "Une fleur pour embellir ton jardin (tu as %d graine(s)). Épanouie en %s, elle reste fleurie. Cueillie, elle fait un bouquet pour la maison." % [int(Etat.graines.get(id.substr(7), 0)), duree]
		return "À planter dans le jardin de ta propriété (tu as %d graine(s)). Mûr en %s, se revend %d rubis. Arrose-le avec ton épée pour qu'il pousse plus vite !" % [int(Etat.graines.get(id.substr(7), 0)), duree, c["gain"]]
	return Decors.CATALOGUE[id]["texte"]


func _charger(image: String) -> Texture2D:
	var hd := Ecran.charger_hd(image)   # image HD (Assets/HD) si elle existe
	if hd != null:
		return hd
	var chemin := Ecran.DOSSIER + image + ".png"
	return load(chemin) if ResourceLoader.exists(chemin) else null


func _image(id: String) -> Texture2D:
	if _papier(id):
		return _charger("v_papier_icone_%s" % id.substr(7))
	if _tenue(id):
		return _charger("insigne")
	if _graine(id):
		return _charger("jardin_%s_%d" % [id.substr(7), Jardin.stades(id.substr(7)) - 1])
	if _recolte(id):
		return _charger("jardin_%s_3" % id.substr(8))
	return _charger(Decors.CATALOGUE[id]["image"])


# Les cases de la grille : une par article, avec son prix (rouge si on n'a pas assez de rubis), « vendu ! » quand on en a assez.
func _entrees() -> Array:
	var liste := []
	for id in _tous():
		var complet := _complet(id)
		var e := {"cle": id, "nom": _nom(id), "texture": _image(id), "rayon": _rayon_de(id), "texte": _texte(id), "grise": complet, "hors_tout": _recolte(id)}
		if _recolte(id):
			e["etiquette"] = "+%d" % _prix(id)
			e["badge"] = "x%d" % int(Etat.recoltes.get(id.substr(8), 0))
		elif complet:
			e["etiquette"] = "à toi" if _papier(id) else "complet"
			e["etiquette_couleur"] = Color(0.6, 0.62, 0.7)
		else:
			e["etiquette"] = str(_prix(id))
			e["etiquette_couleur"] = OR if Etat.rubis >= _prix(id) else ROUGE
			if _graine(id):
				e["badge"] = str(int(Etat.graines.get(id.substr(7), 0)))
			elif not _tenue(id) and not _papier(id):
				e["badge"] = "%d/%d" % [Decors.nombre(id), Decors.CATALOGUE[id]["max"]]
		liste.append(e)
	return liste


func _maj(texte := "") -> void:
	if _grille and is_instance_valid(_grille):
		_grille.maj_entrees(_entrees())
		if texte != "":
			_grille.message(texte)


# Acheter (ou vendre, pour le sac) l'article `cle` ; sans argument : celui de `_choix` dans le rayon `_rayon` (tests).
func _acheter(cle = null) -> void:
	var id: String = String(cle) if cle != null else String(_articles()[_choix] if _choix < _articles().size() else "")
	if id == "":
		return
	if _recolte(id):   # VENDRE un légume du sac
		var legume := id.substr(8)
		if int(Etat.recoltes.get(legume, 0)) <= 0:
			return
		Etat.ajouter_recolte(legume, -1)
		Etat.gagner_rubis(_prix(id))
		_jouer(SON_ACHAT)
		_maj("Merci ! +%d rubis. Il t'en reste %d dans le sac." % [_prix(id), int(Etat.recoltes.get(legume, 0))])
		return
	if _complet(id):
		_jouer(SON_NON)
		_maj("Tu l'as déjà : choisis-le dans le menu de ta malle !" if _papier(id) else ("Tu en as déjà assez ! Plante-les d'abord." if _graine(id) else "Tu en as déjà assez ! Ta maison n'est pas une boutique."))
		return
	if not Etat.depenser_rubis(_prix(id)):
		_jouer(SON_NON)
		_maj("Il te manque %d rubis. Coupe des herbes, casse des pots... et reviens !" % (_prix(id) - Etat.rubis))
		return
	_jouer(SON_ACHAT)
	if _papier(id):
		Etat.papiers.append(int(id.substr(7)))
		Etat.sauver()
		_maj("Merci ! Le papier peint « %s » est à toi. Choisis-le en frappant la malle de ta maison." % String(Decors.PAPIERS[int(id.substr(7))]["nom"]))
		return
	if _tenue(id):
		Etat.poser("armure_doree")
		_maj("Elle te va comme un gant ! Regarde-toi !")
		return
	if _graine(id):
		var g := id.substr(7)
		Etat.graines[g] = int(Etat.graines.get(g, 0)) + 1
		Etat.sauver()
		_maj("Merci ! Une graine de %s de plus dans ta poche." % String(Jardin.CULTURES[g]["nom"]).to_lower())
		return
	_achats += 1
	var n := mini(Decors.lot(id), Decors.CATALOGUE[id]["max"] - Decors.nombre(id))
	for k in n:
		Etat.decors.append({"id": id, "x": -1, "y": -1})
	Etat.sauver()
	if Decors.est_jardin(id):
		_achats_jardin += 1
		_maj("Merci ! « %s » t'attend dans la brouette de ta propriété." % _nom(id))
	else:
		_maj("Merci ! « %s » est rangé dans la malle de ta maison." % _nom(id))


func _jouer(chemin: String) -> void:
	var flux = load(chemin)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -10.0
	add_child(lecteur)
	lecteur.play()
	lecteur.finished.connect(lecteur.queue_free)
