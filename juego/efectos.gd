class_name Efectos
extends Node2D
## El unico sitio que dibuja los efectos de la pelea: golpes, polvo, sangre, estelas... Son solo dibujo.
## Las unidades avisan de lo que pasa con Efectos.avisar() y siguen a lo suyo. Si no hay gestor, no caben mas o la
## calidad es baja, no se ve y ya esta: el dano, los disparos y las muertes no dependen de esto.
##
## Todo va en dos capas, suelo y aire, con sitio fijo que se reutiliza. Las particulas no son nodos: las mueve efectos.gdshader.
## Cada tipo de efecto nuevo hay que aprobarlo y medirlo antes: ver docs/efectos-visuales.md.

enum {MUY_BAJA, BAJA, MEDIA, ALTA, MUY_ALTA, CRITICA}
enum {EMERGENCIA, BAJO, MEDIO, ALTO, ULTRA}

## La ficha de cada efecto aprobado. Lo que vale si no se pone:
##   "prioridad": BAJA      "grupo": ""        impacto, herida, muerte o estela: comparte ese tope
##   "suelo": false         "sangre": false    se quita al desactivar la sangre
##   "agrupa": 0.0          los que salen a la vez en casillas de este lado se juntan en uno mayor
##   "recorre": false       se reparte por el camino segun pasa el proyectil, en vez de salir de golpe
##   "partes": [...]        de que se compone. Si falta sitio, la primera es la ultima en quitarse. Con una sola, va en la ficha:
##     "cantidad": 4          "dibujos": [0]     casillas de disenos/efectos/efectos.png: a cada una le toca una
##     "fotogramas": 1        si es una animacion, las casillas seguidas que ocupa: hasta 7
##     "apunta": false        gira el dibujo hacia donde vuela
##     "dura": [0.2, 0.4]     "tamano": [2, 1]   al nacer y al morir. Una casilla entera mide 24
##     "velocidad": [20, 60]  al salir: frenan hasta pararse
##     "abanico": TAU         cuanto se abren alrededor de la direccion del golpe
##     "gravedad": 0.0        "alto": 0.0        "colores": [Color.WHITE]
const FICHAS := {
	"impacto_maza": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		# El destello
		{"cantidad": 1, "dibujos": [1], "fotogramas": 4, "dura": [0.2, 0.24], "tamano": [24, 24], "velocidad": [0, 0], "alto": 9.0},
		# Chispas que salen disparadas
		{"cantidad": 7, "dibujos": [5], "apunta": true, "dura": [0.18, 0.34], "tamano": [6, 4], "velocidad": [130, 260], "abanico": 1.7, "alto": 9.0},
		# Esquirlas de hueso que saltan y caen
		{"cantidad": 5, "dibujos": [6, 7], "dura": [0.35, 0.55], "tamano": [4, 4], "velocidad": [60, 140], "abanico": 2.4, "gravedad": 260.0, "alto": 11.0},
	]},
	"impacto_jabalina": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [28], "fotogramas": 4, "apunta": true, "dura": [0.18, 0.22], "tamano": [26, 26], "velocidad": [20, 20], "abanico": 0.0, "alto": 9.0},
		{"cantidad": 5, "dibujos": [5], "apunta": true, "dura": [0.14, 0.26], "tamano": [6, 4], "velocidad": [170, 300], "abanico": 0.7, "alto": 9.0},
		# Astillas del palo, que rebotan hacia atras
		{"cantidad": 4, "dibujos": [37], "dura": [0.35, 0.5], "tamano": [6, 6], "velocidad": [-110, -40], "abanico": 1.8, "gravedad": 280.0, "alto": 11.0},
	]},
	"impacto_piedra": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [16], "fotogramas": 4, "dura": [0.26, 0.3], "tamano": [38, 38], "velocidad": [0, 0], "alto": 2.0},
		{"cantidad": 7, "dibujos": [22, 23], "dura": [0.4, 0.6], "tamano": [6, 5], "velocidad": [70, 160], "gravedad": 300.0, "alto": 10.0},
		{"cantidad": 5, "dibujos": [20, 21], "dura": [0.35, 0.6], "tamano": [6, 12], "velocidad": [30, 70], "gravedad": -20.0, "alto": 5.0},
	]},
	"impacto_orbe": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [8], "fotogramas": 4, "dura": [0.28, 0.34], "tamano": [42, 42], "velocidad": [0, 0], "alto": 9.0},
		{"cantidad": 7, "dibujos": [12], "apunta": true, "dura": [0.2, 0.36], "tamano": [7, 4], "velocidad": [110, 210], "alto": 9.0},
		# Motas que suben flotando
		{"cantidad": 5, "dibujos": [13], "dura": [0.4, 0.6], "tamano": [5, 3], "velocidad": [20, 70], "gravedad": -120.0, "alto": 9.0},
	]},
	"impacto_mamut": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [16], "fotogramas": 4, "dura": [0.3, 0.36], "tamano": [60, 60], "velocidad": [0, 0], "alto": 1.0},
		{"cantidad": 1, "dibujos": [1], "fotogramas": 4, "dura": [0.2, 0.24], "tamano": [32, 32], "velocidad": [0, 0], "alto": 10.0},
		{"cantidad": 8, "dibujos": [20, 21], "dura": [0.4, 0.6], "tamano": [8, 16], "velocidad": [50, 110], "gravedad": -20.0, "alto": 4.0},
		{"cantidad": 6, "dibujos": [22, 23], "dura": [0.4, 0.6], "tamano": [6, 5], "velocidad": [80, 170], "abanico": 2.6, "gravedad": 300.0, "alto": 9.0},
	]},
	"impacto_garra": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [24], "fotogramas": 4, "apunta": true, "dura": [0.2, 0.24], "tamano": [22, 22], "velocidad": [30, 30], "abanico": 0.5, "alto": 9.0},
		{"cantidad": 6, "dibujos": [5], "apunta": true, "dura": [0.14, 0.28], "tamano": [5, 3], "velocidad": [110, 220], "abanico": 1.5, "alto": 9.0},
	]},
	"impacto_cuernos": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [28], "fotogramas": 4, "apunta": true, "dura": [0.22, 0.26], "tamano": [44, 44], "velocidad": [30, 30], "abanico": 0.0, "alto": 10.0},
		{"cantidad": 1, "dibujos": [16], "fotogramas": 4, "dura": [0.26, 0.32], "tamano": [46, 46], "velocidad": [0, 0], "alto": 1.0},
		{"cantidad": 6, "dibujos": [5], "apunta": true, "dura": [0.18, 0.32], "tamano": [7, 4], "velocidad": [150, 290], "abanico": 1.3, "alto": 10.0},
		{"cantidad": 7, "dibujos": [20, 21], "dura": [0.4, 0.6], "tamano": [7, 14], "velocidad": [50, 120], "abanico": 2.6, "gravedad": -20.0, "alto": 4.0},
	]},
	"impacto_fuego": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [32], "fotogramas": 4, "dura": [0.28, 0.34], "tamano": [36, 36], "velocidad": [0, 0], "alto": 11.0},
		{"cantidad": 9, "dibujos": [36], "dura": [0.35, 0.6], "tamano": [6, 3], "velocidad": [40, 130], "gravedad": -160.0, "alto": 9.0},
	]},
	"impacto_espiritu": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [8], "fotogramas": 4, "dura": [0.24, 0.3], "tamano": [30, 30], "velocidad": [0, 0], "alto": 9.0, "colores": [Color("c8ff8a")]},
		{"cantidad": 8, "dibujos": [13], "dura": [0.4, 0.6], "tamano": [5, 3], "velocidad": [30, 90], "gravedad": -120.0, "alto": 9.0, "colores": [Color("c8ff8a")]},
	]},
	# Al recibir un golpe: un chorro y gotas hacia donde empuja.
	"sangre_herida": {"prioridad": BAJA, "grupo": "herida", "sangre": true, "agrupa": 10.0, "partes": [
		{"cantidad": 1, "dibujos": [44], "fotogramas": 4, "apunta": true, "dura": [0.24, 0.3], "tamano": [15, 18], "velocidad": [40, 40], "abanico": 0.6, "alto": 9.0},
		{"cantidad": 5, "dibujos": [38], "apunta": true, "dura": [0.25, 0.4], "tamano": [6, 4], "velocidad": [40, 105], "abanico": 1.6, "gravedad": 300.0, "alto": 9.0},
	]},
	"sangre_herida_grande": {"prioridad": BAJA, "grupo": "herida", "sangre": true, "agrupa": 10.0, "partes": [
		{"cantidad": 1, "dibujos": [44], "fotogramas": 4, "apunta": true, "dura": [0.26, 0.32], "tamano": [24, 28], "velocidad": [50, 50], "abanico": 0.6, "alto": 13.0},
		{"cantidad": 6, "dibujos": [38], "apunta": true, "dura": [0.3, 0.45], "tamano": [8, 5], "velocidad": [55, 135], "abanico": 1.6, "gravedad": 300.0, "alto": 13.0},
	]},
	# Al morir: gotas que saltan y una mancha que se borra. Las de los animales grandes son mayores.
	"sangre_muerte": {"prioridad": MEDIA, "grupo": "muerte", "sangre": true, "agrupa": 16.0, "cantidad": 8, "dibujos": [38], "apunta": true,
		"dura": [0.3, 0.5], "tamano": [6, 4], "velocidad": [30, 80], "gravedad": 300.0, "alto": 9.0},
	"sangre_muerte_grande": {"prioridad": MEDIA, "grupo": "muerte", "sangre": true, "agrupa": 16.0, "cantidad": 8, "dibujos": [38], "apunta": true,
		"dura": [0.35, 0.55], "tamano": [8, 5], "velocidad": [45, 110], "gravedad": 300.0, "alto": 13.0},
	"mancha_muerte": {"prioridad": BAJA, "suelo": true, "sangre": true, "agrupa": 16.0, "cantidad": 1, "dibujos": [40, 41, 42],
		"dura": [3.0, 10.0], "tamano": [18, 20], "velocidad": [0, 0]},
	"mancha_muerte_grande": {"prioridad": BAJA, "suelo": true, "sangre": true, "agrupa": 16.0, "cantidad": 1, "dibujos": [40, 41, 42],
		"dura": [3.0, 10.0], "tamano": [34, 38], "velocidad": [0, 0]},
	# Mientras vuela un proyectil. Es lo primero que se quita si falta sitio o va lento.
	"estela_jabalina": {"prioridad": MUY_BAJA, "grupo": "estela", "recorre": true, "cantidad": 5, "dibujos": [43], "apunta": true,
		"dura": [0.15, 0.25], "tamano": [22, 14], "velocidad": [8, 12], "abanico": 0.0, "colores": [Color(1, 1, 1, 0.65)]},
	"estela_piedra": {"prioridad": MUY_BAJA, "grupo": "estela", "recorre": true, "cantidad": 5, "dibujos": [20, 21],
		"dura": [0.2, 0.3], "tamano": [5, 9], "velocidad": [4, 14], "gravedad": -20.0, "colores": [Color(1, 1, 1, 0.8)]},
	"estela_orbe": {"prioridad": MUY_BAJA, "grupo": "estela", "recorre": true, "cantidad": 5, "dibujos": [13],
		"dura": [0.2, 0.3], "tamano": [10, 4], "velocidad": [5, 20]},
}
## Que efectos salen con cada aviso y para quien: {"golpe": {"todos": [...], "triceratops": [...]}}.
## Avisos: golpe (quien lo da), herida (quien lo recibe, si no es un edificio), muerte (quien cae), disparo (quien lo suelta) y llegada (quien lo solto).
## Quien dispara un proyectil hace el dano al soltarlo, asi que su impacto se dibuja en la llegada y no en el golpe.
## Los heroes van por su nombre ("gorak") y los lobos son "lobo", aunque por dentro sean guerreros.
const AVISOS := {
	"golpe": {
		"guerrero_maza_1": ["impacto_maza"], "guardian_hueso_1": ["impacto_maza"], "jinete_mamut_1": ["impacto_mamut"], "jinete_raptor_1": ["impacto_jabalina"],
		"velocirraptor": ["impacto_garra"], "triceratops": ["impacto_cuernos"], "lobo": ["impacto_garra"],
		"ruk": ["impacto_maza"], "gorak": ["impacto_mamut"], "bruk": ["impacto_cuernos"],
		"zara": ["impacto_fuego"], "uma": ["impacto_espiritu"],
	},
	"disparo": {"lancero_1": ["estela_jabalina"], "hechicero_1": ["estela_orbe"]},
	"llegada": {"lancero_1": ["impacto_jabalina"], "hechicero_1": ["impacto_orbe"]},
	"herida": {
		"todos": ["sangre_herida"],
		"jinete_mamut_1": ["sangre_herida_grande"], "triceratops": ["sangre_herida_grande"], "bruk": ["sangre_herida_grande"],
	},
	"muerte": {
		"todos": ["sangre_muerte", "mancha_muerte"],
		"jinete_mamut_1": ["sangre_muerte_grande", "mancha_muerte_grande"], "triceratops": ["sangre_muerte_grande", "mancha_muerte_grande"],
		"bruk": ["sangre_muerte_grande", "mancha_muerte_grande"],
	},
}
## Lo que se usa de verdad. Las pruebas ponen aqui efectos inventados.
static var tipos := FICHAS
static var eventos := AVISOS

