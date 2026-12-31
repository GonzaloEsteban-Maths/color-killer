class_name Movimiento
extends RefCounted
## Como anda una unidad entre las demas sin temblar. La unidad decide a donde quiere ir; aqui se decide cuanto avanza.
## Hay tres cosas que no se mezclan: lo que quiere andar, el empujoncito de las companeras y el arreglo de los solapes.
## Solo la primera cambia hacia donde mira.
## Cada unidad ocupa un circulo que no gira con el dibujo: por eso girar nunca la mete dentro de otra.

# --- Numeros para ajustar. "Parte" es respecto a la velocidad maxima de cada unidad. ---
## Direcciones del dibujo y lo que hay que pasarse del limite entre dos para cambiar: 22,5 + 10 = 32,5 grados.
const DIRECCIONES := 8
const SECTOR := TAU / DIRECCIONES
const HISTERESIS := deg_to_rad(10.0)
## Segundos que aguanta el dibujo en una direccion, como minimo.
const PAUSA_GIRO := 0.12
## Lo que gira por segundo: un octavo de vuelta en cada PAUSA_GIRO.
const VELOCIDAD_GIRO := deg_to_rad(360.0)
## Atascada: por debajo de esta parte durante este tiempo. Vuelve a andar al pasar de la otra.
const PARTE_ATASCO := 0.15
const TIEMPO_ATASCO := 0.2
const PARTE_LIBRE := 0.25
## Empujoncito maximo entre companeras, y por debajo de cuanto no se mueve nada.
const PARTE_SEPARACION := 0.35
const ZONA_MUERTA := 0.05
## Parte del radio que nadie puede pisar. Entre esto y el radio entero solo hay empujoncitos.
const NUCLEO := 0.75
## Lo mas deprisa que se deshace un solape (pixeles por segundo) y el que se deja estar (pixeles).
const VELOCIDAD_ARREGLO := 60.0
const SOLAPE_TOLERADO := 0.5
## Parte del radio que ocupa entre las suyas quien pasa por el hueco de una muralla.
const APRETADA := 0.3
## Cuantas velocidades maximas gana o pierde por segundo un dinosaurio. La de la tribu esta en mando.gd.
const ACELERACION := 6.0
## Una unidad quieta o peleando cuesta mas de mover.
const PESO_QUIETA := 4.0
## Segundos que rodea por el mismo lado, y lo que espera atascada antes de probar por el otro. La espera se va doblando.
const TIEMPO_RODEO := 0.6
## Tapada este tiempo, pide paso: las que estan en su puesto sin pelear se hacen a un lado.
const PIDE_PASO := 0.5
## Y si aun asi no pasa, deja de rodear y se abre camino recto entre ellas.
const ABRE_PASO := 1.5
## Segundos que busca hueco alrededor de una pelea llena antes de esperar turno.
const BUSCA_HUECO := 6.0
const REINTENTO := 1.2
const ESPERA_ATASCO := 1.0
const ESPERA_MAXIMA := 4.0
## Segundos que tarda en notarse un cambio de rumbo al mirar.
const SUAVIDAD_MIRADA := 0.2
## Lado de las casillas donde se apunta quien esta cerca de quien.
const LADO := 32.0

var velocidad := Vector2.ZERO
## No quiere ir a ningun sitio, o espera a que le dejen hueco.
var quieta := true
var atascada := false
## Hacia donde mirar. No cuenta los empujones.
var mirada := Vector2.ZERO
## Quien le corta el paso, y desde hace cuantos segundos.
var delante: Unidad
var tapada := 0.0
## Pelea con alguien. Quien pelea no se aparta.
var peleando := false
## Hacia donde quiere ir ahora. Cero es que no va a ningun sitio.
var hacia := Vector2.ZERO
## Copia de los datos de la unidad, para no buscarla cada vez.
var radio := 0.0

var _u: Unidad
var _real := Vector2.ZERO
var _lenta := 0.0
var _lado := 0.0
var _rodeo := 0.0
var _espera := 0.0
var _turno := ESPERA_ATASCO
## Se esta apartando para que pase una companera.
var cediendo := false
## Segundos que lleva buscando hueco donde no lo hay.
var _llena := 0.0

## Las unidades de este instante, repartidas por casillas. Se apunta una vez y sirve para todas.
static var _instante := -1
static var _todas: Array[Unidad] = []
static var _primera := {}
static var _siguiente := PackedInt32Array()
static var _radio_mayor := [0.0, 0.0]
## Las companeras cercanas a la unidad que se mueve ahora. Se reutiliza para no gastar memoria.
static var _cerca: Array[Unidad] = []


func _init(de: Unidad) -> void:
	_u = de


