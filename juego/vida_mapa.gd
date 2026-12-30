extends Node2D
## Humo de las hogueras del mapa RTS.
## Es un solo nodo que lo dibuja todo, a pocos dibujos por segundo. No sabe nada de la pelea ni la cambia.
## Los dibujos los hace disenos/mapas/generar_vida.js.

const HUMO := preload("res://disenos/mapas/humo.png")
const BOCANADA := 32.0
## Dibujos por segundo.
const RITMO := 12.0
## Donde esta el fuego de cada campamento, desde su apoyo y en unidades del mapa. Los hechiceros no tienen.
const FUEGOS := [Vector2(24, 8), Vector2(24, 12), Vector2(-25, 16), Vector2.INF, Vector2(-26, 16), Vector2(24, 8), Vector2(24, 8)]
const LLAMA := Vector2(0, -26)
## Segundos que vive una bocanada y lo que sube en ese tiempo.
const VIVE := 3.6
const SUBE := 78.0
const VIENTO := 22.0

var _juego
var _tiempo := 0.0
var _pinta := 0.0


func preparar(juego) -> void:
	_juego = juego


func _process(delta: float) -> void:
	_tiempo += delta
	_pinta -= delta
	if _pinta <= 0:
		_pinta = 1.0 / RITMO
		queue_redraw()


func _draw() -> void:
	for e: Edificio in _juego.edificios.get_children():
		var p: Vector2 = _juego._visto(e.position)
		if e == _juego.hoguera:
			_humear(p + LLAMA, 7 if e.vida > 0 else 9, 1.0, 0 if e.vida > 0 else 1)
		elif e.vida > 0 and e.indice >= 0 and FUEGOS[e.indice] != Vector2.INF:
			_humear(p + FUEGOS[e.indice], 3, 0.5, 0)


## Cada bocanada va siempre por el mismo camino, y lo unico que cambia es por donde va.
func _humear(p: Vector2, cuantas: int, fuerza: float, color: int) -> void:
	for k in cuantas:
		var edad := fposmod(_tiempo / VIVE + float(k) / cuantas + p.x * 0.13, 1.0)
		var sitio := p + Vector2(VIENTO * edad * edad + sin(k * 2.4 + edad * 4.0) * 3.0, -SUBE * edad) * fuerza
		var dibujo := int(edad * 6.0) if fuerza == 1.0 else mini(5, int(edad * 4.0) + int(edad * 2.0))
		_poner(HUMO, Rect2(dibujo * BOCANADA, color * BOCANADA, BOCANADA, BOCANADA), sitio)


## Siempre en los pixeles del mapa.
func _poner(hoja: Texture2D, trozo: Rect2, centro: Vector2) -> void:
	var mide := trozo.size * Figura.ESCALA
	var esquina := ((centro - mide / 2) / Figura.ESCALA).round() * Figura.ESCALA
	draw_texture_rect_region(hoja, Rect2(esquina, mide), trozo)
