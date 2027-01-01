extends Node2D
## La luz que echan en el suelo la gran hoguera y los fuegos de los campamentos. Va encima del poblado y debajo de las sombras y
## de las tropas. Es un solo nodo: solo se redibuja cuando la llama cambia de tamano o cambia un edificio. No sabe nada de la pelea.
## El dibujo lo hace disenos/mapas/generar_vida.js: tres tamanos de la hoguera arriba y tres de los fuegos pequenos abajo.

const Vida := preload("res://juego/vida_mapa.gd")
const LUZ := preload("res://disenos/mapas/luz.png")
const GRANDE := Vector2(400, 264)
const PEQUENA := Vector2(144, 100)
const TAMANOS := 3
## Veces por segundo que la llama puede cambiar.
const RITMO := 8.0

var _juego
var _tiempo := 0.0
var _habia := []


func preparar(juego) -> void:
	_juego = juego


func _process(delta: float) -> void:
	_tiempo += delta / Engine.time_scale
	var hay := []
	for e: Edificio in _juego.edificios.get_children():
		if e.vida <= 0:
			continue
		if e == _juego.hoguera:
			hay.append([e.position, GRANDE, 0.0, _tamano(0, e.animation == "debil")])
		elif e.indice >= 0 and Vida.FUEGOS[e.indice] != Vector2.INF:
			hay.append([e.position + Vida.FUEGOS[e.indice] + Vector2(0, 4), PEQUENA, GRANDE.y, _tamano(e.indice + 1, false)])
	if hay != _habia:
		_habia = hay
		queue_redraw()


## La llama tiembla despacio, de un tamano al de al lado. Con la vibracion quitada en Ajustes, se queda quieta.
func _tamano(cual: int, debil: bool) -> int:
	if Efectos.sacudidas == Efectos.QUIETO:
		return 0 if debil else 1
	var t := floorf(_tiempo * RITMO) / RITMO
	var n := clampi(roundi(1.0 + sin(t * 2.3 + cual * 1.7) * 0.75 + sin(t * 5.9 + cual * 4.1) * 0.6), 0, TAMANOS - 1)
	return mini(n, 1) if debil else n


func _draw() -> void:
	for f: Array in _habia:
		var esquina: Vector2 = (_juego._visto(f[0]) / Figura.ESCALA - f[1] / 2).round() * Figura.ESCALA
		draw_texture_rect_region(LUZ, Rect2(esquina, f[1] * Figura.ESCALA), Rect2(Vector2(f[3] * f[1].x, f[2]), f[1]))
