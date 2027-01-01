class_name Efectos
extends Node2D
## El unico sitio que dibuja los efectos de la pelea: golpes, polvo, sangre, estelas... Son solo dibujo.
## Las unidades avisan de lo que pasa con Efectos.avisar() y siguen a lo suyo. Si no hay gestor, no caben mas o la
## calidad es baja, no se ve y ya esta: el dano, los disparos y las muertes no dependen de esto.
##
## Todo va en dos capas, suelo y aire, con sitio fijo que se reutiliza. Las particulas no son nodos: las mueve efectos.gdshader.
## Cada tipo de efecto nuevo hay que aprobarlo y medirlo antes: ver docs/efectos-visuales.md.

const Fichas := preload("res://juego/efectos_fichas.gd")
enum {MUY_BAJA, BAJA, MEDIA, ALTA, MUY_ALTA, CRITICA}      # las mismas que en efectos_fichas.gd
enum {EMERGENCIA, BAJO, MEDIO, ALTO, ULTRA}

## Lo que se usa de verdad: esta en efectos_fichas.gd. Las pruebas ponen aqui efectos inventados.
static var tipos := Fichas.fichas()
static var eventos := Fichas.avisos()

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
		# Las manchas que ya hay se van al momento. Lo demas del suelo se queda.
		if not sangre and is_instance_valid(actual):
			actual.suelo.quitar_sangre()
enum {QUIETO, REDUCIDO, NORMAL}
## La vibracion de la camara y los destellos: tambien se elige en Ajustes.
static var sacudidas := NORMAL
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
	var _sangre := PackedByteArray()
	var _siguiente := 0

	func preparar(cuantas: int, pisa_viejas: bool, material_comun: Material) -> Capa:
		tope = cuantas
		recicla = pisa_viejas
		material = material_comun
		texture = HOJA
		_caduca.resize(tope)
		_prioridad.resize(tope)
		_sangre.resize(tope)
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

	func quitar_sangre() -> void:
		for i in tope:
			if _sangre[i] and not cuenta.pasada(_caduca[i]):
				cuenta.borrar(_caduca[i])
				_caduca[i] = 0
				multimesh.set_instance_transform_2d(i, Transform2D(Vector2(-1, 0.001), Vector2.ZERO, Vector2.ZERO))
		visible = cuenta.vivas > 0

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
	func poner(i: int, ahora: float, dura: float, prioridad: int, donde: Vector2, velocidad: Vector2, color: Color, datos: Color, es_sangre := false) -> void:
		dura = minf(dura, Cuenta.VIDA_MAXIMA)
		_sangre[i] = int(es_sangre)
		_caduca[i] = ahora + dura
		_prioridad[i] = prioridad
		cuenta.apuntar(_caduca[i])
		multimesh.set_instance_transform_2d(i, Transform2D(Vector2(ahora, dura), velocidad, donde))
		multimesh.set_instance_color(i, color)
		multimesh.set_instance_custom_data(i, datos)


## Lo llaman las unidades. Sin gestor o sin efectos para eso, no hace nada.
## hacia es la direccion del golpe; en un disparo, el camino entero. tarda son los segundos hasta que llega. escala agranda los de un jefe.
## altos: lo que va por encima del mapa lo que se dispara, al salir y al llegar.
static func avisar(que: String, quien: String, donde: Vector2, hacia := Vector2.ZERO, escala := 1.0, tarda := 0.0, altos := Vector2.ZERO) -> void:
	if actual == null or not eventos.has(que):
		return
	var suyos: Dictionary = eventos[que]
	for tipo: String in suyos.get(quien, suyos.get("todos", [])):
		actual.pedir(tipo, donde, hacia, escala, tarda, altos)


