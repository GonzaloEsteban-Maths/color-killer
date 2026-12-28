class_name Musica
extends AudioStreamPlayer
## Una pieza para el menu, otra para preparar el poblado y otra para la oleada.

const PISTAS := {"menu": "musica_menu.ogg", "gestion": "musica_oasis.ogg", "oleada": "musica_bosques.ogg"}
const SEGUNDOS_ENTRADA := 2.0
const SEGUNDOS_SALIDA := 0.6
## Respiro entre el final del anuncio y la musica.
const SEGUNDOS_SILENCIO := 0.3

## Lo que elige el jugador, de 0 a 100. Se guarda en su ordenador para la proxima vez.
static var volumen := 50.0
static var callada := false
static var archivo := "user://musica.cfg"
## Por donde iba cada pieza, para seguir desde ahi cuando le vuelva a tocar.
static var _segundos := {"menu": 0.0, "gestion": 0.0, "oleada": 0.0}

var _fase := "gestion"
var _cambio: Tween
## De 0 (apagada) a 1 (entera). Aparte del volumen, para poder mover la barra en mitad de un cambio.
var _nivel := 0.0:
	set(valor):
		_nivel = valor
		volume_linear = _nivel * _fuerza()


func _init(fase := "gestion") -> void:
	_fase = fase


func _ready() -> void:
	var ajustes := ConfigFile.new()
	if ajustes.load(archivo) == OK:
		volumen = clampf(ajustes.get_value("musica", "volumen", volumen), 0, 100)
		callada = ajustes.get_value("musica", "callada", callada)
	# En pausa sigue sonando, para poder ajustar su volumen.
	process_mode = PROCESS_MODE_ALWAYS
	bus = &"Musica"
	add_to_group("musica")
	finished.connect(_repetir)
	_tocar(_fase)


func _exit_tree() -> void:
	_segundos[_fase] = get_playback_position()
	guardar()


func guardar() -> void:
	var ajustes := ConfigFile.new()
	ajustes.set_value("musica", "volumen", volumen)
	ajustes.set_value("musica", "callada", callada)
	ajustes.save(archivo)


func alternar() -> void:
	callada = not callada
	stream_paused = callada


func poner_volumen(cuanto: float) -> void:
	volumen = cuanto
	volume_linear = _nivel * _fuerza()
	if callada:
		alternar()


## Apaga la musica del todo, deja sonar el anuncio solo y despues entra la pieza de la nueva fase.
func cambiar(fase: String, momento: String) -> void:
	if _cambio:
		_cambio.kill()
	_cambio = create_tween().set_ignore_time_scale()
	if not callada and volume_linear > 0.001:
		_cambio.tween_property(self, "_nivel", 0.0, SEGUNDOS_SALIDA)
	_cambio.tween_callback(_anunciar.bind(fase, momento))


func _anunciar(fase: String, momento: String) -> void:
	_nivel = 0.0
	var segundos := Sonidos.anunciar(get_tree(), momento)
	_cambio = create_tween().set_ignore_time_scale()
	_cambio.tween_interval(segundos + SEGUNDOS_SILENCIO)
	_cambio.tween_callback(_tocar.bind(fase))


## Al cuadrado, para que el oido note la barra pareja. Al 50 % queda bajita, por debajo de los golpes.
func _fuerza() -> float:
	return 0.8 * pow(volumen / 100.0, 2)


func _repetir() -> void:
	play()
	stream_paused = callada


func _tocar(fase: String) -> void:
	if stream:
		_segundos[_fase] = get_playback_position()
	_fase = fase
	stream = load("res://sonidos/" + PISTAS[fase])
	_nivel = 0.0
	play(_segundos[fase])
	stream_paused = callada
	_cambio = create_tween().set_ignore_time_scale()
	_cambio.tween_property(self, "_nivel", 1.0, SEGUNDOS_ENTRADA)
