class_name Ambiente
extends AudioStreamPlayer
## Sonido de fondo de cada mapa, muy bajito y sin fin: la selva, el viento de la nieve o el volcan.

## En el orden de niveles.gd.
const PISTAS := ["ambiente_selva.wav", "ambiente_nieve.wav", "ambiente_volcan.wav", "ambiente_selva.wav"]


func _ready() -> void:
	# Tambien suena en pausa, para poder ajustar su volumen.
	process_mode = PROCESS_MODE_ALWAYS
	bus = &"Ambiente"
	# Un instante despues, cuando la partida ya sabe que mapa es.
	_empezar.call_deferred()


func _empezar() -> void:
	var pista: AudioStreamWAV = load("res://sonidos/" + PISTAS[Niveles.elegido])
	pista.loop_mode = AudioStreamWAV.LOOP_FORWARD
	pista.loop_begin = 0
	pista.loop_end = int(pista.get_length() * pista.mix_rate)
	stream = pista
	volume_linear = 0.0
	play()
	create_tween().set_ignore_time_scale().tween_property(self, "volume_linear", 1.0, 3.0)
