extends Node
class_name AchatMaison
# L'ACHAT DE LA MAISON À VENDRE (village ouest, la maison orange). Le joueur marche sur sa porte (passage « $maison ») :
#  - maison déjà à nous : on entre ;
#  - sinon : le panneau « À vendre » propose de l'acheter (Decors.PRIX_MAISON rubis). Acheter = la clé + on entre.
# La maison est vide : on la meuble avec les achats de Rosine (malle + mode décoration, voir decoration.gd).

const SON_ACHAT := "res://Assets/Ninja_adventure/Audio/Sounds/Bonus/Coin.wav"
const ECRAN := "InterieurMaisonOuest"
const CASE_ARRIVEE := Vector2i(12, 9)

var _occupe := false


func _ready() -> void:
	Etat.maison_touchee.connect(_sur_porte)


func _sur_porte() -> void:
	if _occupe or Etat.en_dialogue:
		return
	if Etat.est(Decors.DRAPEAU_MAISON):
		_entrer()
		return
	_occupe = true
	var lignes := PackedStringArray([
		"« À VENDRE » — Belle maison de village, toit solide, cheminée qui tire. Aucun meuble.",
		"Prix : %d rubis. Tu en as %d. Les herbes hautes, les pots et le grand champ en cachent beaucoup !" % [Decors.PRIX_MAISON, Etat.rubis]])
	Etat.choix_fait.connect(_sur_choix, CONNECT_ONE_SHOT)
	Etat.choix_demande.emit("À vendre", lignes, PackedStringArray(["Acheter (%d rubis)" % Decors.PRIX_MAISON, "Pas maintenant"]))


func _sur_choix(index: int) -> void:
	await Etat.dialogue_fini   # la boîte du choix finit de se fermer
	_occupe = false
	if index != 0:
		return
	if not Etat.depenser_rubis(Decors.PRIX_MAISON):
		Etat.annoncer("Il te manque %d rubis. Coupe des herbes, casse des pots, essaie le grand champ !" % (Decors.PRIX_MAISON - Etat.rubis))
		return
	for d in Etat.decors:   # d'anciens meubles (placés dans l'ancienne maison) vont dans la malle de la nouvelle
		d["x"] = -1
		d["y"] = -1
	Etat.noter(Decors.DRAPEAU_MAISON)
	var son := AudioStreamPlayer.new()
	son.stream = load(SON_ACHAT) if ResourceLoader.exists(SON_ACHAT) else null
	add_child(son)
	if son.stream != null:
		son.play()
	Etat.annoncer("La maison est à toi ! Rosine vend des meubles : ils arrivent dans la malle.")
	await get_tree().create_timer(0.8).timeout
	_entrer()


func _entrer() -> void:
	Etat.passage_texte = ""
	Etat.passage.emit(ECRAN, CASE_ARRIVEE)