## Vibra la camara: solo para explosiones y jefes. cual: una linea de TEMBLOR, en efectos_fichas.gd. Si no se ve, no vibra.
static func temblar(cual: String, donde: Vector2) -> void:
	if actual == null or sacudidas == QUIETO or not actual._vista.has_point(donde):
		return
	var camara: Node = actual.get_parent().get_node_or_null("Camara")
	if camara and camara.has_method("temblar"):
		var t: Array = Fichas.TEMBLOR[cual]
		camara.temblar(t[0] * (0.5 if sacudidas == REDUCIDO else 1.0), t[1])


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
func pedir(tipo: String, donde: Vector2, hacia := Vector2.ZERO, escala := 1.0, tarda := 0.0, altos := Vector2.ZERO) -> void:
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
	var pedido := [prioridad, tipo, donde, hacia, 1, clave, escala, tarda, altos]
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
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[10] > b[10])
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
		var cuantas: float = p[9] * partes[capa]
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
		mayor = maxf(mayor, parte.get("dura", [0.2, 0.4])[1] + parte.get("retardo", [0.0, 0.0])[1])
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
		var salen := _emitir_parte(capa, parte, p, cuantas, ficha.get("recorre", false), ficha.get("sangre", false), ficha.get("arco", 0.0))
		puestas += salen
		if salen < cuantas:
			break
	emitidas += puestas
	return puestas


func _emitir_parte(capa: Capa, parte: Dictionary, p: Array, n: int, recorre: bool, es_sangre: bool, arco: float) -> int:
	var prioridad: int = p[0]
	var dura: Array = parte.get("dura", [0.2, 0.4])
	var tamano: Array = parte.get("tamano", [2, 1])
	var deprisa: Array = parte.get("velocidad", [20, 60])
	var abanico: float = parte.get("abanico", TAU) if p[3] != Vector2.ZERO else TAU
	var colores: Array = parte.get("colores", [Color.WHITE])
	var dibujos: Array = parte.get("dibujos", [0])
	# En un solo numero: la casilla, los fotogramas y si apunta. Lo separa el shader.
	var como: int = parte.get("fotogramas", 1) * 128 + (1024 if parte.get("apunta", false) else 0)
	# Uno el doble de grande no salta el doble de lejos ni sale el doble de alto.
	var escala: float = p[6]
	var lejos := sqrt(escala)
	var corrido: Vector2 = parte.get("sitio", Vector2.ZERO)
	var alto := Vector2(0, parte.get("alto", 0.0) * lejos) - corrido
	var donde: Vector2 = _visto.call(p[2]) - alto
	var nace: float = _tiempo + p[7]
	if p[8] != Vector2.ZERO and not recorre:
		# Lo que salta en la boca de quien dispara: a su altura y nada mas soltarlo.
		donde = p[2] - Vector2(0, p[8].x)
		nace = _tiempo
	var angulo: float = p[3].angle()
	var aplasta := Vector2(1.0, parte.get("aplasta", 1.0))
	var desde: float = parte.get("desde", 0.0) * lejos
	var reparte: float = parte.get("reparte", 0.0) * escala
	var retardo: Array = parte.get("retardo", [0.0, 0.0])
	var anillo: bool = parte.get("anillo", false)
	var giro := _azar.randf() * TAU if anillo else 0.0
	for k in n:
		if not capa.recicla and prioridad < MUY_ALTA and capa.cuenta.vivas >= capa.tope * CUPO[prioridad]:
			return k
		var i := capa.hueco(prioridad)
		if i < 0:
			return k
		var rumbo := Vector2.from_angle(giro + TAU * k / n if anillo else angulo + _azar.randf_range(-0.5, 0.5) * abanico) * aplasta
		if recorre:
			# Cada una nace cuando el proyectil pasa por su sitio: hasta entonces no se dibuja.
			var t := (k + _azar.randf()) / n
			# El camino ya sabe a que altura va. Si no, a ras de suelo.
			donde = p[2] + p[3] * t - Vector2(0, lerpf(p[8].x, p[8].y, t)) if p[8] != Vector2.ZERO else _visto.call(p[2] + p[3] * t) - alto
			if arco != 0.0:
				# Misma parabola que el proyectil, hasta que el hilo se desprende.
				donde.y -= p[3].length() * arco * 4.0 * t * (1.0 - t)
			nace = _tiempo + p[7] * t
		var sale := donde + rumbo * desde
		if reparte > 0:
			sale += Vector2(_azar.randf_range(-reparte, reparte), _azar.randf_range(-reparte, reparte)) * aplasta
		capa.poner(i, nace + _azar.randf_range(retardo[0], retardo[1]), _azar.randf_range(dura[0], dura[1]), prioridad, sale,
			rumbo * _azar.randf_range(deprisa[0], deprisa[1]) * lejos, colores[_azar.randi() % colores.size()],
			Color(como + dibujos[_azar.randi() % dibujos.size()], tamano[0] * escala, tamano[1] * escala, parte.get("gravedad", 0.0)), es_sangre)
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