const HOJA := preload("res://disenos/efectos/efectos.png")
## Pixeles de cada casilla de la hoja.
const CASILLA := 48.0

# --- Topes. No dependen de cuantas unidades haya. ---
const TOPE_AIRE := 1000
const TOPE_SUELO := 150
const TOPE_GRUPO := {"impacto": 100, "herida": 100, "muerte": 75, "estela": 100}
## Particulas nuevas y avisos distintos que se atienden en un fotograma.
const POR_FOTOGRAMA := 200
const POR_FOTOGRAMA_SUELO := 50
const TOPE_COLA := 256
## Parte de la capa que puede llenar cada prioridad: lo importante siempre encuentra sitio.
const CUPO := [0.4, 0.6, 0.75, 0.9, 1.0, 1.0]
## Un efecto agrupado lleva como mucho estas veces sus particulas.
const GRUPO_MAYOR := 3.0

# --- Calidad: de EMERGENCIA a ULTRA. ---
const NOMBRES := ["Emergencia", "Bajo", "Medio", "Alto", "Ultra"]
const DENSIDAD := [0.08, 0.25, 0.5, 0.75, 1.0]
const SANGRE := [0.125, 0.25, 0.5, 0.75, 1.0]
## Lo menos importante que se dibuja en cada una.
const MINIMA := [ALTA, BAJA, BAJA, MUY_BAJA, MUY_BAJA]
## Cuanto puede pasarse un fotograma de lo que da la pantalla antes de bajar, y con cuanto se puede volver a subir.
const LENTO := 1.12
const FLUIDO := 1.05
## Segundos seguidos asi para bajar y para subir. Si al subir vuelve a ir lento, la siguiente vez espera el doble.
const ESPERA_BAJAR := 0.5
const ESPERA_SUBIR := 3.0
const ESPERA_MAXIMA := 48.0

