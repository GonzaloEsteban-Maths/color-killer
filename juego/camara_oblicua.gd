extends "res://juego/camara.gd"
## Camara de juego de estrategia: se mueve llevando el raton al borde de la pantalla, ademas de con WASD, las flechas
## o arrastrando. Tiene niveles de zoom fijos.

## Lo que ocupa en la pantalla cada pixel del dibujo. Los menores de 1 son las vistas alejadas.
const NIVELES := [0.5, 0.75, 1.0, 2.0]
## Lo cerca del borde que tiene que estar el raton, en puntos de la ventana de 960 x 720.
const BORDE := 10.0
## Lo que mide el mapa, en unidades del juego.
var terreno := MAPA
var nivel := 1
## Donde estaria la camara sin ajustarla a pixeles enteros.
var _libre := Vector2.ZERO


func _ready() -> void:
	get_viewport().size_changed.connect(_encuadrar)
	_encuadrar()


func _process(delta: float) -> void:
	super(delta)
	mover(_empuje() * VELOCIDAD * delta / (zoom.x * Engine.time_scale))


## Hacia donde empuja el raton. Tambien cuenta si se ha salido un poco por el borde de la ventana.
func _empuje() -> Vector2:
	if not Ajustes.borde or not get_window().has_focus():
		return Vector2.ZERO
	var raton := get_viewport().get_final_transform().affine_inverse() * Vector2(DisplayServer.mouse_get_position() - get_window().position)
	return _hacia_el_borde(raton, get_viewport_rect().size)


static func _hacia_el_borde(raton: Vector2, ventana: Vector2) -> Vector2:
	var lado := Vector2(
		float(raton.x > ventana.x - BORDE) - float(raton.x < BORDE),
		float(raton.y > ventana.y - BORDE) - float(raton.y < BORDE))
	return lado.normalized()


func acercar(cuanto: float) -> void:
	var raton := get_global_mouse_position()
	var antes := zoom.x
	nivel = clampi(nivel + (1 if cuanto > 1 else -1), 0, NIVELES.size() - 1)
	_encuadrar()
	mover((raton - _libre) * (1 - antes / zoom.x))


func mover(cuanto: Vector2) -> void:
	var medio := MAPA / zoom.x / 2
	_libre = (_libre + cuanto).clamp(medio, (terreno - medio).max(medio))
	# La esquina de la vista cae en un pixel entero: si no, la imagen temblaria.
	var fino := zoom.x * _estirado()
	var esquina := _libre + offset - get_viewport_rect().size / zoom.x / 2
	position = _libre + (esquina * fino).round() / fino - esquina


func ir_a(punto: Vector2) -> void:
	mover(punto - _libre)


## El trozo de mapa que se ve ahora.
func vista() -> Rect2:
	return Rect2(_libre - MAPA / zoom.x / 2, MAPA / zoom.x)


func _encuadrar() -> void:
	zoom = Vector2.ONE * 2.0 * NIVELES[nivel] / _estirado()
	# De lejos hay que mezclar pixeles vecinos: si no, unos desaparecerian y otros no.
	get_parent().texture_filter = TEXTURE_FILTER_LINEAR if NIVELES[nivel] < 1 else TEXTURE_FILTER_NEAREST
	offset.y = SUBIDA / zoom.y
	mover(Vector2.ZERO)


func _estirado() -> float:
	return get_viewport().get_final_transform().get_scale().x
