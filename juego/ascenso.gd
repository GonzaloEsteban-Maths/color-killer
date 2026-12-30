class_name Ascenso
extends Node2D
## El destello de una tropa que sube de rango: un aro en el suelo, rayos de luz, chispas y un rombo dorado por
## rango sobre la cabeza. Sigue a la tropa y desaparece solo.

const DURA := 1.6
const ORO := Color("ffd45e")
const CLARO := Color("fff3c4")
const OCRE := Color("b8681f")
const CHISPAS := 12
const RAYOS := 5
## Un pixel del juego, en unidades del mapa.
const PIXEL := 0.5
static var _rombos: Array[Texture2D] = []

var tropa: Unidad
## Funciones que dicen donde se ven los pies y cuanto levanta el dibujo.
var pies: Callable
var alto := 20.0

var _t := 0.0


static func mostrar(u: Unidad, en: Node, donde_pisa: Callable, levanta: float) -> void:
	var a := Ascenso.new()
	a.tropa = u
	a.pies = donde_pisa
	a.alto = levanta
	a.position = donde_pisa.call(u)
	en.add_child(a)


func _process(delta: float) -> void:
	_t += delta / DURA
	if _t >= 1.0 or not is_instance_valid(tropa) or tropa.vida <= 0:
		queue_free()
		return
	position = pies.call(tropa)
	queue_redraw()


## Un cuadro de tantos pixeles del juego, siempre en su cuadricula.
func _pixel(p: Vector2, ancho: int, alto_px: int, color: Color) -> void:
	draw_rect(Rect2((p / PIXEL).round() * PIXEL, Vector2(ancho, alto_px) * PIXEL), color)


## El rombo del rango, entero y medio deshecho. Se dibuja una vez para todos.
static func _rombo(deshecho: bool) -> Texture2D:
	if _rombos.is_empty():
		for roto: bool in [false, true]:
			var dibujo := Image.create_empty(15, 15, false, Image.FORMAT_RGBA8)
			for y in 15:
				for x in 15:
					var lejos := absi(x - 7) + absi(y - 7)
					if lejos <= 7 and not (roto and (x + y) % 2):
						dibujo.set_pixel(x, y, Color("1d1520") if lejos > 5 else CLARO if lejos < 2 or x + y == 11 else OCRE if x + y > 16 else ORO)
			_rombos.append(ImageTexture.create_from_image(dibujo))
	return _rombos[int(deshecho)]


func _draw() -> void:
	# A saltos de 24 por segundo, como los demas efectos, y en los pixeles del mapa aunque la tropa ande.
	var t := floorf(_t * DURA * 24.0) / 24.0 / DURA
	draw_set_transform((position / PIXEL).round() * PIXEL - position)
	var radio: float = tropa.datos.radio
	# Aro de pinceladas que se abre por el suelo y va perdiendo trozos
	var abre := 1.0 - pow(1.0 - minf(1.0, t * 1.8), 3.0)
	var trazos := 14 + int(radio)
	for n in trazos:
		if fposmod(n * 0.618, 1.0) < 1.15 - t * 1.6:
			var p := Vector2.from_angle(n * TAU / trazos) * radio * (0.6 + 1.3 * abre) * Vector2(1.0, 0.7)
			var plano := absf(p.y) > absf(p.x) * 0.7
			_pixel(p, 6 if plano else 3, 2 if plano else 4, ORO if n % 3 else CLARO)
			_pixel(p + Vector2(0, 1 if plano else 2), 6 if plano else 3, 1, OCRE)
	# Rayos de luz que despegan del suelo, cortados en tramos
	for n in RAYOS:
		var sube := t * 2.2 - absf(n - (RAYOS - 1) * 0.5) * 0.08
		var x := (n / (RAYOS - 1.0) - 0.5) * radio * 1.7
		for k in 4:
			var desde := (sube * 1.6 - k * 0.22) * (alto + 26.0)
			if desde > 0.0 and desde < alto + 26.0:
				_pixel(Vector2(x, -desde), 2 if n % 2 else 3, 18 - k * 3, CLARO if k < 2 else ORO)
	# Chispas que suben
	for n in CHISPAS:
		var sube := fposmod(t * 1.5 + n * 0.37, 1.0)
		if sube < 1.3 - t:
			_pixel(Vector2(sin(n * 2.4 + t * 5.0) * radio, -sube * (alto + 16.0)), 2, 2, CLARO if n % 2 else ORO)
	# Rombos del rango: dan un salto al salir y se deshacen al final
	var salta := minf(1.0, t * 8.0)
	for n in tropa.rango:
		var c := Vector2((n - (tropa.rango - 1) * 0.5) * 9.0, -alto - 12.0 - 5.0 * sin(salta * PI * 0.75) * 1.4)
		var dibujo := _rombo(t > 0.88)
		draw_texture_rect(dibujo, Rect2((c / PIXEL).round() * PIXEL - Vector2(3.5, 3.5), dibujo.get_size() * PIXEL), false)