## Las dos primeras se eligen en Ajustes.
static var calidad_maxima := ULTRA
static var sangre := true:
	set(valor):
		sangre = valor
		# Las manchas que ya hay se van al momento. En el suelo solo hay sangre.
		if not sangre and is_instance_valid(actual):
			actual.suelo.vaciar()
static var automatica := true
## El de la partida que se esta jugando.
static var actual: Efectos

var calidad := ULTRA
var suelo: Capa
var aire: Capa
## Para las estadisticas.
var pedidos := 0
var emitidas := 0
var descartados := 0
var fuera := 0

var _tiempo := 0.0
var _grupos := {}
var _cola: Array[Array] = []
## En que sitio de la cola esta cada grupo, y cuantos han querido entrar en este fotograma.
var _agrupados := {}
var _vistos := 0
var _vista := Rect2()
## Donde se ve un punto del mapa: cambia en los sitios altos.
var _visto: Callable
var _pegamento: ShaderMaterial
## Su propio azar: si usara el de todos, encender los efectos cambiaria la pelea.
var _azar := RandomNumberGenerator.new()
var _antes := 0
var _media := 0.0
var _mal := 0.0
var _bien := 0.0
var _espera_subir := ESPERA_SUBIR
var _objetivo := 1000.0 / 60


## Cuantas cosas siguen vivas, sin repasarlas una a una: se apunta en que instante caduca cada una.
class Cuenta:
	const CUBO := 0.05
	const CUBOS := 256
	const VIDA_MAXIMA := CUBO * (CUBOS - 2)
	var vivas := 0
	var _caducan := PackedInt32Array()
	var _cubo := 0

	func _init() -> void:
		_caducan.resize(CUBOS)

	func apuntar(caduca: float) -> void:
		vivas += 1
		_caducan[ceili(caduca / CUBO) % CUBOS] += 1

	func borrar(caduca: float) -> void:
		vivas -= 1
		_caducan[ceili(caduca / CUBO) % CUBOS] -= 1

	## Si ya se ha descontado. Un hueco no se reutiliza antes, para no contarlo dos veces.
	func pasada(caduca: float) -> bool:
		return caduca <= _cubo * CUBO

	func vaciar() -> void:
		vivas = 0
		_caducan.fill(0)

	func pasar(ahora: float) -> void:
		var hasta := floori(ahora / CUBO)
		_cubo = maxi(_cubo, hasta - CUBOS)
		while _cubo < hasta:
			_cubo += 1
			vivas -= _caducan[_cubo % CUBOS]
			_caducan[_cubo % CUBOS] = 0


