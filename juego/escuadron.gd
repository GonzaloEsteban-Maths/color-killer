class_name Escuadron
extends RefCounted
## Un grupo de tropas de un solo tipo. Lo da un campamento y se despliega desde el menu de unidades.

var campamento: Edificio
## Sitio del mapa que defiende. Vector2.INF: esta en reserva, sin desplegar.
var puesto := Vector2.INF
## Cayo entero en combate: hay que volver a comprarlo.
var caido := false


func _init(de: Edificio) -> void:
	campamento = de


func desplegado() -> bool:
	return not caido and puesto != Vector2.INF
