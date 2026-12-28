class_name Pantalla
## El tamano de la ventana. La pantalla mide como poco 1280 x 720 puntos y crece con el monitor, sin bandas negras.
## El aumento va de medio en medio: asi cada pixel de la interfaz, que son 2 puntos, ocupa pixeles enteros del monitor.

const MINIMA := Vector2i(1280, 720)


static func vigilar(ventana: Window) -> void:
	ventana.size_changed.connect(_ajustar.bind(ventana))
	_ajustar(ventana)


static func _ajustar(ventana: Window) -> void:
	var cabe := minf(float(ventana.size.x) / MINIMA.x, float(ventana.size.y) / MINIMA.y)
	if cabe <= 0:
		return
	var factor := aumento(cabe) / cabe
	if not is_equal_approx(ventana.content_scale_factor, factor):
		ventana.content_scale_factor = factor


## Pixeles del monitor por cada punto. En una ventana mas pequena que la minima no queda mas remedio que encoger.
static func aumento(cabe: float) -> float:
	return floorf(cabe * 2.0 + 0.001) / 2.0 if cabe >= 1.0 else cabe


## Lo que hay que mover algo de `mide` para que quede en el centro, en pixeles enteros de la interfaz.
static func centrar(nodo: CanvasItem, mide: Vector2) -> Vector2:
	return ((nodo.get_viewport_rect().size - mide) / 4.0).floor() * 2.0
