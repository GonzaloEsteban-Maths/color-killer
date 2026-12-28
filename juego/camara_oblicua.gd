extends "res://juego/camara.gd"
## Camara de juego de estrategia: se mueve llevando el raton al borde de la pantalla, ademas de con WASD, las flechas
## o arrastrando. Solo tiene aumentos exactos: cada pixel del dibujo ocupa 1, 2 o 3 del monitor. Con uno intermedio, unos
## pixeles saldrian mas grandes que otros y la imagen temblaria al moverse. Para ver lejos esta el minimapa.

const NIVELES := [1, 2, 3]
## Lo cerca del borde que tiene que estar el raton, en puntos de la pantalla.
const BORDE := 10.0
var nivel := 0
## Donde estaria la camara sin ajustarla a pixeles enteros.
var _libre := Vector2.ZERO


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
	var medio := _franja().size / zoom.x / 2
	_libre = (_libre + cuanto).clamp(medio, (terreno - medio).max(medio))
	# La esquina de la vista cae en un pixel entero: si no, la imagen temblaria.
	var fino := zoom.x * _estirado()
	var esquina := _libre + offset - get_viewport_rect().size / zoom.x / 2
	position = _libre + (esquina * fino).round() / fino - esquina


func ir_a(punto: Vector2) -> void:
	mover(punto - _libre)


## El trozo de mapa que se ve ahora.
func vista() -> Rect2:
	var mide := _franja().size / zoom.x
	return Rect2(_libre - mide / 2, mide)

func _encuadrar() -> void:
	zoom = Vector2.ONE * 2.0 * NIVELES[nivel] / _estirado()
	offset.y = _subida() / zoom.y
	mover(Vector2.ZERO)

func _estirado() -> float:
	return get_viewport().get_final_transform().get_scale().x
