extends StaticBody2D
class_name DecorActif
# Un décor de la maison qui réagit au coup de lance (comme la malle) : le lit pour dormir, etc. Posé par Interieur.poser_decors.

var interieur: Interieur
var id := ""
var _attente := 0.0   # la lance touche à chaque image : une seule fois


func _process(delta: float) -> void:
	_attente = maxf(_attente - delta, 0.0)


func frapper() -> void:
	if _attente > 0.0 or interieur == null:
		return
	_attente = 1.0
	interieur.utiliser_decor(id)
