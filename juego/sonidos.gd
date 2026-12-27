class_name Sonidos
## Todos los sonidos de la pelea. Cada grupo elige uno al azar y descansa un poco
## antes de volver a sonar, para que una pelea grande no sea un griterio.

## Como mucho suenan estos a la vez.
const MAXIMO := 8
## "pausa": milisegundos entre dos sonidos del grupo. El numero de cada archivo es su volumen.
const GRUPOS := {
	"quejido": {"pausa": 120, "archivos": {
		"quejido_1.mp3": 0.43, "quejido_2.mp3": 2.5, "quejido_3.mp3": 1.0,
		"quejido_4.mp3": 2.7, "quejido_5.mp3": 0.73, "quejido_6.mp3": 4.0}},
	"mamut_dolor": {"pausa": 500, "archivos": {"mamut_dolor.wav": 0.4}},
	"maza": {"pausa": 110, "archivos": {"maza_1.wav": 0.35, "maza_2.wav": 0.35, "maza_3.wav": 0.35}},
	"jabalina": {"pausa": 150, "archivos": {"jabalina_1.wav": 0.25, "jabalina_2.wav": 0.25}},
	"piedra": {"pausa": 150, "archivos": {"piedra_1.ogg": 0.35}},
	"orbe": {"pausa": 250, "archivos": {"orbe_1.wav": 0.25, "orbe_2.wav": 0.25}},
	"pisoton": {"pausa": 200, "archivos": {"pisoton_1.ogg": 0.45}},
	"lobo_ataque": {"pausa": 300, "archivos": {"lobo_ataque_1.wav": 0.35, "lobo_ataque_2.wav": 0.33, "lobo_ataque_3.wav": 0.33}},
	"lobo_dolor": {"pausa": 200, "archivos": {"lobo_dolor_1.wav": 0.65, "lobo_dolor_2.wav": 0.75}},
	"lobo_aullido": {"pausa": 1000, "archivos": {"lobo_aullido.mp3": 0.5}},
	"mordisco": {"pausa": 150, "archivos": {"mordisco_1.ogg": 0.35}},
	"raptor_ataque": {"pausa": 250, "archivos": {"raptor_ataque_1.ogg": 0.3, "raptor_ataque_2.ogg": 0.27}},
	"raptor_dolor": {"pausa": 200, "archivos": {"raptor_dolor_1.ogg": 0.4, "raptor_dolor_2.ogg": 0.3}},
	"triceratops_ataque": {"pausa": 500, "archivos": {"triceratops_ataque_1.ogg": 0.42, "triceratops_ataque_2.ogg": 0.5}},
	"triceratops_dolor": {"pausa": 350, "archivos": {"triceratops_dolor_1.ogg": 0.45, "triceratops_dolor_2.ogg": 0.38}},
}

static var _siguiente := {}
static var _sonando := 0


## Devuelve si ha llegado a sonar.
static func sonar(arbol: SceneTree, grupo: String) -> bool:
	var ahora := Time.get_ticks_msec()
	if _sonando >= MAXIMO or ahora < _siguiente.get(grupo, 0):
		return false
	_siguiente[grupo] = ahora + GRUPOS[grupo].pausa
	var archivos: Dictionary = GRUPOS[grupo].archivos
	var nombre: String = archivos.keys().pick_random()
	# Va suelto, fuera de la unidad, para que no se corte si esta muere.
	var altavoz := AudioStreamPlayer.new()
	altavoz.stream = load("res://sonidos/" + nombre)
	altavoz.volume_linear = archivos[nombre]
	altavoz.pitch_scale = randf_range(0.9, 1.1)
	altavoz.finished.connect(altavoz.queue_free)
	altavoz.tree_exited.connect(func() -> void: _sonando -= 1)
	_sonando += 1
	arbol.root.add_child(altavoz)
	altavoz.play()
	return true
