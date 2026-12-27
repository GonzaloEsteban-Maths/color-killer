class_name Musica
extends AudioStreamPlayer
## Musica suave de fondo: las piezas se van turnando mientras dura el juego.

const PISTAS := ["musica_oasis.ogg", "musica_bosques.ogg"]
const SEGUNDOS_ENTRADA := 3.0

## Lo que elige el jugador, de 0 a 100. Se guarda en su ordenador para la proxima vez.
static var volumen := 50.0
static var callada := false
static var archivo := "user://musica.cfg"
## Para que al jugar otra vez la musica siga por donde iba.
static var _pista := 0
static var _segundo := 0.0

var _entrada: Tween


func _ready() -> void:
	var ajustes := ConfigFile.new()
	if ajustes.load(archivo) == OK:
		volumen = clampf(ajustes.get_value("musica", "volumen", volumen), 0, 100)
		callada = ajustes.get_value("musica", "callada", callada)
	finished.connect(_siguiente)
	_tocar()


func _exit_tree() -> void:
	_segundo = get_playback_position()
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
	if _entrada:
		_entrada.kill()
	volume_linear = _fuerza()
	if callada:
		alternar()


## Al cuadrado, para que el oido note la barra pareja. Al 50 % queda bajita, por debajo de los golpes.
func _fuerza() -> float:
	return 0.8 * pow(volumen / 100.0, 2)


func _siguiente() -> void:
	_pista = (_pista + 1) % PISTAS.size()
	_segundo = 0.0
	_tocar()


func _tocar() -> void:
	stream = load("res://sonidos/" + PISTAS[_pista])
	volume_linear = 0.0
	if _entrada:
		_entrada.kill()
	_entrada = create_tween()
	_entrada.tween_property(self, "volume_linear", _fuerza(), SEGUNDOS_ENTRADA)
	play(_segundo)
	stream_paused = callada