## Un monton de particulas que se dibujan de una vez. El sitio se aparta al empezar y no crece.
class Capa extends MultiMeshInstance2D:
	## Huecos que mira antes de rendirse.
	const INTENTOS := 8
	var tope := 0
	var recicla := false
	var cuenta := Cuenta.new()
	var _caduca := PackedFloat32Array()
	var _prioridad := PackedByteArray()
	var _siguiente := 0

	func preparar(cuantas: int, pisa_viejas: bool, material_comun: Material) -> Capa:
		tope = cuantas
		recicla = pisa_viejas
		material = material_comun
		texture = HOJA
		_caduca.resize(tope)
		_prioridad.resize(tope)
		var cuadro := QuadMesh.new()
		cuadro.size = Vector2.ONE
		multimesh = MultiMesh.new()
		multimesh.mesh = cuadro
		multimesh.use_colors = true
		multimesh.use_custom_data = true
		multimesh.instance_count = tope
		# Las posiciones las calcula el shader: Godot no puede saber lo que ocupan.
		multimesh.custom_aabb = AABB(Vector3(-1e5, -1e5, -1), Vector3(2e5, 2e5, 2))
		for i in tope:
			multimesh.set_instance_transform_2d(i, Transform2D(Vector2(-1, 0.001), Vector2.ZERO, Vector2.ZERO))
		hide()
		return self

	func vaciar() -> void:
		cuenta.vaciar()
		_caduca.fill(0)
		hide()

	## El hueco para una particula nueva, o -1. Las importantes le quitan el sitio a las que lo son menos.
	func hueco(prioridad: int) -> int:
		var peor := -1
		for k in INTENTOS:
			var i := (_siguiente + k) % tope
			if cuenta.pasada(_caduca[i]):
				_siguiente = i + 1
				return i
			if (recicla or _prioridad[i] < prioridad) and (peor < 0 or _prioridad[i] < _prioridad[peor]):
				peor = i
		if peor >= 0:
			cuenta.borrar(_caduca[peor])
		_siguiente = (peor if peor >= 0 else _siguiente) + 1
		return peor

	## Escribe todos los datos: de la particula que hubo antes en ese hueco no queda nada.
	func poner(i: int, ahora: float, dura: float, prioridad: int, donde: Vector2, velocidad: Vector2, color: Color, datos: Color) -> void:
		dura = minf(dura, Cuenta.VIDA_MAXIMA)
		_caduca[i] = ahora + dura
		_prioridad[i] = prioridad
		cuenta.apuntar(_caduca[i])
		multimesh.set_instance_transform_2d(i, Transform2D(Vector2(ahora, dura), velocidad, donde))
		multimesh.set_instance_color(i, color)
		multimesh.set_instance_custom_data(i, datos)


