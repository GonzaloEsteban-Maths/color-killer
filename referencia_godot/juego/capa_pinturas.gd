class_name CapaPinturas
extends Control
## Los iconos son pinturas rupestres, no pixel art: se dibujan suavizados. Los botones y paneles que los llevan si son de pixeles,
## asi que cada uno tiene encima esta capa, solo para sus iconos. Se vacia sola cada vez que su dueno se vuelve a dibujar.

const DIBUJO := preload("res://disenos/interfaz/iconos_rupestres.png")
const LADO := 128
const POR_FILA := 8

var _iconos := []
var _encima: Array[Callable] = []
## En que fotograma se empezo a llenar.
var _cuando := -1


static func en(donde: CanvasItem) -> CapaPinturas:
	if not donde.has_meta("pinturas"):
		var capa := CapaPinturas.new()
		capa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		capa.use_parent_material = true      # si el boton se pone en gris, sus iconos tambien
		donde.set_meta("pinturas", capa)
		donde.add_child(capa)
		donde.draw.connect(capa._repasar)
	return donde.get_meta("pinturas")


func poner(n: int, rect: Rect2, tono: Color) -> void:
	_empezar()
	_iconos.append([n, rect, tono])


## Algo que va por encima de los iconos. Recibe el lienzo donde dibujar.
func encima(dibuja: Callable) -> void:
	_empezar()
	_encima.append(dibuja)


func _empezar() -> void:
	if _cuando != Engine.get_process_frames():
		_cuando = Engine.get_process_frames()
		_iconos.clear()
		_encima.clear()
	queue_redraw()


## Su dueno se ha vuelto a dibujar, y esta vez sin iconos.
func _repasar() -> void:
	if _cuando != Engine.get_process_frames():
		_empezar()


func _draw() -> void:
	for icono: Array in _iconos:
		draw_texture_rect_region(DIBUJO, icono[1], Rect2(Vector2(icono[0] % POR_FILA, icono[0] / POR_FILA) * LADO, Vector2.ONE * LADO), icono[2])
	for dibuja in _encima:
		dibuja.call(self)
