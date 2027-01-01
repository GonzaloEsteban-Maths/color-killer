class_name Escuadron
extends RefCounted
## Un grupo de tropas de un solo tipo. Se recluta en una choza y sale solo al punto de reunion.
## Cada heroe es tambien un grupo, de uno solo y sin campamento.

var campamento: Edificio
## Que heroe es ("zara"), o vacio si es un escuadron de tropas.
var heroe := ""
## Sitio del mapa que defiende. Vector2.INF: espera en su choza, porque no cabia fuera.
var puesto := Vector2.INF
## Hacia donde mira el grupo, en radianes. 0 es a la derecha.
var giro := 0.0
## Como se reparten sus tropas cuando va solo. Vacio: la primera de Formaciones.de_uno.
var formacion := ""
## Colocado con otros: el sitio de cada tropa suya desde el puesto, mirando a la derecha. Vacio si va solo.
var forma: Array[Vector2] = []
## La formacion que lleva con otros, {"formacion": "muro"}. La comparten todos los que se mandaron juntos.
var juntos := {}
## Cayo entero en combate: hay que volver a comprarlo.
var caido := false
signal ascenso
const RANGOS := ["Básico", "Intermedio", "Avanzado"]
const UMBRALES := [0, 200, 600]
const UMBRALES_SELVA := [0, 600, 1800]
var umbrales := UMBRALES
const FACTORES := [1.0, 1.2, 1.4]
var experiencia := 0


func rango() -> int:
	return 2 if experiencia >= umbrales[2] else 1 if experiencia >= umbrales[1] else 0


func factor() -> float:
	return FACTORES[rango()]


func ganar_experiencia(puntos: int) -> void:
	if caido or puntos <= 0:
		return
	var anterior := rango()
	experiencia = mini(experiencia + puntos, umbrales[-1])
	if rango() != anterior:
		ascenso.emit()


func progreso() -> String:
	var n := rango()
	if n == RANGOS.size() - 1:
		return "Avanzado · Máximo"
	return "%s · %d/%d PX" % [RANGOS[n], experiencia, umbrales[n+1]]


func _init(de: Edificio) -> void:
	campamento = de
	if de and de.selva:
		umbrales = UMBRALES_SELVA
	ascenso.connect(_celebrar)


## Suena una vez por escuadron, no por cada tropa. En modo desarrollador el rango tambien puede volver a cero.
func _celebrar() -> void:
	if rango() > 0:
		Sonidos.sonar(Engine.get_main_loop(), "ascenso")


func desplegado() -> bool:
	return not caido and puesto != Vector2.INF
