class_name Formaciones
## Como se reparte la tribu: por un lado las formaciones de un escuadron solo y por otro las de varios juntos.
## Los sitios se cuentan desde el centro del grupo, mirando a la derecha. Quien mas aguanta va siempre delante.

const NOMBRES := {"grupo": "Grupo", "linea": "Línea", "columna": "Columna", "cuna": "Cuña", "dispersa": "Dispersa", "muro": "Muro", "circulo": "Círculo"}
## Las de varios escuadrones. La primera es la de siempre que no se elija otra.
const VARIOS := ["muro", "cuna", "circulo", "columna"]
## Lo que se deja entre dos cuerpos.
const HOLGURA := 4.0

## En que fila va cada uno, de delante a detras. Los rapidos van a los lados.
enum {DELANTE, PEGA, LADOS, LANZA, CURA, TIRA}
const FILAS := {
	"guardian_hueso_1": DELANTE, "jinete_mamut_1": DELANTE, "gorak": DELANTE, "bruk": DELANTE,
	"guerrero_maza_1": PEGA,
	"jinete_raptor_1": LADOS, "ruk": LADOS, "lobo": LADOS,
	"lancero_1": LANZA, "zara": LANZA,
	"hechicero_1": CURA, "uma": CURA,      # curan de cerca: mas atras no llegarian a los heridos
	"arquero_1": TIRA,
}
## En el circulo, de dentro a fuera.
const HACIA_FUERA := [CURA, TIRA, LANZA, LADOS, PEGA, DELANTE]
## Lo ancho que puede ser un muro, segun cuantos sean.
const MURO_MINIMO := 90.0
const MURO_MAXIMO := 240.0
const JINETES_POR_LADO := 3


## Las que puede hacer un escuadron de tantas tropas. Sola no hace ninguna.
static func de_uno(cuantas: int) -> Array:
	if cuantas < 2:
		return []
	var lista := ["linea", "columna", "dispersa"]
	if cuantas > 2:
		lista.insert(2, "cuna")
	if cuantas > 3:
		lista.push_front("grupo")
	return lista


static func siguiente(lista: Array, actual: String, lado: int) -> String:
	return lista[posmod(maxi(lista.find(actual), 0) + lado, lista.size())]


static func fila_de(u: Unidad) -> int:
	return FILAS.get("lobo" if u.has_meta("invocado") else u.get_meta("id_heroe", u.tipo), PEGA)


## Los sitios de un escuadron solo.
static func solo(cual: String, cuantas: int, radio: float) -> Array[Vector2]:
	var paso := radio * 2 + HOLGURA
	var sitios: Array[Vector2] = []
	for j in cuantas:
		var lado := j - (cuantas - 1) * 0.5
		match cual:
			"grupo":
				var ancho := mini(3, cuantas - j / 3 * 3)
				sitios.append(Vector2(j % 3 - (ancho - 1) * 0.5, j / 3) * paso)
			"columna":
				sitios.append(Vector2(-j * paso, 0))
			"cuna":
				var atras := (j + 1) / 2
				sitios.append(Vector2(-atras, atras * (1 if j % 2 else -1)) * paso * 0.8)
			"dispersa":
				sitios.append(Vector2(-(j % 2) * 1.5, lado * 1.4) * paso)
			_:
				sitios.append(Vector2(0, lado * paso))
	return _centrar(sitios)


## Los sitios de varios escuadrones juntos, en el mismo orden en que se dan. filas: en cual va cada uno; radios: lo que ocupa.
static func juntos(cual: String, filas: Array, radios: Array) -> Array[Vector2]:
	var orden := range(filas.size())
	orden.sort_custom(func(a: int, b: int) -> bool:
		if filas[a] != filas[b]:
			return filas[a] < filas[b]
		return radios[a] > radios[b] if radios[a] != radios[b] else a < b)
	if cual == "circulo":
		return _circulo(orden, filas, radios)
	if cual == "columna":
		var parejas := []
		for i in orden.size():
			if i % 2 == 0:
				parejas.append([])
			parejas[-1].append(orden[i])
		return _en_filas(parejas, [], radios, 0)
	var lados := orden.filter(func(i: int) -> bool: return filas[i] == LADOS)
	var resto := orden.filter(func(i: int) -> bool: return filas[i] != LADOS)
	if resto.is_empty():
		resto = lados
		lados = []
	var tandas := []
	if cual == "cuna":
		while not resto.is_empty():
			var caben := tandas.size() + 1
			tandas.append(resto.slice(0, caben))
			resto = resto.slice(caben)
		return _en_filas(tandas, lados, radios, tandas.size() / 2)
	# El muro: cada fila de lo suyo, partida en varias si no cabe a lo ancho.
	var tope := clampf(50.0 * sqrt(filas.size()), MURO_MINIMO, MURO_MAXIMO)
	for fila in [DELANTE, PEGA, LADOS, LANZA, CURA, TIRA]:
		var suyos := resto.filter(func(i: int) -> bool: return filas[i] == fila)
		var partes := ceili(_ancho(suyos, radios) / tope)
		var desde := 0
		for k in partes:
			var hasta := ceili(suyos.size() * (k + 1) / float(partes))
			if hasta > desde:
				tandas.append(suyos.slice(desde, hasta))
			desde = hasta
	return _en_filas(tandas, lados, radios, 0)