## Un paso. rumbo: hacia donde quiere ir; de largo 1 es a toda velocidad y cero es quedarse.
## rival: donde esta aquel con quien pelea, para que las companeras no la aparten de el.
func avanzar(rumbo: Vector2, delta: float, rival := Vector2.INF) -> void:
	var maxima: float = _u.datos.velocidad * Unidad.CASILLA * _u.prisa
	if _u.corriendo:
		maxima = _u.datos.get("carrera", 134.0) if _u.selva else maxima * 3.0
	velocidad = velocidad.limit_length(maxima)
	_buscar_cerca()
	hacia = rumbo.normalized()
	peleando = rival != Vector2.INF
	var cede := rumbo == Vector2.ZERO and not peleando
	cediendo = false
	var libre := maxima * rumbo.length()
	var empuje := Vector2.ZERO
	delante = null
	quieta = rumbo == Vector2.ZERO or atascada and _espera > 0
	for otra in _cerca:
		var suya := otra.mov
		var hueco := radio + suya.radio
		var resto := otra.position - _u.position
		var distancia := resto.length()
		if distancia >= hueco:
			continue
		var apretada := clampf((hueco - distancia) / (hueco * (1.0 - NUCLEO)), 0.0, 1.0)
		# Las quietas solo se apartan de otras quietas: que alguien pase rozando no las mueve.
		if not quieta or suya.quieta and suya.hacia == Vector2.ZERO:
			empuje -= _direccion(otra, resto, distancia) * apretada
		elif cede and suya.tapada > PIDE_PASO:
			cediendo = true
			var costado := suya.hacia.orthogonal()
			empuje += costado * (1.0 if costado.dot(resto) <= 0 else -1.0)
		if hacia == Vector2.ZERO or resto.dot(hacia) <= 0 or absf(resto.cross(hacia)) > hueco * NUCLEO * 0.8:
			continue
		# En cola: se acerca mas despacio, hasta ir al paso de la de delante en vez de empujarla.
		var permitida := lerpf(maxima, maxf(0.0, suya.velocidad.dot(hacia)), apretada)
		if permitida < libre:
			libre = permitida
			delante = otra
	# Un hueco de un instante no cuenta como haber pasado.
	tapada = tapada + delta if delante else maxf(0.0, tapada - delta * 2.0)
	_llena = _llena + delta if delante and (delante.mov.peleando or delante.mov.atascada) else maxf(0.0, _llena - delta)
	var querida := _querer(libre, maxima, delta)
	var separacion := empuje.limit_length(1.0) * maxima * PARTE_SEPARACION
	if peleando:
		var fuera := rival.direction_to(_u.position)
		separacion -= fuera * maxf(0.0, separacion.dot(fuera))
	if separacion.length() < maxima * ZONA_MUERTA:
		separacion = Vector2.ZERO
	velocidad = velocidad.move_toward((querida + separacion).limit_length(maxima), maxima * (Mando.ACELERACION if _u.datos.aliado else ACELERACION) * delta)
	var antes := _u.position
	_u._andar(velocidad * delta)
	_deshacer_solapes(delta)
	_medir((_u.position - antes) / delta, rumbo, maxima, delta)
	if hacia != Vector2.ZERO and not atascada:
		mirada = mirada.lerp(hacia, 1.0 - exp(-delta / SUAVIDAD_MIRADA))


## Una orden distinta se obedece al momento, aunque estuviera atascada.
func orden_nueva(rumbo: Vector2) -> void:
	atascada = false
	_lenta = 0.0
	_espera = 0.0
	_turno = ESPERA_ATASCO
	_rodeo = 0.0
	_llena = 0.0
	mirada = rumbo
	# La tribu conserva el paso que llevaba: si no, cada clic la frenaria en seco.
	if _u.datos.aliado:
		velocidad = rumbo.normalized() * velocidad.length()


func parar() -> void:
	velocidad = Vector2.ZERO
	_real = Vector2.ZERO
	hacia = Vector2.ZERO
	tapada = 0.0
	quieta = true


## Lo que quiere andar: recto si puede, y rodeando a quien este parado delante.
func _querer(libre: float, maxima: float, delta: float) -> Vector2:
	_rodeo -= delta
	if hacia == Vector2.ZERO:
		return Vector2.ZERO
	if atascada and _espera > 0:
		_espera -= delta
		if _espera <= 0:
			# Le toca probar otra vez, por el otro lado.
			_lado = -_lado
			_rodeo = TIEMPO_RODEO
			_lenta = -TIEMPO_RODEO
		return hacia * (libre if libre > maxima * PARTE_LIBRE else 0.0)
	if not delante or delante.mov.velocidad.dot(hacia) > maxima * PARTE_LIBRE:
		return hacia * libre
	if tapada > ABRE_PASO and delante.mov.cediendo:
		return hacia * maxima * 0.5
	if _llena > BUSCA_HUECO:
		# No cabe nadie mas: espera quieta y vuelve a probar un momento mas tarde.
		_llena = BUSCA_HUECO - REINTENTO
		atascada = true
		_esperar()
		return Vector2.ZERO
	var costado := hacia.orthogonal()
	if _rodeo <= 0 or _lado == 0:
		# Por donde menos estorbe. De frente, todas por el mismo costado: asi dos que se cruzan no eligen el mismo hueco.
		var desvio := costado.dot(delante.position - _u.position)
		_lado = 1.0 if absf(desvio) < 2.0 else -signf(desvio)
	# Mientras siga tapada no cambia de lado: si no, iria y vendria entre dos.
	_rodeo = TIEMPO_RODEO
	return hacia * libre + costado * _lado * (maxima - libre) * 0.8


