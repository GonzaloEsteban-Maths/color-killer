extends Node2D
## Humo de las hogueras del mapa RTS, y lo que cae del cielo: hojas en la selva y copos en el valle nevado.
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
## Lo que cae: cuantas hojas o copos hay en la pantalla, los segundos que tardan en llegar al suelo y desde que altura vienen.
const CAEN := preload("res://disenos/mapas/caen.png")
const PIEZA := 8.0
const CUANTAS := [12, 20]
const TARDA := [7.0, 6.0]
const DESDE := [64.0, 84.0]
const POSTURAS := [1, 0, 3, 2, 1, 2, 3, 0]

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
	_caer()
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


## Cada pieza tiene su sitio en el mapa: al mover la camara no la siguen, y las que salen por un lado vuelven por el otro. Todo sale
## del tiempo y de su numero, sin azar ni nada que guardar.
func _caer() -> void:
	var nieve := 0 if _juego._es_selva else 1
	var vista: Rect2 = (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(PIEZA)
	for k: int in CUANTAS[nieve]:
		var edad: float = _tiempo / TARDA[nieve] + k * 0.618
		var vuelta := floorf(edad)
		edad -= vuelta
		var n := k * 7.31 + vuelta * 3.17
		var sitio := Vector2(fposmod(sin(n * 12.9898) * 43758.5, 1.0), fposmod(sin(n * 78.233) * 12543.7, 1.0)) * 4000.0
		# La hoja se posa un momento antes de irse. El copo se deshace al tocar el suelo.
		var baja: float = edad if nieve else minf(1.0, edad / 0.85)
		var mece := sin(baja * 15.0 + k) * (3.0 if nieve else 7.0)
		sitio += Vector2(mece + baja * 26.0, (baja - 1.0) * DESDE[nieve])
		sitio = vista.position + (sitio - vista.position).posmodv(vista.size)
		var dibujo := k % 4
		if nieve and edad > 0.9:
			dibujo = 3
		elif not nieve:
			dibujo = POSTURAS[int(baja * 15.0 + k) % 8] if baja < 1.0 else 1
			dibujo += 4 if k % 3 == 0 else 0
		_poner(CAEN, Rect2(dibujo * PIEZA, nieve * PIEZA, PIEZA, PIEZA), sitio)


## Siempre en los pixeles del mapa.
func _poner(hoja: Texture2D, trozo: Rect2, centro: Vector2) -> void:
	var mide := trozo.size * Figura.ESCALA
	var esquina := ((centro - mide / 2) / Figura.ESCALA).round() * Figura.ESCALA
	draw_texture_rect_region(hoja, Rect2(esquina, mide), trozo)