static func _ancho(cuales: Array, radios: Array) -> float:
	var suma := 0.0
	for i: int in cuales:
		suma += radios[i] * 2 + HOLGURA
	return maxf(suma - HOLGURA, 0.0)


## Una fila detras de otra. Los de los lados van por fuera de la mas ancha, desde la fila que se diga hacia atras.
static func _en_filas(tandas: Array, lados: Array, radios: Array, junto_a: int) -> Array[Vector2]:
	var sitios: Array[Vector2] = []
	sitios.resize(radios.size())
	var x := 0.0
	var antes := 0.0
	var medio := 0.0
	var salida := 0.0
	for n in tandas.size():
		var tanda: Array = tandas[n]
		var grueso := 0.0
		for i: int in tanda:
			grueso = maxf(grueso, radios[i])
		if n > 0:
			x -= antes + grueso + HOLGURA
		antes = grueso
		if n == junto_a:
			salida = x
		var ancho := _ancho(tanda, radios)
		medio = maxf(medio, ancho / 2)
		var y := -ancho / 2
		for i: int in _grandes_al_centro(tanda, radios):
			sitios[i] = Vector2(x, y + radios[i])
			y += radios[i] * 2 + HOLGURA
	for k in lados.size():
		var i: int = lados[k]
		var hueco: float = radios[lados[0]] * 2 + HOLGURA
		var turno := k / 2
		var fuera := medio + hueco * (turno / JINETES_POR_LADO + 0.5) + HOLGURA / 2
		sitios[i] = Vector2(salida - turno % JINETES_POR_LADO * hueco, fuera * (1 if k % 2 else -1))
	return _centrar(sitios)


static func _grandes_al_centro(tanda: Array, radios: Array) -> Array:
	if tanda.all(func(i: int) -> bool: return radios[i] == radios[tanda[0]]):
		return tanda
	var fila := []
	for k in tanda.size():
		if k % 2:
			fila.push_front(tanda[k])
		else:
			fila.append(tanda[k])
	return fila


## Anillos: quien cura en el centro y quien mas aguanta por fuera, empezando por delante.
static func _circulo(orden: Array, filas: Array, radios: Array) -> Array[Vector2]:
	var sitios: Array[Vector2] = []
	sitios.resize(radios.size())
	var quedan := []
	for fila: int in HACIA_FUERA:
		var suyos := orden.filter(func(i: int) -> bool: return filas[i] == fila)
		suyos.reverse()      # los mas grandes, los ultimos: van por fuera y delante
		quedan.append_array(suyos)
	var borde := 0.0      # hasta donde llega lo ya colocado
	while not quedan.is_empty():
		var anillo := [quedan.pop_front()]
		var grueso: float = radios[anillo[0]]
		var lejos := borde + grueso + HOLGURA if borde > 0 else 0.0
		while lejos > 0 and not quedan.is_empty():
			var nuevo := maxf(grueso, radios[quedan[0]])
			var otro := borde + nuevo + HOLGURA
			if 2 * otro * sin(PI / (anillo.size() + 1)) < nuevo * 2 + HOLGURA - 0.01:
				break
			grueso = nuevo
			lejos = otro
			anillo.append(quedan.pop_front())
		anillo.reverse()      # delante, los mas duros
		for k in anillo.size():
			var vuelta := (k + 1) / 2 * (1 if k % 2 else -1) * TAU / anillo.size()
			sitios[anillo[k]] = Vector2.from_angle(vuelta) * lejos
		borde = lejos + grueso
	return _centrar(sitios)


static func _centrar(sitios: Array[Vector2]) -> Array[Vector2]:
	var medio := centro(sitios)
	for i in sitios.size():
		sitios[i] -= medio
	return sitios


static func centro(sitios: Array[Vector2]) -> Vector2:
	var suma := Vector2.ZERO
	for s in sitios:
		suma += s
	return suma / maxi(sitios.size(), 1)


## En combate cada uno coge, de los sitios que le valen, el que le pilla de frente: asi se cruzan menos.
## Devuelve los mismos sitios repartidos de otra forma. donde: por donde anda cada uno, visto desde el grupo.
static func sin_cruces(sitios: Array[Vector2], filas: Array, radios: Array, donde: Array[Vector2]) -> Array[Vector2]:
	var iguales := {}
	for i in sitios.size():
		var clave := [filas[i], radios[i]]
		if not iguales.has(clave):
			iguales[clave] = []
		iguales[clave].append(i)
	var salida := sitios.duplicate()
	for clave: Array in iguales:
		var quienes: Array = iguales[clave].duplicate()
		var huecos: Array = iguales[clave].duplicate()
		quienes.sort_custom(func(a: int, b: int) -> bool: return donde[a].y < donde[b].y)
		huecos.sort_custom(func(a: int, b: int) -> bool: return sitios[a].y < sitios[b].y)
		for k in quienes.size():
			salida[quienes[k]] = sitios[huecos[k]]
	return salida
