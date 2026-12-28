extends Panel
## El menu que sale al pulsar un «+» del poblado: los campamentos que faltan, con su precio. Los que no se pueden pagar
## salen con candado. Va pegado a su sitio del mapa aunque se mueva la camara.

signal escogido(indice: int)

const FILA := Vector2(276, 46)
const MARGEN := 18.0
const CABECERA := 46.0

var ui
## Funcion que dice donde se ve ahora el sitio en la ventana.
var _donde: Callable
var _filas: Array[Button] = []


func preparar(interfaz) -> void:
	ui = interfaz
	ui.add_child(self)
	add_theme_stylebox_override("panel", Piezas.estilo("piel"))
	var cabecera: Label = ui._texto(Rect2(MARGEN, 14, FILA.x, CABECERA - 14), 18, ui.ORO, HORIZONTAL_ALIGNMENT_CENTER, Piezas.TITULOS)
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
	var y := CABECERA + 4
	for i in _filas.size():
		_filas[i].visible = i not in ui.construidos
		if _filas[i].visible:
			_filas[i].position = Vector2(MARGEN, y)
			y += FILA.y + 2
	size = Vector2(FILA.x + MARGEN * 2, y + 20)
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
	var cabe: Rect2 = ui.franja().grow(-8)
	var x := sitio.x + 54 if sitio.x + 54 + size.x < cabe.end.x else sitio.x - 54 - size.x
	position = (Vector2(x, sitio.y - size.y / 2).clamp(cabe.position, cabe.end - size) / 2).round() * 2
	for i in _filas.size():
		_filas[i].disabled = ui.huesos < ui.precio_choza(i)
		_filas[i].queue_redraw()


func _dibujar(b: Button, i: int) -> void:
	var cerrado := b.disabled
	ui._pintar_mini(b, ui.ICONO_CAMPAMENTO + i, Vector2(6, 2), Color(1, 1, 1, 0.4) if cerrado else Color.WHITE)
	ui._letra(b, ui.NOMBRES[i], 54, 21, 130, 16, Color("a89f9a") if cerrado else ui.CREMA, HORIZONTAL_ALIGNMENT_LEFT, Piezas.TITULOS)
	ui._letra(b, "%d de carne" % Edificio.CARNE_GRUPO[i], 54, 37, 110, 13, Color("8f8780") if cerrado else Piezas.TENUE, HORIZONTAL_ALIGNMENT_LEFT)
	var precio: int = ui.precio_choza(i)
	var tono: Color = ui.ROJO if cerrado else ui.ORO
	if precio == 0:
		ui._letra(b, "Gratis", 160, 30, 104, 17, tono, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		ui._recurso(b, Vector2(174 if cerrado else 202, 2 if cerrado else 12), true)
		ui._letra(b, str(precio), 160, 21 if cerrado else 30, 76 if cerrado else 104, 18, tono, HORIZONTAL_ALIGNMENT_RIGHT)
	if cerrado:
		ui._letra(b, "Faltan %d" % (precio - ui.huesos), 140, 38, 96, 13, ui.ROJO, HORIZONTAL_ALIGNMENT_RIGHT)
		for trozo: Rect2 in [Rect2(246, 20, 18, 14), Rect2(248, 12, 4, 8), Rect2(258, 12, 4, 8), Rect2(250, 10, 10, 4)]:      # candado
			b.draw_rect(trozo, Color("cdbd98"))
		b.draw_rect(Rect2(254, 24, 2, 6), Piezas.TINTA)
