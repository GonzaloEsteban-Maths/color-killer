extends "res://juego/camara.gd"
## Camara de juego de estrategia: se mueve llevando el raton al borde de la pantalla, ademas de con WASD, las flechas
## o arrastrando. La vista lejana reduce cada bloque de 2x2 pixeles del dibujo a uno.

const NIVELES := [0.5, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0]
const NIVEL_INICIAL := 1
## Lo cerca del borde que tiene que estar el raton, en puntos de la pantalla.
const BORDE := 10.0
var nivel := NIVEL_INICIAL
## Donde estaria la camara sin ajustarla a pixeles enteros.
var _libre := Vector2.ZERO
## La vibracion: cuanto, lo que le queda y lo que duraba, y hacia donde esta apartada ahora.
var _vibra := 0.0
var _vibra_queda := 0.0
var _vibra_dura := 1.0
var _aparta := Vector2.ZERO


func _process(delta: float) -> void:
	super(delta)
	if _vibra_queda > 0:
		_vibrar(delta / Engine.time_scale)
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
	var centro := _libre if _aparta == Vector2.ZERO else (_libre + _aparta / zoom.x).clamp(medio, (terreno - medio).max(medio))
	var esquina := centro + offset - get_viewport_rect().size / zoom.x / 2
	position = centro + (esquina * fino).round() / fino - esquina


func ir_a(punto: Vector2) -> void:
	mover(punto - _libre)


## El trozo de mapa que se ve ahora.
func vista() -> Rect2:
	var mide := _franja().size / zoom.x
	return Rect2(_libre - mide / 2, mide)

func _encuadrar() -> void:
	var aumento: float = 2.0 * NIVELES[nivel] / _estirado()
	if nivel == 0:
		aumento = maxf(aumento, _zoom_minimo())
	zoom = Vector2.ONE * aumento
	offset.y = _subida() / zoom.y
	mover(Vector2.ZERO)

func _estirado() -> float:
	return get_viewport().get_final_transform().get_scale().x


## Una vibracion corta, en puntos de la interfaz. La piden las explosiones y los jefes con Efectos.temblar.
## Una floja no corta a otra mas fuerte que siga en marcha.
func temblar(cuanto: float, dura: float) -> void:
	if cuanto >= _vibra * _vibra_queda / _vibra_dura:
		_vibra = cuanto
		_vibra_queda = dura
		_vibra_dura = dura


## A saltos de un lado a otro, treinta por segundo y cada vez menos.
func _vibrar(delta: float) -> void:
	_vibra_queda = maxf(0.0, _vibra_queda - delta)
	var salto := int(_vibra_queda * 30.0)
	_aparta = Vector2([1, -1, 1, -1][salto % 4], [1, 1, -1, -1][salto % 4]) * _vibra * _vibra_queda / _vibra_dura
	if _vibra_queda == 0.0:
		_aparta = Vector2.ZERO