## Lo llaman las unidades. Sin gestor o sin efectos para eso, no hace nada.
## hacia es la direccion del golpe; en un disparo, el camino entero. tarda son los segundos hasta que llega. escala agranda los de un jefe.
static func avisar(que: String, quien: String, donde: Vector2, hacia := Vector2.ZERO, escala := 1.0, tarda := 0.0) -> void:
	if actual == null or not eventos.has(que):
		return
	var suyos: Dictionary = eventos[que]
	for tipo: String in suyos.get(quien, suyos.get("todos", [])):
		actual.pedir(tipo, donde, hacia, escala, tarda)


## Lo pone un nivel: el suelo debajo de las sombras y el aire por encima de las tropas.
static func montar(nivel: Node2D, visto: Callable, encima_de: Node, debajo_de: Node) -> Efectos:
	var e := Efectos.new()
	e.name = "Efectos"
	e._visto = visto
	e._pegamento = ShaderMaterial.new()
	e._pegamento.shader = preload("res://juego/efectos.gdshader")
	e._pegamento.set_shader_parameter("hoja", HOJA.get_size() / CASILLA)
	e.suelo = Capa.new().preparar(TOPE_SUELO, true, e._pegamento)
	e.aire = Capa.new().preparar(TOPE_AIRE, false, e._pegamento)
	nivel.add_child(e.suelo)
	nivel.move_child(e.suelo, encima_de.get_index() + 1)
	nivel.add_child(e)
	nivel.move_child(e, debajo_de.get_index())
	e.add_child(e.aire)
	return e


