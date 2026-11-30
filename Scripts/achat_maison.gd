extends Node
class_name AchatMaison
# L'ACHAT DE LA PROPRIÉTÉ (un terrain avec une grande maison et un jardin, au SUD de chez Maman). Le vendeur (un habitant de l'écran
# « Propriete », ligne se terminant par « | maison ») annonce un prix absurde (1 000 000 de rubis) tant que des MONSTRES squattent le terrain.
# Une fois le terrain nettoyé (drapeau « terrain_nettoye », voir ennemi.gd), le prix tombe à Decors.PRIX_MAISON : il propose de vendre.
# Acheter = drapeau « maison_achetee » : la porte de la maison s'ouvre, le jardin est à nous, Rosine vend meubles et graines.

const SON_ACHAT := "res://Assets/Ninja_adventure/Audio/Sounds/Bonus/Coin.wav"

var _occupe := false


func _ready() -> void:
	Etat.minijeu_demande.connect(func(id): if id == "maison": _proposer())


func _proposer() -> void:
	if _occupe or Etat.est(Decors.DRAPEAU_MAISON) or not Etat.est("terrain_nettoye"):
		return   # (avant le nettoyage, le vendeur n'a que son prix absurde à dire ; après l'achat, plus rien à vendre)
	_occupe = true
	var lignes := PackedStringArray([
		"Alors ? Prix de départ : %d rubis, comme convenu... mais sans monstres, ce terrain ne vaut pas plus de %d. Marché conclu ?" % [Decors.PRIX_MAISON, Decors.PRIX_MAISON],
		"Tu as %d rubis. La maison, le jardin, tout est à toi." % Etat.rubis])
	Etat.choix_fait.connect(_sur_choix, CONNECT_ONE_SHOT)
	Etat.choix_demande.emit("Le vendeur", lignes, PackedStringArray(["Acheter (%d rubis)" % Decors.PRIX_MAISON, "Pas maintenant"]))


func _sur_choix(index: int) -> void:
	await Etat.dialogue_fini   # la boîte du choix finit de se fermer
	_occupe = false
	if index != 0:
		return
	if not Etat.depenser_rubis(Decors.PRIX_MAISON):
		Etat.annoncer("Il te manque %d rubis. Coupe des herbes, casse des pots, essaie le grand champ !" % (Decors.PRIX_MAISON - Etat.rubis))
		return
	for d in Etat.decors:   # d'anciens meubles (vieilles sauvegardes) vont dans la malle de la nouvelle maison
		d["x"] = -1
		d["y"] = -1
	Etat.poser(Decors.DRAPEAU_MAISON)
	var son := AudioStreamPlayer.new()
	son.stream = load(SON_ACHAT) if ResourceLoader.exists(SON_ACHAT) else null
	add_child(son)
	if son.stream != null:
		son.play()
	Etat.annoncer("Le terrain est à toi ! Va voir ta maison, et passe chez Rosine : meubles et graines t'attendent.")
