extends Camera2D
## Camara para recorrer el mapa: con las teclas de controles.gd, arrastrar con el raton y rueda para el zoom.

const MAPA := Vector2(960, 540)
const VELOCIDAD := 520.0
## Con 1 se ve el mapa entero, que es como empieza la partida.
const ZOOM_MIN := 1.0
const ZOOM_MAX := 4.0
## La franja del mapa no esta en el centro de la ventana: el panel de abajo es mas alto que el de arriba.
const SUBIDA := 46.0

## Mientras se arrastra un escuadron el mapa no se mueve.
var quieta := false


func _ready() -> void:
	offset.y = SUBIDA / zoom.y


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
	zoom = Vector2.ONE * clampf(antes * cuanto, ZOOM_MIN, ZOOM_MAX)
	offset.y = SUBIDA / zoom.y
	mover((raton - position) * (1 - antes / zoom.x))


## Mueve la camara sin que se vea nada fuera del mapa.
func mover(cuanto: Vector2) -> void:
	var medio := MAPA / zoom.x / 2
	position = (position + cuanto).clamp(medio, (MAPA - medio).max(medio))

