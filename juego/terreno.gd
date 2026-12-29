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


func _init(imagen: Image) -> void:
	_paso = imagen
	_reja.region = Rect2i(Vector2i.ZERO, _paso.get_size() * PASO / CASILLA)
	_reja.cell_size = Vector2(CASILLA, CASILLA)
	_reja.offset = _reja.cell_size / 2
	_reja.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_reja.update()
	for y in _reja.region.size.y:
		for x in _reja.region.size.x:
			# La casilla y una franja alrededor.
			for k in 25:
				if not se_pisa(Vector2(x * CASILLA + (k % 5 - 1) * PASO + 2, y * CASILLA + (k / 5 - 1) * PASO + 2)):
					_reja.set_point_solid(Vector2i(x, y))
					break


## Fuera del mapa se puede andar: por ahi llegan los enemigos.
func se_pisa(p: Vector2) -> bool:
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
	if destino == Vector2.INF or _despejado(quien.position, destino, HOLGURA):
		return destino
	if quien.position.distance_to(destino) < CERCA and _despejado(quien.position, destino):
		return destino
	var puntos: PackedVector2Array = _camino(quien, destino)[2]
	for i in range(puntos.size() - 1, 0, -1):
		if _despejado(quien.position, puntos[i], HOLGURA):
			return puntos[i]
	if puntos.is_empty():
		return destino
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
	return not _reja.is_point_solid(a) and not _reja.is_point_solid(b) and not _reja.get_id_path(a, b).is_empty()


func _camino(quien: Node2D, destino: Vector2) -> Array:
	var clave := quien.get_instance_id()
	var ahora := Engine.get_physics_frames()
	var antes: Array = _caminos.get(clave, [])
	if antes and ahora - antes[0] < REPASO and destino.distance_to(antes[1]) < CASILLA * 2:
		return antes
	if _caminos.size() > 300:
		_caminos.clear()
	var puntos := _reja.get_point_path(_casilla(quien.position), _casilla(destino), true)
	var largo := 0.0
	for i in range(1, puntos.size()):
		largo += puntos[i - 1].distance_to(puntos[i])
	_caminos[clave] = [ahora, destino, puntos, largo]
	return _caminos[clave]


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