## Dos nucleos no se pisan. Cada una pone su parte segun lo que pesa, y poco a poco para que no haya saltos.
func _deshacer_solapes(delta: float) -> void:
	var arreglo := Vector2.ZERO
	for otra in _cerca:
		var nucleo := (radio + otra.mov.radio) * NUCLEO
		var resto := otra.position - _u.position
		var distancia := resto.length()
		if distancia < nucleo - SOLAPE_TOLERADO:
			arreglo -= _direccion(otra, resto, distancia) * (nucleo - distancia) * _parte(otra)
	if arreglo != Vector2.ZERO:
		_u._andar((arreglo * 0.5).limit_length(VELOCIDAD_ARREGLO * delta))


func _parte(otra: Unidad) -> float:
	if otra is Edificio or otra.hielo > 0 or not otra.activa:
		return 1.0
	var suyo := otra.mov._peso(cediendo)
	return suyo / (suyo + _peso(otra.mov.cediendo))


## Quien se abre paso pesa mas, pero solo contra quien se lo esta dejando.
func _peso(me_ceden: bool) -> float:
	var firme := tapada > ABRE_PASO and me_ceden if not quieta else not cediendo
	return radio * radio * (PESO_QUIETA if firme else 1.0)


## Si estan justo en el mismo punto, cada una tira para un lado.
func _direccion(otra: Unidad, resto: Vector2, distancia: float) -> Vector2:
	if distancia > 0.01:
		return resto / distancia
	return Vector2.RIGHT if _u.get_instance_id() < otra.get_instance_id() else Vector2.LEFT


## Se mide lo que ha avanzado de verdad. Un vaiven en el sitio cuenta como no moverse.
func _medir(paso: Vector2, rumbo: Vector2, maxima: float, delta: float) -> void:
	_real = _real.lerp(paso, 1.0 - exp(-delta / 0.1))
	if rumbo == Vector2.ZERO:
		atascada = false
		_lenta = 0.0
		_turno = ESPERA_ATASCO
		return
	var parte := _real.length() / maxima
	if atascada:
		if parte > PARTE_LIBRE:
			atascada = false
			_lenta = 0.0
		elif _espera <= 0:
			_lenta += delta
			if _lenta > TIEMPO_ATASCO:
				_esperar()
	elif parte < PARTE_ATASCO:
		_lenta += delta
		if _lenta > TIEMPO_ATASCO:
			atascada = true
			_esperar()
	else:
		_lenta = 0.0
		if parte > 0.8 and not delante:
			_turno = ESPERA_ATASCO


## Cada vez espera mas, y no todas lo mismo: asi no se mueven a la vez.
func _esperar() -> void:
	_espera = _turno * randf_range(0.8, 1.2)
	_turno = minf(_turno * 2.0, ESPERA_MAXIMA)
	quieta = true


func _buscar_cerca() -> void:
	if _instante != Engine.get_physics_frames():
		_repartir(_u.get_tree())
	_cerca.clear()
	var bando := int(_u.datos.aliado)
	radio = _bulto(_u)
	var sitio := _u.position
	var alcance: float = radio + _radio_mayor[bando] + 2.0
	var desde := Vector2i(((sitio - Vector2(alcance, alcance)) / LADO).floor())
	var hasta := Vector2i(((sitio + Vector2(alcance, alcance)) / LADO).floor())
	for y in range(desde.y, hasta.y + 1):
		for x in range(desde.x, hasta.x + 1):
			var i: int = _primera.get(_clave(x, y, bando), -1)
			while i >= 0:
				var otra := _todas[i]
				var tope := radio + otra.mov.radio + 2.0
				if sitio.distance_squared_to(otra.position) < tope * tope and otra != _u and otra.vida > 0 and otra.volador == _u.volador and (_u.volador or otra.en_meseta == _u.en_meseta):
					_cerca.append(otra)
				i = _siguiente[i]


static func _repartir(arbol: SceneTree) -> void:
	_instante = Engine.get_physics_frames()
	_todas.clear()
	_primera.clear()
	_siguiente.clear()
	for bando in 2:
		_radio_mayor[bando] = 0.0
		for u: Unidad in arbol.get_nodes_in_group("aliados" if bando else "enemigos"):
			# A las murallas no se las esquiva: el paso lo cierra terreno.gd, y por sus puertas hay que caber.
			if u.demora > 0 or u.tipo in ["muralla", "puerta"]:
				continue
			var clave := _clave(floori(u.position.x / LADO), floori(u.position.y / LADO), bando)
			_siguiente.append(_primera.get(clave, -1))
			_primera[clave] = _todas.size()
			_todas.append(u)
			u.mov.radio = _bulto(u)
			_radio_mayor[bando] = maxf(_radio_mayor[bando], u.mov.radio)


static func _bulto(u: Unidad) -> float:
	return u.datos.radio * (APRETADA if u.apretada else 1.0)


static func _clave(x: int, y: int, bando: int) -> int:
	return ((x + 32768) << 17 | (y + 32768)) << 1 | bando
