extends Node
class_name AchatMaison
# L'ACHAT DE LA PROPRIÉTÉ (un terrain avec une maison et un jardin, à l'OUEST du village ouest). Un portail de poteaux barre le chemin ;
# le joueur marche devant (passage « $maison ») : le panneau « À vendre » propose de l'acheter (Decors.PRIX_MAISON rubis).
# Acheter = le portail s'ouvre pour de bon (portail.gd). La maison est vide : on la meuble avec Rosine (malle + menu déco), et on cultive le jardin.

const SON_ACHAT := "res://Assets/Ninja_adventure/Audio/Sounds/Bonus/Coin.wav"

var _occupe := false


func _ready() -> void:
	Etat.maison_touchee.connect(_sur_porte)


func _sur_porte() -> void:
	if _occupe or Etat.en_dialogue:
		return
	if Etat.est(Decors.DRAPEAU_MAISON):
		return   # déjà à nous : le portail est ouvert, rien à faire
	_occupe = true
	var lignes := PackedStringArray([
		"« À VENDRE » — Terrain avec maison et grand jardin, derrière ce portail. Aucun meuble.",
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
	Etat.poser(Decors.DRAPEAU_MAISON)   # (le portail s'ouvre en direct)
	var son := AudioStreamPlayer.new()
	son.stream = load(SON_ACHAT) if ResourceLoader.exists(SON_ACHAT) else null
	add_child(son)
	if son.stream != null:
		son.play()
	Etat.annoncer("Le terrain est à toi ! Le portail s'ouvre, à l'ouest. Rosine vend des meubles et des graines !")

