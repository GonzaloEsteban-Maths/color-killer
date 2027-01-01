class_name Terreno
## Zonas transitables de la selva y del valle. Las paredes no se cruzan.

## paso.png tiene un punto cada 4 unidades del mapa. El camino se busca por casillas de 12.
const PASO := 4
const CASILLA := 12
## Cada cuantas veces vuelve a buscar camino una tropa: 60 son un segundo.
const REPASO := 20
## Hueco que se deja con las paredes, para no engancharse en ellas.
const HOLGURA := 6.0
## Tan cerca del destino ya no hace falta dejar hueco.
const CERCA := 36.0

var _paso: Image
var _reja := AStarGrid2D.new()
## Ultimo camino de cada tropa: [cuando se busco, hacia donde iba, puntos, largo].
var _caminos := {}
## Verdadero para los dinosaurios: si las obras les cierran el paso, van a romperlas. La tribu no.
var rompe := false
## Lo que ha construido la tribu: punto de paso.png -> el edificio que lo tapa.
var _obras := {}
## El mapa sin obras, para saber cual hay que romper. Solo existe si se ha construido algo.
var _libre: AStarGrid2D
## A que zona pertenece cada casilla: entre dos zonas distintas no se puede pasar. Se rehace al cambiar las obras.
var _zonas := PackedInt32Array()
## Caminos ya buscados entre dos casillas: [puntos, largo, obra que corta]. Valen para todos hasta que cambien las obras.
var _tramos := {}
## Donde habia una obra que ya no esta, hasta que se construya otra al lado.
var _caidas: Array[Rect2] = []
## Sube cada vez que se pone o cae una obra: quien estaba rompiendo una mira si ya hay hueco.
var cambios := 0
## La obra que corta el ultimo camino que se ha pedido, o null.
var muro: Unidad


func _init(imagen: Image) -> void:
	_paso = imagen
	_reja.region = Rect2i(Vector2i.ZERO, _paso.get_size() * PASO / CASILLA)
	_reja.cell_size = Vector2(CASILLA, CASILLA)
	_reja.offset = _reja.cell_size / 2
	_reja.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_reja.update()
	for y in _reja.region.size.y:
		for x in _reja.region.size.x:
			if not _cabe(x, y):
				_reja.set_point_solid(Vector2i(x, y))
	_repartir_zonas()      # al abrir el mapa, para que no lo pague la primera orden


## La casilla y una franja alrededor. Junto a las obras hay dos huecos mas estrechos por los que tambien se pasa: el que
## deja un trozo al caer y el que queda entre dos trozos. La rendija entre una muralla y la roca sigue cerrada.
func _cabe(x: int, y: int) -> bool:
	var entero := true
	for k in 25:
		if se_pisa(Vector2(x * CASILLA + (k % 5 - 1) * PASO + 2, y * CASILLA + (k / 5 - 1) * PASO + 2)):
			continue
		if _obras.is_empty() or k % 5 in [1, 2, 3] and k / 5 in [1, 2, 3]:
			return false
		entero = false
	return entero or _franja_de_suelo(x, y, 1) and (_junto_a_caida(x, y) or _franja_de_suelo(x, y, 3))


## Si alrededor de la casilla no hay roca, sin contar las obras. ancho: cuantos puntos se miran a cada lado.
func _franja_de_suelo(x: int, y: int, ancho: int) -> bool:
	for j in range(-ancho, 3 + ancho):
		for i in range(-ancho, 3 + ancho):
			if not _es_suelo(Vector2(x * CASILLA + i * PASO + 2, y * CASILLA + j * PASO + 2)):
				return false
	return true


func _junto_a_caida(x: int, y: int) -> bool:
	var casilla := Rect2(x * CASILLA, y * CASILLA, CASILLA, CASILLA).grow(CASILLA)
	return _caidas.any(func(zona: Rect2) -> bool: return zona.intersects(casilla))


