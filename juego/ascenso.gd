class_name Ascenso
extends Node2D
## El destello de una tropa que sube de rango: un aro en el suelo, una columna de luz, chispas y un rombo dorado por
## rango sobre la cabeza. Sigue a la tropa y desaparece solo.

const DURA := 1.6
const ORO := Color("ffd45e")
const CLARO := Color("fff3c4")
const CHISPAS := 12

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


func _draw() -> void:
	var radio: float = tropa.datos.radio
	var se_va := 1.0 - _t
	# Aro que se abre por el suelo
	var abre := 1.0 - pow(1.0 - minf(1.0, _t * 1.8), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.7))
	draw_arc(Vector2.ZERO, radio * (0.6 + 1.3 * abre), 0, TAU, 32, Color(ORO, se_va), 2.5)
	draw_circle(Vector2.ZERO, radio * 1.1, Color(ORO, 0.35 * se_va))
	draw_set_transform(Vector2.ZERO)
	# Columna de luz que se estrecha
	var luz := clampf(1.0 - _t * 1.6, 0.0, 1.0)
	var ancho := radio * (0.4 + 0.6 * luz)
	var arriba := -alto - 26.0
	draw_polygon([Vector2(-ancho, 0), Vector2(ancho, 0), Vector2(ancho * 0.7, arriba), Vector2(-ancho * 0.7, arriba)],
		[Color(CLARO, 0.55 * luz), Color(CLARO, 0.55 * luz), Color(ORO, 0.0), Color(ORO, 0.0)])
	# Chispas que suben
	for n in CHISPAS:
		var sube := fposmod(_t * 1.5 + n * 0.37, 1.0)
		var p := Vector2(sin(n * 2.4 + _t * 5.0) * radio, -sube * (alto + 16.0))
		draw_rect(Rect2(p.round() - Vector2.ONE, Vector2(2, 2)), Color(CLARO if n % 2 else ORO, se_va * (1.0 - sube * 0.6)))
	# Rombos del rango
	var salta := minf(1.0, _t * 5.0)
	var lado := 4.0 * salta
	for n in tropa.rango:
		var c := Vector2((n - (tropa.rango - 1) * 0.5) * 11.0, -alto - 12.0 - 5.0 * salta)
		var fuerza := minf(1.0, se_va * 3.0)
		for forma: Array in [[lado + 1.5, Color("1d1520")], [lado, ORO], [lado * 0.4, CLARO]]:
			var g: float = forma[0]
			draw_colored_polygon([c + Vector2(0, -g), c + Vector2(g, 0), c + Vector2(0, g), c + Vector2(-g, 0)], Color(forma[1], fuerza))
