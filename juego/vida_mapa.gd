extends Node2D
## Lo que se mueve en el mapa RTS aunque no pase nada: el humo de las hogueras y un pterosaurio que cruza muy alto.
## Es un solo nodo que lo dibuja todo, a pocos dibujos por segundo. No sabe nada de la pelea ni la cambia.
## Los dibujos los hace disenos/mapas/generar_vida.js.

const HUMO := preload("res://disenos/mapas/humo.png")
const PTEROSAURIO := preload("res://disenos/mapas/pterosaurio.png")
const BOCANADA := 32.0
const ALAS := Vector2(176, 112)
## Dibujos por segundo.
const RITMO := 12.0
## Donde esta el fuego de cada campamento, desde su apoyo y en unidades del mapa. Los hechiceros no tienen.
const FUEGOS := [Vector2(24, 8), Vector2(24, 12), Vector2(-25, 16), Vector2.INF, Vector2(-26, 16)]
const LLAMA := Vector2(0, -26)
## Segundos que vive una bocanada y lo que sube en ese tiempo.
const VIVE := 3.6
const SUBE := 78.0
const VIENTO := 22.0
## Segundos entre un vuelo y otro, lo deprisa que va y lo lejos que cae su sombra.
const ENTRE_VUELOS := Vector2(18, 34)
const VUELO := 125.0
const SOMBRA := Vector2(46, 120)

var _juego
var _terreno := Vector2.ZERO
var _tiempo := 0.0
var _pinta := 0.0
var _falta := 8.0
var _desde := Vector2.INF
var _lado := 1.0


func preparar(juego, terreno: Vector2) -> void:
	_juego = juego
	_terreno = terreno


func _process(delta: float) -> void:
	_tiempo += delta
	_falta -= delta
	if _falta <= 0 and _desde == Vector2.INF:
		_lado = 1.0 if randf() < 0.5 else -1.0      # 1: hacia la derecha
		_desde = Vector2(-ALAS.x if _lado > 0 else _terreno.x + ALAS.x, randf_range(0.15, 0.75) * _terreno.y)
		_falta = 0.0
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
	_volar()


## Cada bocanada va siempre por el mismo camino, y lo unico que cambia es por donde va.
func _humear(p: Vector2, cuantas: int, fuerza: float, color: int) -> void:
	for k in cuantas:
		var edad := fposmod(_tiempo / VIVE + float(k) / cuantas + p.x * 0.13, 1.0)
		var sitio := p + Vector2(VIENTO * edad * edad + sin(k * 2.4 + edad * 4.0) * 3.0, -SUBE * edad) * fuerza
		var dibujo := int(edad * 6.0) if fuerza == 1.0 else mini(5, int(edad * 4.0) + int(edad * 2.0))
		_poner(HUMO, Rect2(dibujo * BOCANADA, color * BOCANADA, BOCANADA, BOCANADA), sitio)


func _volar() -> void:
	if _desde == Vector2.INF:
		return
	var aire := -_falta      # segundos que lleva volando
	var p := _desde + Vector2(_lado * aire * VUELO, sin(aire * 0.7) * 26.0 + aire * 5.0)
	if p.x < -ALAS.x * 1.5 or p.x > _terreno.x + ALAS.x * 1.5:
		_desde = Vector2.INF
		_falta = randf_range(ENTRE_VUELOS.x, ENTRE_VUELOS.y)
		return
	# Aletea un rato y luego planea.
	var k := int(aire * 9.0) % 6 if fmod(aire, 5.0) < 2.0 else 0
	_poner(PTEROSAURIO, Rect2(Vector2(k * ALAS.x, ALAS.y), ALAS), p + SOMBRA, Color(1, 1, 1, 0.3), _lado > 0)
	_poner(PTEROSAURIO, Rect2(Vector2(k * ALAS.x, 0), ALAS), p, Color.WHITE, _lado > 0)


## Siempre en los pixeles del mapa.
func _poner(hoja: Texture2D, trozo: Rect2, centro: Vector2, tono := Color.WHITE, girado := false) -> void:
	var mide := trozo.size * Figura.ESCALA
	var esquina := ((centro - mide / 2) / Figura.ESCALA).round() * Figura.ESCALA
	draw_texture_rect_region(hoja, Rect2(esquina, Vector2(-mide.x if girado else mide.x, mide.y)), trozo, tono)
