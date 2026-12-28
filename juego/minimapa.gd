extends Control
## El mapa entero en pequeno: tropas en azul, enemigos en rojo y un recuadro con lo que se ve en pantalla.
## Al pulsar o arrastrar encima, la camara va a ese sitio.

const TRIBU := Color("8cc8f5")
const ENEMIGO := Color("ff5a3c")
const MARCO := Color("91603e")
const FONDO := Color("211c21")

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
	draw_rect(Rect2(Vector2.ZERO, size).grow(4), FONDO)
	draw_rect(Rect2(Vector2.ZERO, size).grow(3), MARCO, false, 2)
	draw_texture_rect(_dibujo, Rect2(Vector2.ZERO, size), false)
	for e: Edificio in _juego.edificios.get_children():
		if e.vida > 0:
			_punto(e.position, 6.0 if e == _juego.hoguera else 4.0, TRIBU)
	for grupo: String in ["aliados", "enemigos"]:
		for u: Unidad in get_tree().get_nodes_in_group(grupo):
			if not u is Edificio:
				_punto(u.position, 4.0 if u.datos.radio > 20 else 3.0, TRIBU if u.datos.aliado else ENEMIGO)
	var vista: Rect2 = _camara.vista()
	draw_rect(Rect2(vista.position / _terreno * size, vista.size / _terreno * size), Color.WHITE, false, 1)


func _punto(donde: Vector2, lado: float, color: Color) -> void:
	if not Rect2(Vector2.ZERO, _terreno).has_point(donde):
		return
	var p := donde / _terreno * size
	draw_rect(Rect2(p - Vector2.ONE * (lado / 2 + 0.7), Vector2.ONE * (lado + 1.4)), FONDO)
	draw_rect(Rect2(p - Vector2.ONE * lado / 2, Vector2.ONE * lado), color)
