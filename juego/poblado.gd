extends Node2D
## Lo que el poblado deja en el suelo: donde hay un campamento la tierra esta pisada y llena de sus cosas, y una senda lo une
## con la hoguera. Solo es dibujo, y solo se rehace cuando cambian los edificios.
## Los dibujos los hace disenos/mapas/generar_vida.js.

const HOJA := preload("res://disenos/mapas/poblado.png")
const CASILLA := Vector2(256, 176)
## Donde cae el apoyo del campamento dentro de su casilla.
const APOYO := Vector2(128, 80)
const PISADA := Vector2(64, 44)
const PISADAS := 4
## Las pisadas de la senda empiezan al salir de la ceniza y van cada tantas unidades.
const EMPIEZA := 62.0
const CADA := 15.0

var _juego
## Que fila de la hoja le toca: la selva o el valle nevado.
var _fila := 0
var _habia := []


func preparar(juego, fila: int) -> void:
	_juego = juego
	_fila = fila


func _process(_delta: float) -> void:
	var hay: Array = _en_pie().map(func(e: Edificio) -> Array: return [e.indice, e.position])
	if hay != _habia:
		_habia = hay
		queue_redraw()


func _en_pie() -> Array:
	return _juego.edificios.get_children().filter(func(e: Edificio) -> bool: return e.tipo in ["campamento", "lena", "trueque", "trampero", "explorador"] and e.vida > 0)


func _draw() -> void:
	var centro: Vector2 = _juego.claro
	for e: Edificio in _en_pie():
		var hacia := centro.direction_to(e.position)
		var lejos := centro.distance_to(e.position)
		var n := 0
		var cual := maxi(e.indice, 0)      # la choza de madera no tiene numero
		while EMPIEZA + n * CADA < lejos - 20:
			var p := centro + hacia * (EMPIEZA + n * CADA) + hacia.orthogonal() * sin(n * 2.1 + cual) * 4.0
			_poner(Rect2(Vector2(CASILLA.x * 5 + (n + cual) % PISADAS * PISADA.x, _fila * CASILLA.y), PISADA), p, PISADA / 2)
			n += 1
	for e: Edificio in _en_pie():
		if e.indice >= 0:
			# Guardianes en el corro de entrenamiento y raptores junto a las lanzas.
			var suelo: int = {5: 0, 6: 1}.get(e.indice, e.indice)
			_poner(Rect2(Vector2(suelo, _fila) * CASILLA, CASILLA), e.position, APOYO)


func _poner(trozo: Rect2, p: Vector2, apoyo: Vector2) -> void:
	var esquina: Vector2 = (_juego._visto(p) / Figura.ESCALA - apoyo).round() * Figura.ESCALA
	draw_texture_rect_region(HOJA, Rect2(esquina, trozo.size * Figura.ESCALA), trozo)
