class_name QuetesVillage
extends Node
# Deux quêtes du village qui ne sont PAS des « va chercher » :
#  - LIVRAISON CHRONOMÉTRÉE : Odette confie un gratin chaud à porter à la caserne en 90 s (sinon il refroidit : on recommence).
#  - ENQUÊTE : trois suspects de la quête des pommes, un seul ment : Anselme demande le nom du coupable (choix).
# Les conversations les lancent par `>> livraison` / `>> enquete` (Etat.action_demandee).

const DUREE_LIVRAISON := 90.0
const COUPABLE := 1   # Bastien : Gaspard dit « Bastien » (vrai), Bastien dit « Colette » (faux), Colette dit « pas moi » (vrai)

var _reste := 0.0
var _etiquette: Label
var _calque: CanvasLayer


func _ready() -> void:
	Etat.action_demandee.connect(_sur_action)
	_calque = CanvasLayer.new()
	_calque.layer = 5
	add_child(_calque)
	_etiquette = Label.new()
	_etiquette.position = Vector2(150, 4)
	_etiquette.size = Vector2(100, 14)
	_etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiquette.add_theme_font_size_override("font_size", 9)
	_etiquette.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_etiquette.add_theme_constant_override("outline_size", 4)
	_etiquette.visible = false
	_calque.add_child(_etiquette)
	if Etat.est("q_plat_pris") and not Etat.est("q_plat_rendu"):
		_reste = DUREE_LIVRAISON   # partie reprise en cours de livraison : le chrono repart


func _sur_action(nom: String) -> void:
	if nom == "livraison":
		_reste = DUREE_LIVRAISON
	elif nom == "enquete":
		_enquete()


func _process(delta: float) -> void:
	if _reste <= 0.0:
		_etiquette.visible = false
		return
	if Etat.est("q_plat_rendu"):
		_reste = 0.0
		return
	if Etat.en_dialogue:
		return
	_reste -= delta
	_etiquette.visible = true
	_etiquette.text = "Gratin chaud : %d s" % ceili(_reste)
	_etiquette.add_theme_color_override("font_color", Color(1, 0.4, 0.3) if _reste < 20.0 else Color(1, 0.9, 0.5))
	if _reste <= 0.0:
		Etat.drapeaux.erase("q_plat_pris")   # le gratin a refroidi : Odette en refait un
		Etat.sauver()
		Etat.annoncer("Le gratin a refroidi ! Retourne voir Odette, elle en refera un.")


func _enquete() -> void:
	Etat.choix_fait.connect(_sur_choix, CONNECT_ONE_SHOT)
	Etat.choix_demande.emit("Anselme", PackedStringArray(["Alors, petit : qui a croqué mes pommes ?"]),
		PackedStringArray(["Gaspard", "Bastien", "Colette"]))


func _sur_choix(index: int) -> void:
	await Etat.dialogue_fini
	if index == COUPABLE:
		Etat.dialogue_demande.emit("Anselme", PackedStringArray([
			"Bastien ! Bien sûr : Gaspard dit vrai, Colette aussi... et lui seul a menti.",
			"Quel flair ! Tiens : des rubis, un insigne de la Garde et une graine de pivoine."]))
		await Etat.dialogue_fini
		Etat.appliquer_pose("q_pommes_rendu,rubis:80,graine:pivoine:1,insigne_q_pommes")
	else:
		Etat.dialogue_demande.emit("Anselme", PackedStringArray([
			"Hmm... non. Si c'était lui, deux d'entre eux mentiraient. Or il n'y en a qu'un seul.",
			"Réécoute bien leurs phrases : qui accuse qui ?"]))
