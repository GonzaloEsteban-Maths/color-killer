class_name Sonidos
## Todos los sonidos de la pelea. Cada grupo elige uno al azar y descansa un poco
## antes de volver a sonar, para que una pelea grande no sea un griterio.

## Como mucho suenan estos a la vez.
const MAXIMO := 8
## "pausa": milisegundos entre dos sonidos del grupo. El numero de cada archivo es su volumen.
## "siempre": suena aunque ya haya demasiados a la vez.
const GRUPOS := {
	"clic": {"pausa": 40, "siempre": true, "archivos": {"clic_1.wav": 0.2}},
	"construir": {"pausa": 300, "siempre": true, "archivos": {"construir_1.wav": 0.45}},
	"mejorar": {"pausa": 150, "siempre": true, "archivos": {"mejorar_1.wav": 0.4}},
	"desplegar": {"pausa": 200, "siempre": true, "archivos": {"desplegar_1.wav": 0.4}},
	"destruido": {"pausa": 300, "siempre": true, "archivos": {"destruido_1.wav": 0.6}},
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
	"gorak": {"pausa": 500, "siempre": true, "archivos": {"heroe_gorak.wav": 0.5}},
	"zara": {"pausa": 500, "siempre": true, "archivos": {"heroe_zara.wav": 0.4}},
	"uma": {"pausa": 500, "siempre": true, "archivos": {"heroe_uma.wav": 0.25}},
	"bruk": {"pausa": 500, "siempre": true, "archivos": {"heroe_bruk.wav": 0.45}},
	"ascenso": {"pausa": 400, "siempre": true, "archivos": {"ascenso.wav": 0.3}},
	"bendicion": {"pausa": 500, "siempre": true, "archivos": {"bendicion.wav": 0.3}},
	"heroe_llega": {"pausa": 300, "siempre": true, "archivos": {"invocar_heroe.wav": 0.35}},
	"heroe_muere": {"pausa": 500, "siempre": true, "archivos": {"heroe_muere.wav": 0.25}},
	"mordisco": {"pausa": 150, "archivos": {"mordisco_1.ogg": 0.35}},
	"raptor_acecho": {"pausa": 1800, "archivos": {
		"raptor_grito_1.wav": 0.32, "raptor_grito_2.wav": 0.32, "raptor_gorjeo_1.wav": 0.3, "raptor_gorjeo_2.wav": 0.3}},
	"raptor_ataque": {"pausa": 400, "archivos": {
		"raptor_ataque_1.wav": 0.3, "raptor_ataque_2.wav": 0.28, "raptor_ataque_3.wav": 0.3, "raptor_ataque_4.wav": 0.28}},
	"raptor_mordisco": {"pausa": 150, "archivos": {"raptor_mordisco_1.wav": 0.28, "raptor_mordisco_2.wav": 0.28}},
	"raptor_dolor": {"pausa": 300, "archivos": {"raptor_dolor_1.wav": 0.3, "raptor_dolor_2.wav": 0.3, "raptor_dolor_3.wav": 0.3}},
	"raptor_muerte": {"pausa": 400, "archivos": {"raptor_muerte_1.wav": 0.36, "raptor_muerte_2.wav": 0.36}},
	"triceratops_ataque": {"pausa": 500, "archivos": {"triceratops_ataque_1.ogg": 0.42, "triceratops_ataque_2.ogg": 0.5}},
	"triceratops_dolor": {"pausa": 350, "archivos": {"triceratops_dolor_1.ogg": 0.45, "triceratops_dolor_2.ogg": 0.38}},
}

## Canal de cada grupo, para el volumen por separado de Ajustes. Los que no estan son de combate.
const AVISOS := ["clic", "construir", "mejorar", "desplegar", "destruido", "ascenso", "bendicion", "heroe_llega", "heroe_muere"]
const ANIMALES := ["raptor", "triceratops", "lobo", "mamut", "mordisco"]

## Los momentos importantes de la partida: archivo y volumen. Suenan siempre, de uno en uno.
const ANUNCIOS := {
	"inicio": ["inicio_oleada.wav", 0.22],
	"superada": ["oleada_superada.wav", 0.24],
	"victoria": ["victoria.ogg", 0.45],
	"derrota": ["derrota.ogg", 1.0],
}

static var _siguiente := {}
static var _anuncio: AudioStreamPlayer
static var _sonando := 0


static func canal(grupo: String) -> StringName:
	if grupo in AVISOS:
		return &"Avisos"
	return &"Criaturas" if ANIMALES.any(func(a: String) -> bool: return grupo.begins_with(a)) else &"Combate"


## Devuelve si ha llegado a sonar.
static func sonar(arbol: SceneTree, grupo: String) -> bool:
	var ahora := Time.get_ticks_msec()
	var lleno: bool = _sonando >= MAXIMO and not GRUPOS[grupo].get("siempre", false)
	if lleno or ahora < _siguiente.get(grupo, 0):
		return false
	_siguiente[grupo] = ahora + GRUPOS[grupo].pausa
	var archivos: Dictionary = GRUPOS[grupo].archivos
	var nombre: String = archivos.keys().pick_random()
	# Va suelto, fuera de la unidad, para que no se corte si esta muere.
	var altavoz := AudioStreamPlayer.new()
	altavoz.stream = load("res://sonidos/" + nombre)
	altavoz.volume_linear = archivos[nombre]
	altavoz.bus = canal(grupo)
	if arbol.paused:      # los botones y las muestras de Ajustes
		altavoz.process_mode = Node.PROCESS_MODE_ALWAYS
	altavoz.pitch_scale = randf_range(0.9, 1.1)
	altavoz.finished.connect(altavoz.queue_free)
	altavoz.tree_exited.connect(func() -> void: _sonando -= 1)
	_sonando += 1
	arbol.root.add_child(altavoz)
	altavoz.play()
	return true


## Devuelve cuantos segundos dura, para que la musica se aparte mientras tanto.
static func anunciar(arbol: SceneTree, momento: String) -> float:
	callar_anuncio()
	_anuncio = AudioStreamPlayer.new()
	_anuncio.stream = load("res://sonidos/" + ANUNCIOS[momento][0])
	_anuncio.volume_linear = ANUNCIOS[momento][1]
	_anuncio.bus = &"Avisos"
	_anuncio.process_mode = Node.PROCESS_MODE_ALWAYS      # la musica espera a que acabe, tambien en pausa
	_anuncio.finished.connect(_anuncio.queue_free)
	arbol.root.add_child(_anuncio)
	_anuncio.play()
	return _anuncio.stream.get_length()


static func callar_anuncio() -> void:
	if is_instance_valid(_anuncio):
		_anuncio.queue_free()
	_anuncio = null
