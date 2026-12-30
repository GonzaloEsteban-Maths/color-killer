extends Control
## El mapa entero en pequeno: tropas en azul, enemigos en rojo y un recuadro con lo que se ve en pantalla.
## Al pulsar o arrastrar encima, la camara va a ese sitio.

const TRIBU := Color("8cc8f5")
const ENEMIGO := Color("ff5a3c")
const FONDO := Piezas.TINTA

var _juego: Node2D
var _camara: Camera2D
var _terreno: Vector2
var _dibujo: Texture2D


## suelo: el dibujo del mapa ya reducido. terreno: lo que mide el mapa en unidades del juego.
func preparar(juego: Node2D, camara: Camera2D, terreno: Vector2, suelo: Image) -> void:
	_juego = juego
	_camara = camara
	_terreno = terreno
	_dibujo = ImageTexture.create_from_image(suelo)
	_juego.ui.islas.append(self)
	set_meta("marco", _juego.ui.MARCO)
	get_viewport().size_changed.connect(_recolocar)
	_recolocar()


func _recolocar() -> void:
	position = _juego.ui.sitio_minimapa()


func _process(_delta: float) -> void:
	queue_redraw()


func _gui_input(evento: InputEvent) -> void:
	var pulsa: bool = evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT
	if pulsa or evento is InputEventMouseMotion and evento.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_camara.ir_a(evento.position / size * _terreno)
	# Ni los clics ni la rueda llegan al mapa que hay debajo.
	accept_event()


func _draw() -> void:
	if not _dibujo:
		return
	draw_style_box(Piezas.estilo("piedra"), Rect2(Vector2.ZERO, size).grow(_juego.ui.MARCO))
	draw_rect(Rect2(Vector2.ZERO, size).grow(2), FONDO)
	draw_texture_rect(_dibujo, Rect2(Vector2.ZERO, size), false)
	if _juego.construccion and _juego.construccion.informe.visible:
		for fila: Dictionary in _juego.prevision(_juego.ui.ronda):
			var i: int = fila.camino
			var entrada: Vector2 = _juego.rutas[i][6] / _terreno * size
			entrada = entrada.clamp(Vector2(10, 10), size - Vector2(10, 10))
			draw_circle(entrada, 9, FONDO)
			draw_string(Piezas.LETRA, entrada + Vector2(-8, 5), _juego.nombres_rutas[i].left(1), HORIZONTAL_ALIGNMENT_CENTER, 16, 14, Piezas.ORO)
	for e: Edificio in _juego.edificios.get_children():
		if e.vida > 0 and e.tipo in ["muralla", "puerta"]:
			# Trazos finos y sin borde, para que una linea se vea como una linea.
			for sitio: Vector2 in _juego.obras.trozos_de(e):
				draw_rect(Rect2((sitio / _terreno * size / 2).round() * 2 - Vector2(1, 1), Vector2(4, 4)), TRIBU if e.tipo == "muralla" else Piezas.ORO)
		elif e.vida > 0:
			_punto(e.position, 8.0 if e == _juego.hoguera else 6.0, TRIBU)
	for grupo: String in ["aliados", "enemigos"]:
		for u: Unidad in get_tree().get_nodes_in_group(grupo):
			if not u is Edificio and u.demora <= 0:
				_punto(u.position, 6.0 if u.datos.radio > 20 else 4.0, TRIBU if u.datos.aliado else ENEMIGO)
	var vista: Rect2 = _camara.vista()
	var ventana := Rect2(vista.position / _terreno * size, vista.size / _terreno * size).intersection(Rect2(Vector2.ZERO, size))
	draw_rect(ventana.grow(-1), Piezas.CREMA, false, 2)


func _punto(donde: Vector2, lado: float, color: Color) -> void:
	if not Rect2(Vector2.ZERO, _terreno).has_point(donde):
		return
	var p := (donde / _terreno * size / 2).round() * 2
	draw_rect(Rect2(p - Vector2.ONE * (lado / 2 + 2), Vector2.ONE * (lado + 4)), FONDO)
	draw_rect(Rect2(p - Vector2.ONE * lado / 2, Vector2.ONE * lado), color)