func _enter_tree() -> void:
	actual = self
	calidad = calidad_maxima
	for grupo: String in TOPE_GRUPO:
		_grupos[grupo] = Cuenta.new()
	var pantalla := DisplayServer.screen_get_refresh_rate()
	# En una pantalla de 50 o 60 imagenes por segundo no se puede ir mas deprisa. En una mas rapida bastan 60.
	_objetivo = 1000.0 / clampf(pantalla, 30, 60) if pantalla > 0 else 1000.0 / 60
	for dato: String in ["particulas", "descartados", "calidad"]:
		if not Performance.has_custom_monitor("Efectos/" + dato):
			Performance.add_custom_monitor("Efectos/" + dato, _dato.bind(dato))


func _exit_tree() -> void:
	if actual == self:
		actual = null
		for dato: String in ["particulas", "descartados", "calidad"]:
			Performance.remove_custom_monitor("Efectos/" + dato)


static func _dato(cual: String) -> int:
	if actual == null:
		return 0
	match cual:
		"particulas": return actual.vivas()
		"descartados": return actual.descartados
	return actual.calidad


func vivas() -> int:
	return suelo.cuenta.vivas + aire.cuenta.vivas


func resumen() -> String:
	return "Efectos: %s · %d partículas · %d descartados" % [NOMBRES[calidad], vivas(), descartados]


## Apunta un efecto. Se dibujan todos juntos al final, los importantes primero.
func pedir(tipo: String, donde: Vector2, hacia := Vector2.ZERO, escala := 1.0, tarda := 0.0) -> void:
	var ficha: Dictionary = tipos[tipo]
	var prioridad: int = ficha.get("prioridad", BAJA)
	pedidos += 1
	if ficha.get("sangre", false) and not sangre:
		return
	# En emergencia la sangre sigue con su prioridad baja y los mismos topes.
	if prioridad < MINIMA[calidad] and not ficha.get("sangre", false):
		descartados += 1
		return
	if not _vista.has_point(donde):
		fuera += 1
		return
	var lado: float = ficha.get("agrupa", 0.0)
	var clave := []
	if lado > 0:
		clave = [tipo, escala, floori(donde.x / lado), floori(donde.y / lado)]
		if _agrupados.has(clave):
			_cola[_agrupados[clave]][4] += 1
			return
	var pedido := [prioridad, tipo, donde, hacia, 1, clave, escala, tarda]
	var sitio := _cola.size()
	_vistos += 1
	if sitio < TOPE_COLA:
		_cola.append(pedido)
	else:
		# Llena: cada uno tiene la misma suerte, para que no salgan solo los primeros en avisar.
		descartados += 1
		sitio = _azar.randi() % (TOPE_COLA if prioridad >= ALTA else _vistos)
		if sitio >= TOPE_COLA or _cola[sitio][0] > prioridad:
			return
		_agrupados.erase(_cola[sitio][5])
		_cola[sitio] = pedido
	if lado > 0:
		_agrupados[clave] = sitio


