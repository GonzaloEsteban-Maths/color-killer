class_name Niveles
## Los niveles que se pueden jugar. Los caminos de cada uno los calcula disenos/mapas/generar_mapa.js.

const MAPAS := preload("res://juego/claros.gd").MAPAS
## "vida" multiplica la vida de todos los dinosaurios.
const LISTA := [
	{"nombre": "La selva", "dificultad": "Dificultad normal", "vida": 1.0, "mapa": MAPAS[0],
		"dibujo": preload("res://disenos/mapas/mapa_01_grande.png"), "pintura": preload("res://disenos/menu/nivel_1.png")},
	{"nombre": "El valle nevado", "dificultad": "Difícil", "vida": 1.4, "mapa": MAPAS[1],
		"dibujo": preload("res://disenos/mapas/mapa_02.png"), "pintura": preload("res://disenos/menu/nivel_2.png")},
	{"nombre": "El volcán", "dificultad": "Muy difícil", "vida": 1.9, "mapa": MAPAS[2],
		"dibujo": preload("res://disenos/mapas/mapa_03.png"), "pintura": preload("res://disenos/menu/nivel_3.png")},
]

static var elegido := 0
## El menu se abre directamente por la pared de los niveles.
static var eligiendo := false


static func actual() -> Dictionary:
	return LISTA[elegido]
