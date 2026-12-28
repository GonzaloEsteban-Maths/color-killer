extends Camera2D
## Camara para recorrer el mapa: con las teclas de controles.gd, arrastrar con el raton y rueda para el zoom.

const MAPA := Vector2(960, 540)
const VELOCIDAD := 520.0
const ZOOM_MAX := 4.0

## Lo que mide el mapa, en unidades del juego.
var terreno := MAPA

## Mientras se arrastra un escuadron el mapa no se mueve.
var quieta := false


func _ready() -> void:
	get_viewport().size_changed.connect(_encuadrar)
	_encuadrar()


## El trozo de pantalla en que se ve el mapa, sin los paneles.
func _franja() -> Rect2:
	return get_parent().get_node("Interfaz").franja()


## La franja del mapa no esta en el centro de la pantalla: el panel de abajo es mas alto que el de arriba.
func _subida() -> float:
	return get_viewport_rect().size.y / 2 - _franja().get_center().y


## Lo mas lejos que se puede mirar sin que se vea nada fuera del mapa.
func _zoom_minimo() -> float:
	var cabe := _franja().size / terreno
	return maxf(cabe.x, cabe.y)


func _encuadrar() -> void:
	zoom = Vector2.ONE * clampf(zoom.x, _zoom_minimo(), ZOOM_MAX)
	offset.y = _subida() / zoom.y
	mover(Vector2.ZERO)

func _process(delta: float) -> void:
	mover(Input.get_vector("camara_izquierda", "camara_derecha", "camara_arriba", "camara_abajo") * VELOCIDAD * delta / (zoom.x * Engine.time_scale))


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and evento.button_mask != 0 and not quieta:
		mover(-evento.relative / zoom.x)
	elif evento.is_action_pressed("acercar"):
		acercar(1.15)
	elif evento.is_action_pressed("alejar"):
		acercar(1 / 1.15)


func acercar(cuanto: float) -> void:
	var raton := get_global_mouse_position()
	var antes := zoom.x
	zoom *= cuanto
	_encuadrar()
	mover((raton - position) * (1 - antes / zoom.x))

## Mueve la camara sin que se vea nada fuera del mapa.
func mover(cuanto: Vector2) -> void:
	var medio := _franja().size / zoom.x / 2
	position = (position + cuanto).clamp(medio, (terreno - medio).max(medio))