func _process(delta: float) -> void:
	_vigilar()
	_tiempo += delta
	_vista = (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(60)
	if vivas() == 0 and _cola.is_empty():
		suelo.hide()
		aire.hide()
		return
	for cuenta: Cuenta in [suelo.cuenta, aire.cuenta] + _grupos.values():
		cuenta.pasar(_tiempo)
	if not _cola.is_empty():
		_soltar()
	suelo.visible = suelo.cuenta.vivas > 0
	aire.visible = aire.cuenta.vivas > 0
	_pegamento.set_shader_parameter("ahora", _tiempo)


## Reparte el cupo del fotograma entre todos los pedidos: primero los importantes, y dentro de cada prioridad a partes
## iguales y en orden al azar. Asi una matanza se ve repartida por toda la batalla y no solo en una esquina.
func _soltar() -> void:
	var lista := _cola
	_cola = []
	_agrupados.clear()
	_vistos = 0
	# Lo que querria cada uno, y la suma por prioridad en el aire y en el suelo.
	var suma := [PackedFloat32Array([0, 0, 0, 0, 0, 0]), PackedFloat32Array([0, 0, 0, 0, 0, 0])]
	for p: Array in lista:
		var ficha: Dictionary = tipos[p[1]]
		var densidad: float = SANGRE[calidad] if ficha.get("sangre", false) else DENSIDAD[calidad]
		var quiere := _cantidad(ficha) * densidad * minf(sqrt(p[4]), GRUPO_MAYOR)
		suma[int(ficha.get("suelo", false))][p[0]] += quiere
		p.append(quiere)
		p.append(p[0] + _azar.randf())
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[9] > b[9])
	var quedan := [POR_FOTOGRAMA, POR_FOTOGRAMA_SUELO]
	var tanda := [-1, -1]
	var partes := [1.0, 1.0]
	for p: Array in lista:
		var ficha: Dictionary = tipos[p[1]]
		var capa := int(ficha.get("suelo", false))
		if tanda[capa] != p[0]:
			tanda[capa] = p[0]
			partes[capa] = minf(1.0, quedan[capa] / maxf(suma[capa][p[0]], 1.0))
		var grupo: Cuenta = _grupos.get(ficha.get("grupo", ""))
		if quedan[capa] <= 0 or grupo and grupo.vivas >= TOPE_GRUPO[ficha.grupo]:
			descartados += 1
			continue
		# Media particula es una de cada dos veces. Lo importante siempre deja al menos una.
		var cuantas: float = p[8] * partes[capa]
		var n := floori(cuantas) + int(_azar.randf() < fposmod(cuantas, 1.0))
		var minimo: bool = p[0] >= ALTA or ficha.get("sangre", false)
		n = mini(maxi(n, int(minimo)), quedan[capa])
		var puestas := _emitir(ficha, p, n)
		if puestas == 0:
			descartados += 1
			continue
		quedan[capa] -= puestas
		if grupo:
			grupo.apuntar(_tiempo + minf(p[7] + _duracion(ficha), Cuenta.VIDA_MAXIMA))


## Las piezas de un efecto. Uno sencillo es su propia pieza.
static func _partes(ficha: Dictionary) -> Array:
	return ficha.get("partes", [ficha])


static func _cantidad(ficha: Dictionary) -> float:
	var total := 0.0
	for parte: Dictionary in _partes(ficha):
		total += parte.get("cantidad", 4)
	return total


static func _duracion(ficha: Dictionary) -> float:
	var mayor := 0.0
	for parte: Dictionary in _partes(ficha):
		mayor = maxf(mayor, parte.get("dura", [0.2, 0.4])[1])
	return minf(mayor, Cuenta.VIDA_MAXIMA)