# ---- Obras ----

func tapar(zona: Rect2, obra: Unidad) -> void:
	if not _libre:
		_libre = AStarGrid2D.new()
		_libre.region = _reja.region
		_libre.cell_size = _reja.cell_size
		_libre.offset = _reja.offset
		_libre.diagonal_mode = _reja.diagonal_mode
		_libre.update()
		for y in _reja.region.size.y:
			for x in _reja.region.size.x:
				_libre.set_point_solid(Vector2i(x, y), _reja.is_point_solid(Vector2i(x, y)))
	_caidas = _caidas.filter(func(z: Rect2) -> bool: return not z.intersects(zona.grow(CASILLA)))
	_marcar(zona, obra)


func destapar(zona: Rect2) -> void:
	_caidas.append(zona)
	_marcar(zona, null)


func _marcar(zona: Rect2, obra: Unidad) -> void:
	for y in range(floori(zona.position.y / PASO), ceili(zona.end.y / PASO)):
		for x in range(floori(zona.position.x / PASO), ceili(zona.end.x / PASO)):
			if obra:
				_obras[Vector2i(x, y)] = obra
			else:
				_obras.erase(Vector2i(x, y))
	var cerca := Rect2i((zona.position / CASILLA).floor(), Vector2i.ONE).merge(Rect2i((zona.end / CASILLA).ceil(), Vector2i.ONE)).grow(1).intersection(_reja.region)
	for y in range(cerca.position.y, cerca.end.y):
		for x in range(cerca.position.x, cerca.end.x):
			_reja.set_point_solid(Vector2i(x, y), not _cabe(x, y))
	cambios += 1
	_zonas.clear()
	_caminos.clear()
	_tramos.clear()


func hay_obras() -> bool:
	return not _obras.is_empty()


## Si hay alguna obra a menos de unas 40 unidades.
func obra_cerca(p: Vector2) -> bool:
	for lejos: float in [20.0, 40.0]:
		for i in 8:
			if _obras.has(Vector2i(((p + Vector2.from_angle(i * PI / 4) * lejos) / PASO).floor())):
				return true
	return false


## Si una obra corta la linea entre dos puntos. Las paredes del mapa no cuentan.
func corta(desde: Vector2, hasta: Vector2) -> bool:
	var trozos := maxi(1, ceili(desde.distance_to(hasta) / 8.0))
	for i in trozos + 1:
		if _obras.has(Vector2i((desde.lerp(hasta, float(i) / trozos) / PASO).floor())):
			return true
	return false


## Si queda algun camino entre dos casillas.
func _unidas(a: Vector2i, b: Vector2i) -> bool:
	var ancho := _reja.region.size.x
	if _zonas.is_empty():
		_repartir_zonas()
	var zona := _zonas[a.y * ancho + a.x]
	return zona > 0 and zona == _zonas[b.y * ancho + b.x]


func _repartir_zonas() -> void:
	var mide := _reja.region.size
	_zonas.resize(mide.x * mide.y)
	_zonas.fill(0)
	var zona := 0
	for y in mide.y:
		for x in mide.x:
			if _zonas[y * mide.x + x] or _reja.is_point_solid(Vector2i(x, y)):
				continue
			zona += 1
			var faltan: Array[Vector2i] = [Vector2i(x, y)]
			_zonas[y * mide.x + x] = zona
			while not faltan.is_empty():
				var c: Vector2i = faltan.pop_back()
				for lado: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
					var q := c + lado
					if q.x < 0 or q.y < 0 or q.x >= mide.x or q.y >= mide.y or _zonas[q.y * mide.x + q.x] or _reja.is_point_solid(q):
						continue
					_zonas[q.y * mide.x + q.x] = zona
					faltan.append(q)


## Fuera del mapa se puede andar: por ahi llegan los enemigos.
func se_pisa(p: Vector2) -> bool:
	return _es_suelo(p) and not _obras.has(Vector2i((p / PASO).floor()))


