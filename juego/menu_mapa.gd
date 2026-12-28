extends Panel
## El menu que sale al pulsar un «+» del poblado: los campamentos que faltan, con su precio. Los que no se pueden pagar
## salen con candado. Va pegado a su sitio del mapa aunque se mueva la camara.

signal escogido(indice: int)

const FILA := Vector2(218, 38)
const MARGEN := 6.0
const CABECERA := 24.0

var ui
## Funcion que dice donde se ve ahora el sitio en la ventana.
var _donde: Callable
var _filas: Array[Button] = []


func preparar(interfaz) -> void:
	ui = interfaz
	ui.add_child(self)
	add_theme_stylebox_override("panel", ui._estilo(Color("241c1f"), Color("be9059")))
	var cabecera: Label = ui._texto(Rect2(MARGEN, 2, FILA.x, CABECERA), 13, ui.ORO)
	cabecera.text = "¿Qué construyes aquí?"
	cabecera.reparent(self, false)
	for i in ui.TIPOS.size():
		var b: Button = ui._boton(Rect2(Vector2.ZERO, FILA), "")
		b.reparent(self, false)
		b.pressed.connect(func() -> void: escogido.emit(i))
		b.draw.connect(_dibujar.bind(b, i))
		_filas.append(b)
	hide()


func abrir(donde: Callable) -> void:
	_donde = donde
	var y := CABECERA + 3
	for i in _filas.size():
		_filas[i].visible = i not in ui.construidos
		if _filas[i].visible:
			_filas[i].position = Vector2(MARGEN, y)
			y += FILA.y + 3
	size = Vector2(FILA.x + MARGEN * 2, y + 4)
	show()
	_process(0)


## El campamento que se senala con el raton, o -1.
func senalado() -> int:
	if visible:
		for i in _filas.size():
			if _filas[i].visible and _filas[i].is_hovered():
				return i
	return -1


func _process(_delta: float) -> void:
	if not visible:
		return
	var sitio: Vector2 = _donde.call()
	# A la derecha del «+», o a la izquierda si no cabe. Siempre dentro de la franja del mapa.
	var x := sitio.x + 30 if sitio.x + 30 + size.x < 956 else sitio.x - 30 - size.x
	position = Vector2(x, sitio.y - size.y / 2).clamp(Vector2(4, ui.MAPA_ARRIBA + 6), Vector2(956, ui.MAPA_ABAJO - 6) - size).round()
	for i in _filas.size():
		_filas[i].disabled = ui.dinero < ui.COSTES[i]
		_filas[i].queue_redraw()


func _dibujar(b: Button, i: int) -> void:
	var letra := b.get_theme_font("font")
	var cerrado := b.disabled
	ui._pintar_icono(b, ui.ICONO_CAMPAMENTO + i, Rect2(4, 2, 32, 32), Color(1, 1, 1, 0.4) if cerrado else Color.WHITE)
	b.draw_string(letra, Vector2(42, 16), ui.NOMBRES[i], HORIZONTAL_ALIGNMENT_LEFT, 110, 13, Color("a89f9a") if cerrado else ui.CREMA)
	var cuantas: int = ui.CANTIDADES[i]
	b.draw_string(letra, Vector2(42, 30), "%d %s" % [cuantas, "tropa" if cuantas == 1 else "tropas"], HORIZONTAL_ALIGNMENT_LEFT, 110, 11, Color("857d7a") if cerrado else Color("cdb99c"))
	b.draw_string(letra, Vector2(132, 17 if cerrado else 23), str(ui.COSTES[i]), HORIZONTAL_ALIGNMENT_RIGHT, 58 if cerrado else 76, 15, ui.ROJO if cerrado else ui.ORO)
	if cerrado:
		b.draw_string(letra, Vector2(112, 31), "Faltan %d" % (ui.COSTES[i] - ui.dinero), HORIZONTAL_ALIGNMENT_RIGHT, 78, 11, ui.ROJO)
		var c := Vector2(203, 18)      # candado
		b.draw_arc(c + Vector2(0, -3), 4, PI, TAU, 10, Color("cdbd98"), 2)
		b.draw_rect(Rect2(c + Vector2(-6, -2), Vector2(12, 9)), Color("cdbd98"))
		b.draw_rect(Rect2(c + Vector2(-1, 1), Vector2(2, 4)), Color("353135"))