## Reparte n particulas entre las piezas: primero la principal y lo que queda, en proporcion, entre las demas.
func _emitir(ficha: Dictionary, p: Array, n: int) -> int:
	var capa := suelo if ficha.get("suelo", false) else aire
	var puestas := 0
	var resto := _cantidad(ficha)
	for parte: Dictionary in _partes(ficha):
		var suya: float = parte.get("cantidad", 4)
		var quedan := n - puestas
		var cuantas := quedan
		if resto > suya:
			var justa := suya if puestas == 0 else quedan * suya / resto
			cuantas = mini(floori(justa) + int(_azar.randf() < fposmod(justa, 1.0)), quedan)
		resto -= suya
		var salen := _emitir_parte(capa, parte, p, cuantas, ficha.get("recorre", false))
		puestas += salen
		if salen < cuantas:
			break
	emitidas += puestas
	return puestas


func _emitir_parte(capa: Capa, parte: Dictionary, p: Array, n: int, recorre: bool) -> int:
	var prioridad: int = p[0]
	var dura: Array = parte.get("dura", [0.2, 0.4])
	var tamano: Array = parte.get("tamano", [2, 1])
	var deprisa: Array = parte.get("velocidad", [20, 60])
	var abanico: float = parte.get("abanico", TAU) if p[3] != Vector2.ZERO else TAU
	var colores: Array = parte.get("colores", [Color.WHITE])
	var dibujos: Array = parte.get("dibujos", [0])
	# En un solo numero: la casilla, los fotogramas y si apunta. Lo separa el shader.
	var como: int = parte.get("fotogramas", 1) * 64 + (512 if parte.get("apunta", false) else 0)
	# Uno el doble de grande no salta el doble de lejos ni sale el doble de alto.
	var escala: float = p[6]
	var lejos := sqrt(escala)
	var alto := Vector2(0, parte.get("alto", 0.0) * lejos)
	var donde: Vector2 = _visto.call(p[2]) - alto
	var nace: float = _tiempo + p[7]
	var angulo: float = p[3].angle()
	for k in n:
		if not capa.recicla and prioridad < MUY_ALTA and capa.cuenta.vivas >= capa.tope * CUPO[prioridad]:
			return k
		var i := capa.hueco(prioridad)
		if i < 0:
			return k
		var rumbo := Vector2.from_angle(angulo + _azar.randf_range(-0.5, 0.5) * abanico)
		if recorre:
			# Cada una nace cuando el proyectil pasa por su sitio: hasta entonces no se dibuja.
			var t := (k + _azar.randf()) / n
			donde = _visto.call(p[2] + p[3] * t) - alto
			nace = _tiempo + p[7] * t
		capa.poner(i, nace, _azar.randf_range(dura[0], dura[1]), prioridad, donde,
			rumbo * _azar.randf_range(deprisa[0], deprisa[1]) * lejos, colores[_azar.randi() % colores.size()],
			Color(como + dibujos[_azar.randi() % dibujos.size()], tamano[0] * escala, tamano[1] * escala, parte.get("gravedad", 0.0)))
	return n


# ---- Calidad automatica ----

func _vigilar() -> void:
	var ahora := Time.get_ticks_usec()
	var ms := (ahora - _antes) / 1000.0
	_antes = ahora
	# Una pausa o una carga no cuentan como ir lento, ni el primer segundo.
	if ms < 1000 and _tiempo > 1:
		medir(ms)


## Un fotograma de tantos milisegundos. Aparte, para poder probarlo.
func medir(ms: float) -> void:
	calidad = mini(calidad, calidad_maxima)
	if not automatica:
		calidad = calidad_maxima
		return
	var s := ms / 1000.0
	# Un tiron suelto cuenta poco: solo importa si va lento un rato.
	ms = minf(ms, _objetivo * 3)
	_media = lerpf(_media, ms, 1.0 - exp(-s / 0.3)) if _media > 0 else ms
	_mal = _mal + s if _media > _objetivo * LENTO else 0.0
	_bien = _bien + s if _media < _objetivo * FLUIDO else 0.0
	if _mal > ESPERA_BAJAR and calidad > EMERGENCIA:
		calidad -= 1
		_mal = 0.0
		_espera_subir = minf(_espera_subir * 2, ESPERA_MAXIMA)
	elif _bien > _espera_subir:
		_bien = 0.0
		if calidad < calidad_maxima:
			calidad += 1
		else:
			_espera_subir = ESPERA_SUBIR