## Lo mismo, sin contar lo que ha construido la tribu.
func _es_suelo(p: Vector2) -> bool:
	var c := Vector2i((p / PASO).floor())
	return not Rect2i(Vector2i.ZERO, _paso.get_size()).has_point(c) or _paso.get_pixelv(c).r > 0.5


## Una fila de la manada puede salirse del sendero al aparecer. Busca suelo libre antes de andar.
func ajustar_salida(p: Vector2) -> Vector2:
	if se_pisa(p):
		return p
	var origen := Vector2i((p / CASILLA).floor())
	for radio in maxi(_reja.region.size.x, _reja.region.size.y):
		var mejor := p
		var distancia := INF
		for y in range(-radio, radio + 1):
			var salto := 1 if absi(y) == radio else 2 * radio
			for x in range(-radio, radio + 1, salto):
				var celda := origen + Vector2i(x, y)
				if not _reja.region.has_point(celda) or _reja.is_point_solid(celda):
					continue
				var centro := _reja.get_point_position(celda)
				var d := centro.distance_squared_to(p)
				if d < distancia:
					mejor = centro
					distancia = d
		if distancia < INF:
			return mejor
	return p


## Hasta donde llega un paso. Al chocar con una pared, resbala a lo largo de ella.
func frenar(desde: Vector2, hasta: Vector2) -> Vector2:
	# Una carga larga tampoco puede saltarse una franja de pared.
	if desde.distance_squared_to(hasta) > PASO * PASO:
		var trozos := ceili(desde.distance_to(hasta) / PASO)
		var paso := (hasta - desde) / trozos
		for i in trozos:
			desde = _paso_corto(desde, desde + paso)
		return desde
	return _paso_corto(desde, hasta)


func _paso_corto(desde: Vector2, hasta: Vector2) -> Vector2:
	if _paso_libre(desde, hasta):
		return hasta
	for giro: float in [PI / 4, -PI / 4, PI / 2, -PI / 2]:
		var p := desde + (hasta - desde).rotated(giro) * 0.7
		if _paso_libre(desde, p):
			return p
	return desde


## Al cambiar de fila y columna a la vez, evita colarse entre dos esquinas de roca.
func _paso_libre(desde: Vector2, hasta: Vector2) -> bool:
	if not se_pisa(hasta):
		return false
	if floori(desde.x / PASO) == floori(hasta.x / PASO) or floori(desde.y / PASO) == floori(hasta.y / PASO):
		return true
	return se_pisa(Vector2(desde.x, hasta.y)) or se_pisa(Vector2(hasta.x, desde.y))


## Hacia donde andar ahora para acabar en el destino.
func guiar(quien: Node2D, destino: Vector2) -> Vector2:
	muro = null
	if destino == Vector2.INF or _despejado(quien.position, destino, HOLGURA):
		return destino
	if quien.position.distance_to(destino) < CERCA and _despejado(quien.position, destino):
		return destino
	var camino := _camino(quien, destino)
	var puntos: PackedVector2Array = camino[2]
	if is_instance_valid(camino[4]):
		muro = camino[4]
	# Los rodeos pueden ser largos: basta con mirar el primer trozo. Mirarlos enteros costaba 25 ms por tropa.
	for i in range(mini(puntos.size() - 1, 25), 0, -1):
		if _despejado(quien.position, puntos[i], HOLGURA):
			return puntos[i]
	if puntos.is_empty():
		return destino
	# Pegado a una muralla nunca hay holgura: vale el punto mas lejano que se vea. Si no, los lentos volverian una y otra
	# vez al centro de su casilla.
	if hay_obras():
		for i in range(mini(puntos.size() - 1, 6), 0, -1):
			if _despejado(quien.position, puntos[i]):
				return puntos[i]
	# Pegado a una esquina no se ve ningun punto: primero, al centro de la casilla.
	return puntos[0] if puntos.size() == 1 or quien.position.distance_to(puntos[0]) > 2 else puntos[1]


