class_name Relato
## Lo que va pasando en la partida, para contarlo al final en la pared de la cueva (mural.gd).
## Solo apunta: nada de la pelea depende de esto.

## Una por oleada jugada: {ronda, raptores, pterodactilos, gallimimus, anquilosaurios, paquicefalosaurios, triceratops, caminos, jefe, tribu, heroes, bajas, superada, en_curso}
static var oleadas: Array[Dictionary] = []
## Quien -> dano hecho en toda la partida. Las tropas van por su tipo y los heroes, por su nombre.
static var dano := {}
## Camino -> dano que han hecho a la hoguera los que venian por el, solo en la ultima oleada.
static var caminos := {}
## Lo que se sabe al perder: ver prueba.gd.
static var final := {}
static var _al_empezar := 0


static func borrar() -> void:
	oleadas = []
	dano = {}
	caminos = {}
	final = {}


## junta: se ha adelantado y se pelea a la vez que la anterior.
static func empezar_oleada(datos: Dictionary, junta := false) -> void:
	# Si una oleada se repite desde el panel de desarrollo, vale la ultima vez.
	oleadas = oleadas.filter(func(o: Dictionary) -> bool: return o.ronda != datos.ronda)
	datos.en_curso = true
	oleadas.append(datos)
	if junta:
		return
	caminos = {}
	_al_empezar = total()


static func acabar_oleada(superada: bool, bajas: int) -> void:
	for o in oleadas:
		if o.en_curso:
			o.superada = superada
			o.en_curso = false
	if not oleadas.is_empty():
		oleadas[-1].bajas = bajas


static func pego(quien: String, cuanto: int) -> void:
	dano[quien] = dano.get(quien, 0) + cuanto


static func hirio_hoguera(camino: int, cuanto: float) -> void:
	caminos[camino] = caminos.get(camino, 0.0) + cuanto


static func total() -> int:
	var suma := 0
	for quien in dano:
		suma += dano[quien]
	return suma


## Lo que se ha hecho en la oleada en curso.
static func en_esta() -> int:
	return total() - _al_empezar


## Quien mas dano ha hecho, o "" si nadie ha llegado a pegar.
static func mejor() -> String:
	var quien := ""
	for otro: String in dano:
		if quien.is_empty() or dano[otro] > dano[quien]:
			quien = otro
	return quien


## Por donde entraron los que mas dano hicieron a la hoguera, o -1 si nadie llego.
static func brecha() -> int:
	var peor := -1
	for camino: int in caminos:
		if camino >= 0 and (peor < 0 or caminos[camino] > caminos[peor]):
			peor = camino
	return peor