## Lo que hay que andar de verdad hasta un sitio, con el rodeo por las rampas.
func rodeo(quien: Node2D, destino: Vector2) -> float:
	return quien.position.distance_to(destino) if _despejado(quien.position, destino) else _camino(quien, destino)[3]


func alcanzable(desde: Vector2, hasta: Vector2) -> bool:
	if not se_pisa(hasta):
		return false
	if _despejado(desde, hasta):
		return true
	var a := _casilla(desde)
	var b := _casilla(hasta)
	return not _reja.is_point_solid(a) and not _reja.is_point_solid(b) and _unidas(a, b)


func _camino(quien: Node2D, destino: Vector2) -> Array:
	var clave := quien.get_instance_id()
	var ahora := Engine.get_physics_frames()
	var antes: Array = _caminos.get(clave, [])
	if antes and ahora - antes[0] < REPASO and destino.distance_to(antes[1]) < CASILLA * 2:
		return antes
	if _caminos.size() > 300:
		_caminos.clear()
	var sale := _casilla(quien.position)
	var llega := _casilla(destino)
	var tramo := Vector4i(sale.x, sale.y, llega.x, llega.y)
	if not _tramos.has(tramo):
		if _tramos.size() > 3000:
			_tramos.clear()
		_tramos[tramo] = _buscar(sale, llega)
	var hecho: Array = _tramos[tramo]
	_caminos[clave] = [ahora, destino, hecho[0], hecho[1], hecho[2]]
	return _caminos[clave]


func _buscar(sale: Vector2i, llega: Vector2i) -> Array:
	var cerrado := hay_obras() and not _unidas(sale, llega)
	var puntos := (_libre if cerrado and rompe else _reja).get_point_path(sale, llega, true)
	var largo := 0.0
	for i in range(1, puntos.size()):
		largo += puntos[i - 1].distance_to(puntos[i])
	# A la tribu, un camino cerrado no le vale: si no, se quedaria pegada a su propia muralla.
	if cerrado and not rompe:
		largo = INF
	return [puntos, largo, _primer_muro(puntos) if cerrado and rompe else null]


## La primera obra que se cruza por el camino.
func _primer_muro(puntos: PackedVector2Array) -> Unidad:
	if puntos.is_empty():
		return null
	var desde := puntos[0]
	for p in puntos:
		for i in range(1, 5):
			var obra: Variant = _obras.get(Vector2i((desde.lerp(p, i / 4.0) / PASO).floor()))
			if obra:
				return obra
		desde = p
	return null


## La casilla libre mas cercana al punto.
func _casilla(p: Vector2) -> Vector2i:
	var tope := _reja.region.size - Vector2i.ONE
	var c := Vector2i((p / CASILLA).floor()).clamp(Vector2i.ZERO, tope)
	var mejor := c
	var distancia := INF
	for y in range(-3, 4):
		for x in range(-3, 4):
			var q := (c + Vector2i(x, y)).clamp(Vector2i.ZERO, tope)
			var d := p.distance_squared_to(_reja.get_point_position(q))
			if d < distancia and not _reja.is_point_solid(q) and _despejado(p, _reja.get_point_position(q)):
				mejor = q
				distancia = d
	return mejor


## Si se puede ir en linea recta. holgura: lo que tiene que quedar libre a cada lado.
func _despejado(desde: Vector2, hasta: Vector2, holgura := 0.0) -> bool:
	var trozos := ceili(desde.distance_to(hasta) / PASO)
	var lado := desde.direction_to(hasta).orthogonal() * holgura
	for i in range(1, trozos + 1):
		var p := desde.lerp(hasta, float(i) / trozos)
		if not se_pisa(p) or holgura > 0 and not (se_pisa(p + lado) and se_pisa(p - lado)):
			return false
	return true
