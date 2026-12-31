class_name FichasEfectos
## Todo lo que se puede ajustar de los efectos de la pelea esta aqui: que se ve, cuanto dura, cuantas particulas y con que fuerza.
## Es solo dibujo. Nada de esto cambia el dano, los tiempos ni el azar de la pelea. El motor que lo pinta es efectos.gd.

## Lo que falta antes se quita antes.
enum {MUY_BAJA, BAJA, MEDIA, ALTA, MUY_ALTA, CRITICA}

## Como responde el dibujo de quien recibe un golpe, segun su fuerza: 0 normal, 1 fuerte y 2 de jefe.
const GOLPE := {
	"destello": [0.05, 0.07, 0.09],      # segundos en color hueso. Con «reducidos», los normales no destellan
	"cada": [0.22, 0.45],                # segundos entre dos destellos del mismo, para que no parpadee; el segundo, los animales grandes
	"retroceso": [2.0, 5.0, 8.0],        # pixeles que se echa atras. Los animales grandes, la mitad
	"vuelve": 0.16,                      # segundos que tarda en volver a su sitio
	"pausa": [0.0, 0.05, 0.09],          # segundos que se congelan los dos dibujos. La pelea sigue
	"queja": 0.3,                        # segundos con la postura de dolor
}
## Quien pega fuerte. Los demas, normal.
const FUERZA := {"jinete_mamut_1": 1, "gorak": 1, "bruk": 1, "triceratops": 1, "anquilosaurio": 1, "paquicefalosaurio": 1, "cuerno_rojo": 2, "sarka": 2}
## Lo que vuela: su fila en proyectiles.png, a que altura sale (en unidades del mapa) y cuanto se curva por cada unidad de camino.
const VUELO := {
	"dilofosaurio": {"fila": 7, "mano": 24.0, "hocico": Vector2(27, 16), "arco": 0.06},
	"torreta": {"fila": 0, "mano": 24.0}, "torreta_2": {"fila": 1, "mano": 26.0}, "torreta_3": {"fila": 2, "mano": 32.0},
	"hoguera": {"fila": 3, "mano": 26.0},
	"lancero_1": {"fila": 4, "mano": 14.0, "arco": 0.09}, "arquero_1": {"fila": 5, "mano": 12.0, "arco": 0.05}, "hechicero_1": {"fila": 6, "mano": 15.0, "arco": 0.0},
}
## A que altura del cuerpo dan los golpes y los proyectiles, y cuanto retrocede una torreta al disparar: pixeles y segundos.
const ALTO_GOLPE := 9.0
## Lo que se suma con los jefes, para que las flechas les den en el cuerpo y no en los tobillos.
const ALTO_JEFE := {"cuerno_rojo": 14.0, "sarka": 27.0}
const TIRON := [2.0, 0.12]
## Los cuerpos que quedan en el suelo.
const CUERPOS := {
	"tope": [0, 8, 16, 28, 40],          # cuantos a la vez en cada calidad. Al pasarse, se deshace el mas viejo
	"queda": 1.6, "queda_jefe": 5.0,     # segundos enteros tras caer
	"se_deshace": 0.7,                   # segundos que tarda en deshacerse
}
## Los edificios: pixeles desde los que caen al construirse, y segundos que tardan en asentarse y en derrumbarse.
const OBRA := {"cae_desde": 14.0, "asienta": 0.34, "derrumbe": 0.9, "desmonte": 0.35, "brillo": 0.35}
## Vibracion de la camara, en puntos de la interfaz, y segundos. Solo para explosiones y jefes.
const TEMBLOR := {"meteorito": [3.0, 0.28], "gorak": [2.0, 0.22], "jefe_pega": [2.0, 0.18], "jefe_llega": [2.5, 0.5], "jefe_cae": [4.0, 0.6], "hoguera_cae": [3.0, 0.5]}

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
##     "aplasta": 1.0         por cuanto se multiplica lo vertical: 0.6 para lo que se abre por el suelo, que se ve en diagonal
##     "anillo": false        salen repartidas en circulo, a la misma distancia unas de otras
##     "desde": 0.0           a que distancia del centro nacen, hacia donde van
##     "reparte": 0.0         cuanto se desordena el sitio donde nacen, a cada lado
##     "sitio": Vector2.ZERO  lo que se corre del centro: para juntar varias casillas en un dibujo grande
##     "retardo": [0, 0]      segundos que tardan en salir
##
## Tamano del pixel: el juego pinta 2 pixeles por unidad. Para que un efecto tenga el mismo pixel que las tropas, "tamano" es
## 24 si el dibujo llena la casilla pixel a pixel, 12 si cada pixel suyo ocupa 2, 8 si ocupa 3 y 4 si ocupa 6 (los de «grande»).
## Y el mismo al nacer que al morir: lo que crece o encoge se dibuja en varios fotogramas. Nada se estira.
const FICHAS := {
	"hilos_veneno": {"prioridad": BAJA, "grupo": "estela", "recorre": true, "arco": VUELO.dilofosaurio.arco, "partes": [
		{"cantidad": 6, "dibujos": [119], "fotogramas": 3, "apunta": true, "tamano": [24, 24],
			"dura": [0.14, 0.21], "velocidad": [32, 54], "abanico": 0.22, "gravedad": 150.0},
		{"cantidad": 4, "dibujos": [118], "tamano": [24, 24], "dura": [0.16, 0.24],
			"velocidad": [18, 38], "abanico": 1.6, "gravedad": 240.0},
	]},
	"salpica_veneno": {"prioridad": MEDIA, "grupo": "impacto", "agrupa": 16.0, "partes": [
		{"cantidad": 1, "dibujos": [122], "fotogramas": 5, "dura": [0.21, 0.21], "tamano": [24, 24],
			"alto": 10.0, "velocidad": [0, 0]},
		{"cantidad": 6, "dibujos": [119], "apunta": true, "fotogramas": 3, "tamano": [24, 24],
			"anillo": true, "alto": 10.0, "dura": [0.22, 0.34], "velocidad": [95, 155], "gravedad": 220.0},
		{"cantidad": 8, "dibujos": [118], "dura": [0.18, 0.35], "tamano": [24, 24], "velocidad": [60, 125],
			"alto": 10.0, "gravedad": 260.0, "abanico": 4.8},
	]},
	# ---- La tribu ----
	# Maza: un reventon de hueso, y esquirlas que saltan hacia delante y caen.
	"impacto_maza": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [48], "fotogramas": 3, "dura": [0.18, 0.2], "tamano": [24, 24], "velocidad": [0, 0], "alto": 10.0},
		{"cantidad": 4, "dibujos": [6, 7], "dura": [0.3, 0.45], "tamano": [4, 4], "velocidad": [60, 130], "abanico": 2.2, "gravedad": 260.0, "alto": 11.0},
	]},
	# Guardian: el hueso se abre en corona, todo a la vez, y se levanta algo de tierra.
	"impacto_hueso": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 5, "dibujos": [6], "dura": [0.26, 0.3], "tamano": [4, 4], "velocidad": [75, 80], "anillo": true, "desde": 4.0, "alto": 10.0},
		{"cantidad": 1, "dibujos": [51], "fotogramas": 4, "dura": [0.4, 0.45], "tamano": [24, 24], "velocidad": [6, 12], "abanico": 1.0, "alto": 3.0},
	]},
	# Jabalina: la punta entra y el palo suelta astillas hacia atras.
	"impacto_jabalina": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [28], "fotogramas": 4, "apunta": true, "dura": [0.18, 0.22], "tamano": [24, 24], "velocidad": [20, 20], "abanico": 0.0, "alto": 9.0},
		{"cantidad": 4, "dibujos": [56], "apunta": true, "dura": [0.32, 0.46], "tamano": [24, 24], "velocidad": [-110, -50], "abanico": 1.6, "gravedad": 280.0, "alto": 11.0},
	]},
	# Flecha: una raya fina que se clava, una pluma que se queda en el aire y dos lascas de silex.
	"impacto_flecha": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [57], "apunta": true, "dura": [0.24, 0.28], "tamano": [24, 24], "velocidad": [10, 10], "abanico": 0.0, "alto": 9.0},
		{"cantidad": 1, "dibujos": [55], "apunta": true, "dura": [0.5, 0.6], "tamano": [24, 24], "velocidad": [-40, -25], "abanico": 1.2, "gravedad": 40.0, "alto": 13.0},
		{"cantidad": 2, "dibujos": [7], "dura": [0.25, 0.4], "tamano": [4, 4], "velocidad": [-90, -40], "abanico": 1.8, "gravedad": 280.0, "alto": 10.0, "colores": [Color("a89783")]},
	]},
	# Cura del hechicero: la luz se recoge en el herido, sube la cruz con sus motas y queda un circulo pintado a sus pies.
	"cura_hechicero": {"prioridad": ALTA, "grupo": "impacto", "agrupa": 14.0, "partes": [
		{"cantidad": 1, "dibujos": [77], "retardo": [0.12, 0.12], "dura": [0.85, 0.95], "tamano": [24, 24], "velocidad": [0, 0], "gravedad": -22.0, "alto": 9.0},
		{"cantidad": 8, "dibujos": [12], "apunta": true, "anillo": true, "desde": 22.0, "dura": [0.26, 0.3], "tamano": [4, 4], "velocidad": [-130, -120], "alto": 9.0},
		{"cantidad": 6, "dibujos": [13], "reparte": 9.0, "retardo": [0.15, 0.5], "dura": [0.5, 0.8], "tamano": [4, 4], "velocidad": [0, 6], "gravedad": -70.0, "alto": 4.0},
	]},
	"cura_hechicero_suelo": {"prioridad": MEDIA, "suelo": true, "agrupa": 14.0, "cantidad": 5, "dibujos": [73], "apunta": true, "anillo": true, "desde": 15.0, "aplasta": 0.7,
		"dura": [0.8, 0.9], "tamano": [24, 24], "velocidad": [0.01, 0.01], "colores": [Color("7fe0c0"), Color("49c9ae")]},

	# Mamut: el suelo cede. Una onda, polvo todo alrededor y piedras que saltan.
	"impacto_mamut": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [16], "fotogramas": 4, "dura": [0.32, 0.36], "tamano": [24, 24], "velocidad": [0, 0], "alto": 1.0},
		{"cantidad": 1, "dibujos": [48], "fotogramas": 3, "dura": [0.18, 0.2], "tamano": [24, 24], "velocidad": [0, 0], "alto": 12.0},
		{"cantidad": 7, "dibujos": [51], "fotogramas": 4, "dura": [0.45, 0.6], "tamano": [24, 24], "velocidad": [35, 50], "anillo": true, "desde": 10.0, "aplasta": 0.6, "alto": 2.0},
		{"cantidad": 5, "dibujos": [62], "dura": [0.4, 0.55], "tamano": [24, 24], "velocidad": [70, 130], "abanico": 2.8, "gravedad": 320.0, "alto": 12.0},
	]},
	# Lobo: dos dentelladas seguidas y algo de tierra.
	"impacto_mordisco": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [14], "fotogramas": 2, "apunta": true, "dura": [0.14, 0.16], "tamano": [24, 24], "velocidad": [15, 15], "abanico": 0.3, "alto": 9.0, "colores": [Color("c4e8de")]},
		{"cantidad": 1, "dibujos": [14], "fotogramas": 2, "apunta": true, "dura": [0.14, 0.16], "tamano": [24, 24], "velocidad": [-15, -15], "abanico": 0.3, "alto": 9.0, "retardo": [0.12, 0.12], "colores": [Color("c4e8de")]},
		{"cantidad": 2, "dibujos": [21], "dura": [0.3, 0.4], "tamano": [4, 4], "velocidad": [25, 50], "gravedad": -20.0, "alto": 3.0},
	]},
	# ---- Los heroes ----
	# Ruk: maza y lascas de silex.
	"impacto_ruk": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [48], "fotogramas": 3, "dura": [0.18, 0.2], "tamano": [24, 24], "velocidad": [0, 0], "alto": 10.0},
		{"cantidad": 5, "dibujos": [7], "dura": [0.3, 0.45], "tamano": [4, 4], "velocidad": [80, 170], "abanico": 1.2, "gravedad": 220.0, "alto": 11.0, "colores": [Color("a89783"), Color("cdbd98")]},
	]},
	# Gorak: el mazazo parte la roca.
	"impacto_gorak": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [1], "fotogramas": 4, "dura": [0.24, 0.28], "tamano": [24, 24], "velocidad": [0, 0], "alto": 12.0},
		{"cantidad": 1, "dibujos": [16], "fotogramas": 4, "dura": [0.32, 0.36], "tamano": [24, 24], "velocidad": [0, 0], "alto": 1.0},
		{"cantidad": 8, "dibujos": [62], "dura": [0.4, 0.58], "tamano": [24, 24], "velocidad": [80, 170], "abanico": 3.6, "gravedad": 340.0, "alto": 12.0},
		{"cantidad": 4, "dibujos": [51], "fotogramas": 4, "dura": [0.4, 0.55], "tamano": [24, 24], "velocidad": [30, 45], "anillo": true, "desde": 9.0, "aplasta": 0.6, "alto": 2.0},
	]},
	# Zara: una llamarada corta y ascuas que suben.
	"impacto_fuego": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [32], "dura": [0.24, 0.28], "tamano": [24, 24], "velocidad": [0, 0], "alto": 11.0},
		{"cantidad": 5, "dibujos": [36], "dura": [0.35, 0.6], "tamano": [4, 4], "velocidad": [25, 75], "gravedad": -160.0, "alto": 9.0},
	]},
	# Uma: motas verdes que suben en corro, sin destello.
	"impacto_espiritu": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 6, "dibujos": [13], "dura": [0.45, 0.6], "tamano": [4, 4], "velocidad": [22, 28], "anillo": true, "desde": 8.0, "aplasta": 0.6, "gravedad": -150.0, "alto": 7.0, "colores": [Color("c8ff8a")]},
	]},
	# Bruk: la cornada empuja la tierra hacia delante.
	"impacto_bruk": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [28], "fotogramas": 4, "apunta": true, "dura": [0.22, 0.26], "tamano": [24, 24], "velocidad": [40, 40], "abanico": 0.0, "alto": 14.0},
		{"cantidad": 1, "dibujos": [48], "fotogramas": 3, "dura": [0.18, 0.2], "tamano": [24, 24], "velocidad": [0, 0], "alto": 12.0},
		{"cantidad": 7, "dibujos": [51], "fotogramas": 4, "dura": [0.4, 0.58], "tamano": [24, 24], "velocidad": [40, 110], "abanico": 1.2, "aplasta": 0.6, "desde": 6.0, "alto": 3.0},
		{"cantidad": 5, "dibujos": [56], "apunta": true, "dura": [0.35, 0.5], "tamano": [24, 24], "velocidad": [90, 170], "abanico": 1.6, "gravedad": 300.0, "alto": 12.0},
	]},
	# ---- Los dinosaurios ----
	# Raptor: un zarpazo rapido y pequeno.
	"impacto_garra": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [14], "fotogramas": 2, "apunta": true, "dura": [0.18, 0.2], "tamano": [24, 24], "velocidad": [30, 30], "abanico": 0.5, "alto": 10.0},
		{"cantidad": 3, "dibujos": [7], "dura": [0.2, 0.34], "tamano": [4, 4], "velocidad": [60, 120], "abanico": 1.4, "gravedad": 240.0, "alto": 10.0},
	]},
	# Gallimimus: una patada baja que echa la tierra por delante.
	"impacto_patada": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [51], "fotogramas": 4, "dura": [0.34, 0.4], "tamano": [24, 24], "velocidad": [45, 55], "abanico": 0.4, "alto": 3.0},
		{"cantidad": 4, "dibujos": [21], "dura": [0.25, 0.4], "tamano": [4, 4], "velocidad": [70, 150], "abanico": 0.9, "gravedad": 260.0, "alto": 7.0},
	]},
	# Pterodactilo: dos picotazos muy seguidos.
	"impacto_picotazo": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [28], "apunta": true, "dura": [0.12, 0.14], "tamano": [24, 24], "velocidad": [30, 30], "abanico": 0.5, "alto": 14.0},
		{"cantidad": 1, "dibujos": [28], "apunta": true, "dura": [0.12, 0.14], "tamano": [24, 24], "velocidad": [30, 30], "abanico": 0.5, "alto": 9.0, "retardo": [0.1, 0.1]},
		{"cantidad": 2, "dibujos": [7], "dura": [0.2, 0.32], "tamano": [4, 4], "velocidad": [50, 100], "abanico": 2.4, "gravedad": 240.0, "alto": 12.0},
	]},
	# Triceratops: los cuernos entran a la vez y la carga sigue por el suelo.
	"impacto_cuernos": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [28], "fotogramas": 4, "apunta": true, "dura": [0.22, 0.26], "tamano": [24, 24], "velocidad": [35, 35], "abanico": 0.0, "alto": 15.0},
		{"cantidad": 1, "dibujos": [28], "fotogramas": 4, "apunta": true, "dura": [0.22, 0.26], "tamano": [24, 24], "velocidad": [35, 35], "abanico": 0.0, "alto": 7.0},
		{"cantidad": 1, "dibujos": [16], "fotogramas": 4, "dura": [0.28, 0.32], "tamano": [24, 24], "velocidad": [0, 0], "alto": 1.0},
		{"cantidad": 7, "dibujos": [51], "fotogramas": 4, "dura": [0.42, 0.58], "tamano": [24, 24], "velocidad": [40, 100], "abanico": 1.8, "aplasta": 0.6, "desde": 6.0, "alto": 3.0},
		{"cantidad": 4, "dibujos": [62], "dura": [0.4, 0.55], "tamano": [24, 24], "velocidad": [80, 150], "abanico": 1.8, "gravedad": 300.0, "alto": 9.0},
	]},
	# Anquilosaurio: el coletazo barre el suelo. Todo sale en anillo: primero las piedras y detras el polvo.
	"impacto_coletazo": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [16], "fotogramas": 4, "dura": [0.32, 0.36], "tamano": [24, 24], "velocidad": [0, 0], "alto": 1.0},
		{"cantidad": 5, "dibujos": [62], "dura": [0.4, 0.45], "tamano": [24, 24], "velocidad": [105, 115], "anillo": true, "desde": 8.0, "aplasta": 0.6, "gravedad": 40.0, "alto": 6.0},
		{"cantidad": 8, "dibujos": [51], "fotogramas": 4, "dura": [0.48, 0.55], "tamano": [24, 24], "velocidad": [48, 54], "anillo": true, "desde": 13.0, "aplasta": 0.6, "alto": 2.0},
	]},
	# Paquicefalosaurio: el cabezazo. Un estallido seco de hueso, sin onda en el suelo.
	"impacto_cabezazo": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [1], "fotogramas": 4, "dura": [0.22, 0.26], "tamano": [24, 24], "velocidad": [0, 0], "alto": 12.0, "colores": [Color("fff0d8")]},
		{"cantidad": 8, "dibujos": [6, 7], "dura": [0.3, 0.45], "tamano": [4, 4], "velocidad": [110, 210], "abanico": 1.5, "gravedad": 240.0, "alto": 13.0},
		{"cantidad": 4, "dibujos": [51], "fotogramas": 4, "dura": [0.4, 0.5], "tamano": [24, 24], "velocidad": [-45, -20], "abanico": 1.4, "aplasta": 0.6, "alto": 2.0},
	]},
	# Cuerno Rojo: tres cornadas en abanico, dos ondas en el suelo y tierra y piedras por delante.
	"impacto_cuerno_rojo": {"prioridad": MUY_ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [1], "fotogramas": 4, "dura": [0.28, 0.32], "tamano": [24, 24], "velocidad": [0, 0], "alto": 14.0},
		{"cantidad": 3, "dibujos": [28], "fotogramas": 4, "apunta": true, "dura": [0.26, 0.32], "tamano": [24, 24], "velocidad": [60, 80], "abanico": 1.2, "desde": 6.0, "alto": 13.0, "colores": [Color("ffbe6a")]},
		{"cantidad": 1, "dibujos": [16], "fotogramas": 4, "dura": [0.32, 0.36], "tamano": [24, 24], "velocidad": [0, 0], "alto": 1.0},
		{"cantidad": 12, "dibujos": [80], "fotogramas": 5, "dura": [0.6, 0.8], "tamano": [24, 24], "velocidad": [58, 70], "anillo": true, "desde": 17.0, "aplasta": 0.6, "alto": 2.0, "retardo": [0.04, 0.08]},
		{"cantidad": 7, "dibujos": [62], "dura": [0.5, 0.8], "tamano": [24, 24], "velocidad": [90, 200], "abanico": 2.0, "gravedad": 340.0, "alto": 13.0},
	]},
	# Sarka: dos zarpazos cruzados, hueso que salta y una corona de polvo.
	# Sarka: tres zarpazos de ida y tres de vuelta, la tierra se abre y saltan huesos y piedras.
	"impacto_sarka": {"prioridad": MUY_ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 3, "dibujos": [24], "fotogramas": 4, "apunta": true, "dura": [0.28, 0.32], "tamano": [24, 24], "velocidad": [50, 60], "abanico": 2.6, "desde": 9.0, "alto": 16.0},
		{"cantidad": 3, "dibujos": [24], "fotogramas": 4, "apunta": true, "dura": [0.28, 0.32], "tamano": [24, 24], "velocidad": [-60, -50], "abanico": 2.6, "desde": -9.0, "alto": 16.0, "retardo": [0.14, 0.18]},
		{"cantidad": 12, "dibujos": [6, 7], "dura": [0.5, 0.8], "tamano": [4, 4], "velocidad": [130, 270], "abanico": 2.0, "gravedad": 280.0, "alto": 18.0},
		{"cantidad": 14, "dibujos": [80], "fotogramas": 5, "dura": [0.6, 0.85], "tamano": [24, 24], "velocidad": [70, 84], "anillo": true, "desde": 20.0, "aplasta": 0.6, "alto": 2.0},
		{"cantidad": 7, "dibujos": [62], "dura": [0.5, 0.85], "tamano": [24, 24], "velocidad": [90, 210], "abanico": 2.6, "gravedad": 320.0, "alto": 12.0},
	]},


	# ---- Lo construido que dispara ----
	# Torreta: astillas, ocre y polvo. Cada nivel, algo mas.
	"impacto_torreta": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [51], "fotogramas": 4, "dura": [0.34, 0.4], "tamano": [24, 24], "velocidad": [10, 15], "abanico": 0.8, "alto": 8.0, "colores": [Color("ffd08a")]},
		{"cantidad": 3, "dibujos": [56], "apunta": true, "dura": [0.3, 0.42], "tamano": [24, 24], "velocidad": [-110, -50], "abanico": 2.0, "gravedad": 280.0, "alto": 10.0},
	]},
	"impacto_torreta_2": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [48], "fotogramas": 3, "dura": [0.16, 0.18], "tamano": [24, 24], "velocidad": [0, 0], "alto": 9.0, "colores": [Color("ffc070")]},
		{"cantidad": 4, "dibujos": [56], "apunta": true, "dura": [0.3, 0.45], "tamano": [24, 24], "velocidad": [-130, -60], "abanico": 2.2, "gravedad": 280.0, "alto": 10.0},
	]},
	"impacto_torreta_3": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [48], "fotogramas": 3, "dura": [0.16, 0.18], "tamano": [24, 24], "velocidad": [0, 0], "alto": 9.0, "colores": [Color("ffc070")]},
		{"cantidad": 3, "dibujos": [56], "apunta": true, "dura": [0.3, 0.45], "tamano": [24, 24], "velocidad": [-140, -70], "abanico": 2.4, "gravedad": 280.0, "alto": 10.0},
		{"cantidad": 2, "dibujos": [51], "fotogramas": 4, "dura": [0.38, 0.48], "tamano": [24, 24], "velocidad": [35, 45], "anillo": true, "desde": 7.0, "aplasta": 0.6, "alto": 3.0, "colores": [Color("ffd08a")]},
	]},
	# Hoguera: la flecha prende un momento.
	"impacto_ascuas": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [32], "dura": [0.3, 0.36], "tamano": [24, 24], "velocidad": [0, 0], "alto": 9.0},
		{"cantidad": 4, "dibujos": [36], "dura": [0.35, 0.55], "tamano": [4, 4], "velocidad": [30, 90], "abanico": 2.6, "gravedad": 180.0, "alto": 11.0},
	]},
	# Lo que salta donde sale el tiro, nada mas soltarlo.
	"boca_torreta": {"prioridad": BAJA, "grupo": "estela", "partes": [
		{"cantidad": 1, "dibujos": [51], "fotogramas": 4, "dura": [0.3, 0.36], "tamano": [24, 24], "velocidad": [15, 25], "abanico": 0.4, "colores": [Color("ffd08a")]},
		{"cantidad": 2, "dibujos": [56], "apunta": true, "dura": [0.25, 0.38], "tamano": [24, 24], "velocidad": [20, 60], "abanico": 2.0, "gravedad": 200.0},
	]},
	"boca_hoguera": {"prioridad": BAJA, "grupo": "estela", "cantidad": 3, "dibujos": [36],
		"dura": [0.25, 0.45], "tamano": [4, 4], "velocidad": [30, 80], "abanico": 1.6, "gravedad": -90.0},

	# ---- Al recibir un golpe: un chorro y gotas hacia donde empuja ----
	"sangre_herida": {"prioridad": BAJA, "grupo": "herida", "sangre": true, "agrupa": 10.0, "partes": [
		{"cantidad": 1, "dibujos": [44], "fotogramas": 4, "apunta": true, "dura": [0.24, 0.3], "tamano": [12, 12], "velocidad": [40, 40], "abanico": 0.6, "desde": 8.0, "alto": 15.0},
		{"cantidad": 3, "dibujos": [39], "dura": [0.3, 0.45], "tamano": [4, 4], "velocidad": [60, 125], "abanico": 2.0, "gravedad": 300.0, "alto": 16.0},
	]},
	"sangre_herida_grande": {"prioridad": BAJA, "grupo": "herida", "sangre": true, "agrupa": 10.0, "partes": [
		{"cantidad": 2, "dibujos": [44], "fotogramas": 4, "apunta": true, "dura": [0.26, 0.32], "tamano": [12, 12], "velocidad": [50, 70], "abanico": 0.9, "desde": 8.0, "reparte": 3.0, "alto": 15.0},
		{"cantidad": 4, "dibujos": [39], "dura": [0.3, 0.45], "tamano": [4, 4], "velocidad": [60, 140], "abanico": 1.6, "gravedad": 300.0, "alto": 15.0},
	]},
	"sangre_herida_jefe": {"prioridad": MEDIA, "grupo": "herida", "sangre": true, "agrupa": 10.0, "partes": [
		{"cantidad": 3, "dibujos": [44], "fotogramas": 4, "apunta": true, "dura": [0.28, 0.36], "tamano": [12, 12], "velocidad": [60, 90], "abanico": 1.2, "desde": 10.0, "reparte": 5.0, "alto": 20.0},
		{"cantidad": 6, "dibujos": [39], "dura": [0.35, 0.55], "tamano": [4, 4], "velocidad": [70, 170], "abanico": 1.8, "gravedad": 300.0, "alto": 20.0},
	]},
	"sangre_herida_sarka": {"prioridad": MEDIA, "grupo": "herida", "sangre": true, "agrupa": 10.0, "partes": [
		{"cantidad": 4, "dibujos": [44], "fotogramas": 4, "apunta": true, "dura": [0.3, 0.4], "tamano": [12, 12], "velocidad": [70, 110], "abanico": 1.4, "desde": 16.0, "reparte": 10.0, "alto": 36.0},
		{"cantidad": 8, "dibujos": [39], "dura": [0.45, 0.7], "tamano": [4, 4], "velocidad": [80, 200], "abanico": 1.8, "reparte": 8.0, "gravedad": 300.0, "alto": 36.0},
	]},
	# El anquilosaurio va acorazado: saltan trozos de placa y casi nada de sangre.
	"placas_herida": {"prioridad": BAJA, "grupo": "herida", "agrupa": 10.0, "cantidad": 3, "dibujos": [7],
		"dura": [0.3, 0.45], "tamano": [4, 4], "velocidad": [-120, -60], "abanico": 1.8, "gravedad": 300.0, "alto": 15.0, "colores": [Color("cdb088"), Color("a08a70")]},
	"sangre_herida_poca": {"prioridad": BAJA, "grupo": "herida", "sangre": true, "agrupa": 10.0, "cantidad": 2, "dibujos": [39],
		"dura": [0.25, 0.4], "tamano": [4, 4], "velocidad": [40, 90], "abanico": 1.4, "gravedad": 300.0, "alto": 12.0},

	# ---- Al morir: gotas que saltan y una mancha que se borra ----
	"sangre_muerte": {"prioridad": MEDIA, "grupo": "muerte", "sangre": true, "agrupa": 16.0, "cantidad": 8, "dibujos": [39],
		"dura": [0.3, 0.5], "tamano": [4, 4], "velocidad": [30, 80], "gravedad": 300.0, "alto": 10.0},
	"sangre_muerte_grande": {"prioridad": MEDIA, "grupo": "muerte", "sangre": true, "agrupa": 16.0, "partes": [
		{"cantidad": 2, "dibujos": [44], "fotogramas": 4, "apunta": true, "dura": [0.3, 0.36], "tamano": [12, 12], "velocidad": [50, 80], "desde": 8.0, "alto": 16.0},
		{"cantidad": 8, "dibujos": [39], "dura": [0.35, 0.55], "tamano": [4, 4], "velocidad": [50, 120], "gravedad": 300.0, "alto": 16.0},
	]},
	"sangre_muerte_jefe": {"prioridad": ALTA, "grupo": "muerte", "sangre": true, "partes": [
		{"cantidad": 6, "dibujos": [44], "fotogramas": 4, "apunta": true, "dura": [0.35, 0.45], "tamano": [12, 12], "velocidad": [70, 90], "anillo": true, "desde": 12.0, "alto": 20.0},
		{"cantidad": 14, "dibujos": [39], "dura": [0.5, 0.9], "tamano": [4, 4], "velocidad": [60, 170], "gravedad": 260.0, "alto": 22.0},
	]},
	"sangre_muerte_sarka": {"prioridad": ALTA, "grupo": "muerte", "sangre": true, "partes": [
		{"cantidad": 9, "dibujos": [44], "fotogramas": 4, "apunta": true, "dura": [0.4, 0.55], "tamano": [12, 12], "velocidad": [90, 120], "anillo": true, "desde": 20.0, "alto": 36.0},
		{"cantidad": 22, "dibujos": [39], "dura": [0.6, 1.0], "tamano": [4, 4], "velocidad": [80, 230], "reparte": 10.0, "gravedad": 260.0, "alto": 38.0},
	]},
	"mancha_muerte": {"prioridad": BAJA, "suelo": true, "sangre": true, "agrupa": 16.0, "cantidad": 1, "dibujos": [58, 63],
		"dura": [3.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0]},
	"mancha_muerte_grande": {"prioridad": BAJA, "suelo": true, "sangre": true, "agrupa": 16.0, "partes": [
		{"cantidad": 1, "dibujos": [59], "dura": [5.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0]},
		{"cantidad": 1, "dibujos": [58, 63], "dura": [4.0, 8.0], "tamano": [24, 24], "velocidad": [0, 0], "desde": 15.0, "aplasta": 0.6},
	]},
	"mancha_muerte_jefe": {"prioridad": MEDIA, "suelo": true, "sangre": true, "partes": [
		{"cantidad": 1, "dibujos": [59], "dura": [8.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0]},
		{"cantidad": 4, "dibujos": [58, 63], "dura": [6.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0], "anillo": true, "desde": 32.0, "reparte": 4.0, "aplasta": 0.6},
	]},
	"mancha_muerte_sarka": {"prioridad": MEDIA, "suelo": true, "sangre": true, "partes": [
		{"cantidad": 3, "dibujos": [59], "dura": [8.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0], "anillo": true, "desde": 18.0, "reparte": 5.0, "aplasta": 0.6},
		{"cantidad": 7, "dibujos": [58, 63], "dura": [6.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0], "anillo": true, "desde": 52.0, "reparte": 7.0, "aplasta": 0.65},
	]},


	# ---- Cuando el cuerpo toca el suelo: polvo segun lo que pesa ----
	"caida_pequena": {"prioridad": BAJA, "grupo": "muerte", "agrupa": 12.0, "cantidad": 3, "dibujos": [51], "fotogramas": 4,
		"dura": [0.4, 0.5], "tamano": [24, 24], "velocidad": [25, 30], "anillo": true, "desde": 13.0, "aplasta": 0.6, "alto": 1.0},
	"caida_media": {"prioridad": BAJA, "grupo": "muerte", "agrupa": 12.0, "cantidad": 5, "dibujos": [51], "fotogramas": 4,
		"dura": [0.42, 0.55], "tamano": [24, 24], "velocidad": [35, 42], "anillo": true, "desde": 12.0, "aplasta": 0.6, "alto": 1.0},
	"caida_grande": {"prioridad": MEDIA, "grupo": "muerte", "partes": [
		{"cantidad": 9, "dibujos": [51], "fotogramas": 4, "dura": [0.48, 0.6], "tamano": [24, 24], "velocidad": [45, 52], "anillo": true, "desde": 20.0, "aplasta": 0.6, "alto": 1.0},
		{"cantidad": 4, "dibujos": [62], "dura": [0.4, 0.55], "tamano": [24, 24], "velocidad": [50, 100], "anillo": true, "desde": 14.0, "aplasta": 0.6, "gravedad": 260.0, "alto": 8.0},
	]},
	"caida_jefe": {"prioridad": MUY_ALTA, "grupo": "muerte", "partes": [
		{"cantidad": 18, "dibujos": [80], "fotogramas": 5, "dura": [0.8, 1.0], "tamano": [24, 24], "velocidad": [64, 70], "anillo": true, "desde": 40.0, "aplasta": 0.62, "alto": 8.0},
		{"cantidad": 16, "dibujos": [51], "fotogramas": 4, "dura": [0.75, 0.9], "tamano": [24, 24], "velocidad": [126, 134], "anillo": true, "desde": 42.0, "aplasta": 0.62, "alto": 8.0, "retardo": [0.12, 0.14]},
		{"cantidad": 10, "dibujos": [62], "dura": [0.6, 0.95], "tamano": [24, 24], "velocidad": [80, 160], "anillo": true, "desde": 28.0, "aplasta": 0.62, "gravedad": 260.0, "alto": 16.0},
	]},
	# Sarka ocupa casi el doble: la polvareda nace en el borde de su cuerpo y sale en dos olas.
	"caida_sarka": {"prioridad": MUY_ALTA, "grupo": "muerte", "partes": [
		{"cantidad": 26, "dibujos": [80], "fotogramas": 5, "dura": [0.9, 1.1], "tamano": [24, 24], "velocidad": [66, 74], "anillo": true, "desde": 58.0, "aplasta": 0.68, "alto": 6.0},
		{"cantidad": 24, "dibujos": [80], "fotogramas": 5, "dura": [0.8, 1.0], "tamano": [24, 24], "velocidad": [134, 144], "anillo": true, "desde": 60.0, "aplasta": 0.68, "alto": 6.0, "retardo": [0.14, 0.18]},
		{"cantidad": 16, "dibujos": [62], "dura": [0.7, 1.1], "tamano": [24, 24], "velocidad": [110, 230], "anillo": true, "desde": 44.0, "aplasta": 0.68, "gravedad": 260.0, "alto": 18.0},
	]},
	# ---- Lo que queda de un dinosaurio al deshacerse ----
	"restos_pequenos": {"prioridad": BAJA, "suelo": true, "agrupa": 24.0, "cantidad": 1, "dibujos": [60], "dura": [5.0, 9.0], "tamano": [24, 24], "velocidad": [0, 0]},
	"restos_grandes": {"prioridad": MEDIA, "suelo": true, "cantidad": 1, "dibujos": [61], "dura": [7.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0]},
	# De los jefes queda el esqueleto entero, montado con varias casillas, y huesos sueltos alrededor.
	"restos_jefe": {"prioridad": ALTA, "suelo": true, "partes": [
		{"cantidad": 1, "dibujos": [113], "dura": [10.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0], "sitio": Vector2(-17, -4)},
		{"cantidad": 1, "dibujos": [114], "dura": [10.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0], "sitio": Vector2(7, -4)},
		{"cantidad": 1, "dibujos": [116], "dura": [10.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0], "sitio": Vector2(27, -3)},
		{"cantidad": 7, "dibujos": [6, 7], "dura": [8.0, 10.0], "tamano": [4, 4], "velocidad": [0, 0], "anillo": true, "desde": 34.0, "reparte": 5.0, "aplasta": 0.6},
	]},
	"restos_sarka": {"prioridad": ALTA, "suelo": true, "partes": [
		{"cantidad": 1, "dibujos": [112], "dura": [10.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0], "sitio": Vector2(-38, -8)},
		{"cantidad": 1, "dibujos": [113], "dura": [10.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0], "sitio": Vector2(-14, -8)},
		{"cantidad": 1, "dibujos": [114], "dura": [10.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0], "sitio": Vector2(10, -8)},
		{"cantidad": 1, "dibujos": [115], "dura": [10.0, 10.0], "tamano": [24, 24], "velocidad": [0, 0], "sitio": Vector2(30, -9)},
		{"cantidad": 3, "dibujos": [117], "apunta": true, "dura": [9.0, 10.0], "tamano": [24, 24], "velocidad": [0.01, 0.01], "anillo": true, "desde": 44.0, "reparte": 4.0, "aplasta": 0.65},
		{"cantidad": 11, "dibujos": [6, 7], "dura": [8.0, 10.0], "tamano": [4, 4], "velocidad": [0, 0], "anillo": true, "desde": 52.0, "reparte": 8.0, "aplasta": 0.65},
	]},




	# ---- Mientras vuela un proyectil. Es lo primero que se quita si falta sitio o va lento ----
	"estela_jabalina": {"prioridad": MUY_BAJA, "grupo": "estela", "recorre": true, "cantidad": 5, "dibujos": [57], "apunta": true,
		"dura": [0.14, 0.22], "tamano": [24, 24], "velocidad": [8, 12], "abanico": 0.0},
	# La flecha va deprisa: tres rayas de puntos y ya esta.
	"estela_flecha": {"prioridad": MUY_BAJA, "grupo": "estela", "recorre": true, "cantidad": 3, "dibujos": [57], "apunta": true,
		"dura": [0.14, 0.2], "tamano": [24, 24], "velocidad": [8, 12], "abanico": 0.0, "colores": [Color(1, 1, 1, 0.6)]},
	"estela_piedra": {"prioridad": MUY_BAJA, "grupo": "estela", "recorre": true, "cantidad": 5, "dibujos": [21],
		"dura": [0.2, 0.3], "tamano": [4, 4], "velocidad": [4, 14], "gravedad": -20.0},
	"estela_orbe": {"prioridad": MUY_BAJA, "grupo": "estela", "recorre": true, "cantidad": 4, "dibujos": [13],
		"dura": [0.22, 0.32], "tamano": [4, 4], "velocidad": [5, 20]},
	"estela_torreta": {"prioridad": MUY_BAJA, "grupo": "estela", "recorre": true, "cantidad": 4, "dibujos": [21],
		"dura": [0.2, 0.32], "tamano": [4, 4], "velocidad": [3, 10], "gravedad": 30.0, "colores": [Color("ffb860")]},
	"estela_ascuas": {"prioridad": MUY_BAJA, "grupo": "estela", "recorre": true, "cantidad": 5, "dibujos": [36],
		"dura": [0.25, 0.45], "tamano": [4, 4], "velocidad": [4, 14], "gravedad": 50.0},
}
## Que efectos salen con cada aviso y para quien: {"golpe": {"todos": [...], "triceratops": [...]}}.
## Avisos: golpe (quien lo da), herida (quien lo recibe, si no es un edificio), muerte (quien cae), disparo (quien lo suelta), llegada (quien lo solto),
## desplome (quien cae, cuando su cuerpo toca el suelo) y restos (quien era, cuando su cuerpo se deshace).
## Quien dispara un proyectil hace el dano al soltarlo, asi que su impacto se dibuja en la llegada y no en el golpe.
## Los heroes van por su nombre ("gorak"), los lobos son "lobo" y cada dinosaurio va por su aspecto, aunque por dentro sean otros.
const AVISOS := {
	"golpe": {
		"guerrero_maza_1": ["impacto_maza"], "guardian_hueso_1": ["impacto_hueso"], "jinete_mamut_1": ["impacto_mamut"], "jinete_raptor_1": ["impacto_jabalina"],
		"lobo": ["impacto_mordisco"], "ruk": ["impacto_ruk"], "gorak": ["impacto_gorak"], "bruk": ["impacto_bruk"], "zara": ["impacto_fuego"], "uma": ["impacto_espiritu"],
		"velocirraptor": ["impacto_garra"], "gallimimus": ["impacto_patada"], "pterodactilo": ["impacto_picotazo"], "triceratops": ["impacto_cuernos"],
		"anquilosaurio": ["impacto_coletazo"], "paquicefalosaurio": ["impacto_cabezazo"], "cuerno_rojo": ["impacto_cuerno_rojo"], "sarka": ["impacto_sarka"],
	},
	"disparo": {
		"dilofosaurio": ["hilos_veneno"],
		"lancero_1": ["estela_jabalina"], "arquero_1": ["estela_flecha"], "hechicero_1": ["estela_orbe"],
		"torreta": ["estela_torreta", "boca_torreta"], "torreta_2": ["estela_torreta", "boca_torreta"], "torreta_3": ["estela_torreta", "boca_torreta"],
		"hoguera": ["estela_ascuas", "boca_hoguera"],
	},
	"llegada": {
		"dilofosaurio": ["salpica_veneno"],
		"lancero_1": ["impacto_jabalina"], "arquero_1": ["impacto_flecha"], "hechicero_1": ["cura_hechicero", "cura_hechicero_suelo"],
		"torreta": ["impacto_torreta"], "torreta_2": ["impacto_torreta_2"], "torreta_3": ["impacto_torreta_3"], "hoguera": ["impacto_ascuas"],
	},
	"herida": {
		"todos": ["sangre_herida"],
		"jinete_mamut_1": ["sangre_herida_grande"], "triceratops": ["sangre_herida_grande"], "bruk": ["sangre_herida_grande"],
		"gallimimus": ["sangre_herida"], "pterodactilo": ["sangre_herida"], "paquicefalosaurio": ["sangre_herida_grande"],
		"anquilosaurio": ["placas_herida", "sangre_herida_poca"], "cuerno_rojo": ["sangre_herida_jefe"], "sarka": ["sangre_herida_sarka"],
	},
	"muerte": {
		"todos": ["sangre_muerte", "mancha_muerte"],
		"jinete_mamut_1": ["sangre_muerte_grande", "mancha_muerte_grande"], "triceratops": ["sangre_muerte_grande", "mancha_muerte_grande"],
		"bruk": ["sangre_muerte_grande", "mancha_muerte_grande"],
		"gallimimus": ["sangre_muerte", "mancha_muerte"], "pterodactilo": ["sangre_muerte", "mancha_muerte"],
		"anquilosaurio": ["sangre_muerte_grande", "mancha_muerte_grande"], "paquicefalosaurio": ["sangre_muerte_grande", "mancha_muerte_grande"],
		"cuerno_rojo": ["sangre_muerte_jefe", "mancha_muerte_jefe"], "sarka": ["sangre_muerte_sarka", "mancha_muerte_sarka"],
	},
	"desplome": {
		"todos": ["caida_pequena"], "jinete_raptor_1": ["caida_media"], "jinete_mamut_1": ["caida_grande"], "bruk": ["caida_grande"],
		"velocirraptor": ["caida_pequena"], "gallimimus": ["caida_pequena"], "pterodactilo": ["caida_pequena"], "paquicefalosaurio": ["caida_media"],
		"triceratops": ["caida_grande"], "anquilosaurio": ["caida_grande"], "cuerno_rojo": ["caida_jefe"], "sarka": ["caida_sarka"],
	},
	"restos": {
		"velocirraptor": ["restos_pequenos"], "gallimimus": ["restos_pequenos"], "pterodactilo": ["restos_pequenos"],
		"triceratops": ["restos_grandes"], "anquilosaurio": ["restos_grandes"], "paquicefalosaurio": ["restos_grandes"],
		"cuerno_rojo": ["restos_jefe"], "sarka": ["restos_sarka"],
	},
}

# ==== PODERES Y HEROES ====
## Avisos: poder (cual) y habilidad (de que heroe). Lo que cae del cielo y los mamuts los pinta bendiciones.gd; el clima, efectos_poder.gd.
## El radio de cada circulo es el del golpe de verdad: lo que recorre algo hasta pararse es su velocidad por la mitad de lo que dura.
const FICHAS_PODERES := {
	# --- Meteoritos: 90 de radio ---
	"poder_peligro": {"prioridad": CRITICA, "suelo": true, "partes": [
		{"cantidad": 24, "dibujos": [73], "apunta": true, "anillo": true, "desde": 90.0, "dura": [1.1, 1.15], "tamano": [24, 24], "velocidad": [0.01, 0.01], "colores": [Color("ffb84f"), Color("e08a35")]},
	]},
	"poder_meteorito": {"prioridad": MUY_ALTA, "partes": [
		{"cantidad": 18, "dibujos": [64], "fotogramas": 4, "reparte": 21.0, "retardo": [0.0, 0.16], "dura": [0.4, 0.65], "tamano": [24, 24], "velocidad": [0, 70], "gravedad": -40.0, "alto": 6.0},
		{"cantidad": 20, "dibujos": [64], "fotogramas": 4, "reparte": 8.0, "retardo": [0.0, 0.08], "dura": [0.36, 0.56], "tamano": [24, 24], "velocidad": [90, 300]},
		{"cantidad": 10, "dibujos": [69], "dura": [0.6, 0.85], "tamano": [24, 24], "velocidad": [70, 230], "gravedad": 420.0, "alto": 26.0},
		{"cantidad": 26, "dibujos": [70], "fotogramas": 3, "anillo": true, "desde": 34.0, "reparte": 5.0, "retardo": [0.0, 0.1], "dura": [0.5, 0.7], "tamano": [24, 24], "velocidad": [130, 200]},
		{"cantidad": 14, "dibujos": [36], "reparte": 40.0, "dura": [0.7, 1.3], "tamano": [4, 4], "velocidad": [10, 60], "gravedad": -50.0, "alto": 6.0},
	]},
	"poder_crater": {"prioridad": ALTA, "suelo": true, "partes": [
		{"cantidad": 9, "dibujos": [75], "reparte": 34.0, "dura": [5.0, 7.0], "tamano": [24, 24], "velocidad": [0, 0], "colores": [Color("4b4347"), Color("2b2529"), Color("3a2a24")]},
		{"cantidad": 5, "dibujos": [74], "apunta": true, "anillo": true, "desde": 26.0, "dura": [4.0, 6.0], "tamano": [24, 24], "velocidad": [0.01, 0.01]},
	]},
	# --- Rayo ---
	"poder_rayo": {"prioridad": MUY_ALTA, "partes": [
		{"cantidad": 1, "dibujos": [1], "fotogramas": 4, "dura": [0.22, 0.24], "tamano": [24, 24], "velocidad": [0, 0], "alto": 8.0},
		{"cantidad": 12, "dibujos": [5], "apunta": true, "dura": [0.2, 0.42], "tamano": [4, 4], "velocidad": [110, 260], "gravedad": 200.0, "alto": 8.0},
		{"cantidad": 8, "dibujos": [36], "reparte": 9.0, "retardo": [0.0, 0.2], "dura": [0.5, 1.0], "tamano": [4, 4], "velocidad": [5, 30], "gravedad": -60.0, "alto": 4.0},
	]},
	"poder_rayo_suelo": {"prioridad": ALTA, "suelo": true, "partes": [
		{"cantidad": 1, "dibujos": [75], "dura": [3.5, 4.5], "tamano": [24, 24], "velocidad": [0, 0], "colores": [Color("2b2529")]},
		{"cantidad": 3, "dibujos": [74], "apunta": true, "anillo": true, "desde": 13.0, "dura": [2.5, 3.5], "tamano": [24, 24], "velocidad": [0.01, 0.01]},
	]},
	# --- Estampida: lo que levanta cada mamut al pasar, y lo que atropella ---
	"poder_polvareda": {"prioridad": MEDIA, "partes": [
		{"cantidad": 2, "dibujos": [70], "fotogramas": 3, "reparte": 9.0, "dura": [0.5, 0.8], "tamano": [24, 24], "velocidad": [-40, -10], "abanico": 1.6, "gravedad": -16.0, "alto": 2.0},
		{"cantidad": 1, "dibujos": [22, 23], "dura": [0.35, 0.5], "tamano": [4, 4], "velocidad": [30, 90], "gravedad": 260.0, "alto": 8.0},
	]},
	"poder_arrolla": {"prioridad": ALTA, "grupo": "impacto", "partes": [
		{"cantidad": 1, "dibujos": [1], "fotogramas": 4, "dura": [0.2, 0.24], "tamano": [24, 24], "velocidad": [0, 0], "alto": 9.0},
		{"cantidad": 3, "dibujos": [70], "fotogramas": 3, "dura": [0.4, 0.6], "tamano": [24, 24], "velocidad": [40, 90], "abanico": 2.0, "alto": 4.0},
		{"cantidad": 3, "dibujos": [69], "dura": [0.4, 0.55], "tamano": [24, 24], "velocidad": [90, 170], "abanico": 1.6, "gravedad": 360.0, "alto": 14.0},
	]},
	# --- Lluvia de vida e invierno: uno por tropa ---
	"poder_cura": {"prioridad": ALTA, "agrupa": 14.0, "partes": [
		{"cantidad": 1, "dibujos": [77], "retardo": [0.0, 0.25], "dura": [0.8, 0.95], "tamano": [24, 24], "velocidad": [0, 0], "gravedad": -22.0, "alto": 9.0},
		{"cantidad": 3, "dibujos": [13], "reparte": 9.0, "retardo": [0.0, 0.4], "dura": [0.5, 0.8], "tamano": [4, 4], "velocidad": [0, 6], "gravedad": -70.0, "alto": 6.0},
	]},
	"poder_copos": {"prioridad": MEDIA, "agrupa": 20.0, "partes": [
		{"cantidad": 3, "dibujos": [78], "reparte": 9.0, "retardo": [0.0, 0.3], "dura": [0.7, 1.1], "tamano": [24, 24], "velocidad": [0, 10], "gravedad": 18.0, "alto": 20.0},
	]},
	"poder_escarcha": {"prioridad": MEDIA, "suelo": true, "agrupa": 20.0, "cantidad": 1, "dibujos": [75],
		"dura": [2.4, 2.6], "tamano": [24, 24], "velocidad": [0, 0], "colores": [Color("dff0ea")]},
	# --- Gorak: 80 de radio. Las grietas duran lo que sus enemigos quietos ---
	"habilidad_gorak": {"prioridad": MUY_ALTA, "partes": [
		{"cantidad": 22, "dibujos": [70], "fotogramas": 3, "anillo": true, "desde": 14.0, "reparte": 5.0, "retardo": [0.0, 0.08], "dura": [0.45, 0.62], "tamano": [24, 24], "velocidad": [170, 250]},
		{"cantidad": 12, "dibujos": [69], "reparte": 26.0, "dura": [0.5, 0.75], "tamano": [24, 24], "velocidad": [20, 110], "gravedad": 420.0, "alto": 34.0},
		{"cantidad": 10, "dibujos": [22, 23], "dura": [0.4, 0.6], "tamano": [4, 4], "velocidad": [90, 220], "gravedad": 320.0, "alto": 14.0},
	]},
	"habilidad_gorak_suelo": {"prioridad": MUY_ALTA, "suelo": true, "partes": [
		{"cantidad": 7, "dibujos": [74], "apunta": true, "anillo": true, "desde": 18.0, "dura": [1.6, 1.8], "tamano": [24, 24], "velocidad": [0.01, 0.01]},
		{"cantidad": 9, "dibujos": [74], "apunta": true, "anillo": true, "desde": 42.0, "retardo": [0.04, 0.08], "dura": [1.5, 1.7], "tamano": [24, 24], "velocidad": [0.01, 0.01]},
		{"cantidad": 11, "dibujos": [74], "apunta": true, "anillo": true, "desde": 66.0, "retardo": [0.1, 0.15], "dura": [1.4, 1.6], "tamano": [24, 24], "velocidad": [0.01, 0.01]},
	]},
	# --- Zara: 60 de radio, donde esta su rival ---
	"habilidad_zara": {"prioridad": MUY_ALTA, "partes": [
		{"cantidad": 8, "dibujos": [64], "fotogramas": 4, "reparte": 11.0, "retardo": [0.0, 0.14], "dura": [0.36, 0.5], "tamano": [24, 24], "velocidad": [0, 40], "gravedad": -90.0, "alto": 8.0},
		{"cantidad": 15, "dibujos": [64], "fotogramas": 4, "anillo": true, "desde": 8.0, "reparte": 6.0, "retardo": [0.0, 0.06], "dura": [0.32, 0.48], "tamano": [24, 24], "velocidad": [110, 230], "alto": 3.0},
		{"cantidad": 20, "dibujos": [36], "reparte": 26.0, "dura": [0.5, 1.0], "tamano": [4, 4], "velocidad": [10, 60], "gravedad": -80.0, "alto": 6.0},
	]},
	"habilidad_zara_suelo": {"prioridad": ALTA, "suelo": true, "cantidad": 5, "dibujos": [75], "reparte": 24.0,
		"dura": [2.0, 3.0], "tamano": [24, 24], "velocidad": [0, 0], "colores": [Color("4b4347"), Color("3a2a24")]},
	# --- Bruk: 55 de radio, y empuja hacia delante ---
	"habilidad_bruk": {"prioridad": MUY_ALTA, "partes": [
		{"cantidad": 7, "dibujos": [73], "apunta": true, "abanico": 1.9, "desde": 14.0, "dura": [0.26, 0.32], "tamano": [24, 24], "velocidad": [220, 280], "alto": 8.0, "colores": [Color.WHITE, Color("ffd98a")]},
		{"cantidad": 14, "dibujos": [70], "fotogramas": 3, "anillo": true, "desde": 12.0, "reparte": 5.0, "retardo": [0.0, 0.07], "dura": [0.4, 0.56], "tamano": [24, 24], "velocidad": [110, 185]},
		{"cantidad": 7, "dibujos": [69], "abanico": 1.5, "dura": [0.45, 0.6], "tamano": [24, 24], "velocidad": [90, 210], "gravedad": 380.0, "alto": 22.0},
	]},
	"habilidad_bruk_suelo": {"prioridad": ALTA, "suelo": true, "cantidad": 3, "dibujos": [74], "apunta": true, "abanico": 2.2, "desde": 28.0,
		"dura": [1.2, 1.6], "tamano": [24, 24], "velocidad": [0.01, 0.01]},
	# --- Uma: la mano que devuelve a un caido, y las motas que acuden a ella desde 60 ---
	"habilidad_uma": {"prioridad": MUY_ALTA, "partes": [
		{"cantidad": 1, "dibujos": [76], "dura": [1.2, 1.2], "tamano": [24, 24], "velocidad": [0, 0], "gravedad": -14.0, "alto": 34.0},
		{"cantidad": 18, "dibujos": [12], "apunta": true, "anillo": true, "desde": 60.0, "dura": [0.5, 0.6], "tamano": [4, 4], "velocidad": [-200, -180]},
		{"cantidad": 12, "dibujos": [13], "reparte": 12.0, "retardo": [0.3, 0.8], "dura": [0.5, 0.8], "tamano": [4, 4], "velocidad": [0, 10], "gravedad": -90.0, "alto": 4.0},
	]},
	"habilidad_uma_suelo": {"prioridad": ALTA, "suelo": true, "cantidad": 10, "dibujos": [73], "apunta": true, "anillo": true, "desde": 34.0,
		"dura": [1.1, 1.2], "tamano": [24, 24], "velocidad": [0.01, 0.01], "colores": [Color("7fe0c0"), Color("49c9ae")]},
}
const AVISOS_PODERES := {
	"poder": {
		"peligro": ["poder_peligro"], "meteoritos": ["poder_meteorito", "poder_crater"], "rayo": ["poder_rayo", "poder_rayo_suelo"],
		"estampida": ["poder_polvareda"], "arrolla": ["poder_arrolla"], "lluvia": ["poder_cura"], "invierno": ["poder_copos", "poder_escarcha"],
	},
	"habilidad": {
		"gorak": ["habilidad_gorak", "habilidad_gorak_suelo"], "zara": ["habilidad_zara", "habilidad_zara_suelo"],
		"bruk": ["habilidad_bruk", "habilidad_bruk_suelo"], "uma": ["habilidad_uma", "habilidad_uma_suelo"],
	},
}

# ==== EDIFICIOS ====
## Avisos: mella (al recibir un golpe) y levantar, mejorar, vender y derrumbe. Van por el tipo de edificio.
## Los de la muralla llevan "recorre": se avisa desde el primer sitio del trozo, con hacia hasta el ultimo, y se reparten de punta a punta.
const FICHAS_OBRAS := {
	# ---- Un golpe: poca cosa, que en un asedio hay muchos ----
	"mella_madera": {"prioridad": BAJA, "grupo": "herida", "agrupa": 16.0, "partes": [
		{"cantidad": 3, "dibujos": [91], "dura": [0.3, 0.5], "tamano": [8, 8], "velocidad": [-120, -50], "abanico": 2.0, "gravedad": 300.0, "alto": 14.0},
		{"cantidad": 1, "dibujos": [20, 21], "dura": [0.25, 0.4], "tamano": [4, 4], "velocidad": [10, 30], "gravedad": -20.0, "alto": 8.0},
	]},
	"mella_choza": {"prioridad": BAJA, "grupo": "herida", "agrupa": 16.0, "partes": [
		{"cantidad": 2, "dibujos": [92], "apunta": true, "dura": [0.4, 0.6], "tamano": [12, 12], "velocidad": [-90, -40], "abanico": 2.2, "gravedad": 220.0, "alto": 18.0},
		{"cantidad": 2, "dibujos": [91], "dura": [0.3, 0.5], "tamano": [8, 8], "velocidad": [-120, -50], "abanico": 2.0, "gravedad": 300.0, "alto": 14.0},
	]},
	"mella_hoguera": {"prioridad": BAJA, "grupo": "herida", "agrupa": 16.0, "partes": [
		{"cantidad": 2, "dibujos": [22, 23], "dura": [0.3, 0.5], "tamano": [4, 4], "velocidad": [-120, -50], "abanico": 2.0, "gravedad": 300.0, "alto": 10.0},
		{"cantidad": 3, "dibujos": [36], "dura": [0.5, 0.9], "tamano": [4, 4], "velocidad": [10, 40], "gravedad": -60.0, "alto": 14.0},
	]},
	# ---- Al construirlo: un anillo de polvo por la base ----
	"levantar_choza": {"prioridad": BAJA, "partes": [
		{"cantidad": 9, "dibujos": [80], "fotogramas": 5, "dura": [0.45, 0.65], "tamano": [24, 24], "velocidad": [35, 50], "anillo": true, "desde": 28.0, "aplasta": 0.45, "alto": -10.0},
		{"cantidad": 5, "dibujos": [91], "dura": [0.35, 0.5], "tamano": [8, 8], "velocidad": [40, 100], "gravedad": 280.0, "alto": 16.0},
	]},
	"levantar_torre": {"prioridad": BAJA, "partes": [
		{"cantidad": 6, "dibujos": [80], "fotogramas": 5, "dura": [0.4, 0.55], "tamano": [24, 24], "velocidad": [25, 35], "anillo": true, "desde": 12.0, "aplasta": 0.45, "alto": -4.0},
		{"cantidad": 3, "dibujos": [91], "dura": [0.35, 0.5], "tamano": [8, 8], "velocidad": [40, 90], "gravedad": 280.0, "alto": 16.0},
	]},
	"levantar_muralla": {"prioridad": BAJA, "recorre": true, "partes": [
		{"cantidad": 4, "dibujos": [80], "fotogramas": 5, "dura": [0.4, 0.6], "tamano": [24, 24], "velocidad": [8, 22], "aplasta": 0.6, "reparte": 6.0},
		{"cantidad": 2, "dibujos": [91], "dura": [0.3, 0.45], "tamano": [8, 8], "velocidad": [40, 90], "gravedad": 280.0, "alto": 14.0},
	]},
	# ---- Al mejorarlo: motas de ocre y hueso que suben ----
	"mejorar_choza": {"prioridad": MEDIA, "partes": [
		{"cantidad": 26, "dibujos": [95], "dura": [0.6, 1.1], "tamano": [8, 8], "velocidad": [0, 10], "gravedad": -75.0, "alto": 6.0,
			"reparte": 30.0, "aplasta": 0.6, "retardo": [0.0, 0.4], "colores": [Color("fffbe8"), Color("ffc65e"), Color("f09a3c")]},
		{"cantidad": 6, "dibujos": [80], "fotogramas": 5, "dura": [0.4, 0.6], "tamano": [24, 24], "velocidad": [20, 30], "anillo": true, "desde": 28.0, "aplasta": 0.45, "alto": -10.0},
	]},
	"mejorar_torre": {"prioridad": MEDIA, "partes": [
		{"cantidad": 13, "dibujos": [95], "dura": [0.6, 1.1], "tamano": [8, 8], "velocidad": [0, 8], "gravedad": -75.0, "alto": 6.0,
			"reparte": 14.0, "aplasta": 0.6, "retardo": [0.0, 0.4], "colores": [Color("fffbe8"), Color("ffc65e"), Color("f09a3c")]},
		{"cantidad": 5, "dibujos": [80], "fotogramas": 5, "dura": [0.4, 0.55], "tamano": [24, 24], "velocidad": [20, 30], "anillo": true, "desde": 12.0, "aplasta": 0.45, "alto": -4.0},
	]},
	# ---- Al venderlo: se desmonta ----
	"vender_torre": {"prioridad": BAJA, "partes": [
		{"cantidad": 5, "dibujos": [80], "fotogramas": 5, "dura": [0.5, 0.7], "tamano": [24, 24], "velocidad": [12, 25], "anillo": true, "desde": 8.0, "aplasta": 0.6},
		{"cantidad": 5, "dibujos": [89, 90], "apunta": true, "dura": [0.4, 0.55], "tamano": [12, 12], "velocidad": [20, 60], "gravedad": 240.0, "alto": 26.0, "reparte": 8.0},
	]},
	"vender_muralla": {"prioridad": BAJA, "recorre": true, "partes": [
		{"cantidad": 4, "dibujos": [80], "fotogramas": 5, "dura": [0.5, 0.7], "tamano": [24, 24], "velocidad": [6, 16], "aplasta": 0.6, "reparte": 5.0},
		{"cantidad": 4, "dibujos": [90], "apunta": true, "dura": [0.35, 0.5], "tamano": [12, 12], "velocidad": [20, 55], "gravedad": 240.0, "alto": 18.0},
	]},
	# ---- Cae en combate: primero lo que salta, y aparte el polvo, el humo y lo que queda en el suelo ----
	"derrumbe_choza": {"prioridad": ALTA, "partes": [
		{"cantidad": 8, "dibujos": [80], "fotogramas": 5, "dura": [0.6, 0.85], "tamano": [24, 24], "velocidad": [50, 80], "anillo": true, "desde": 16.0, "aplasta": 0.6},
		{"cantidad": 9, "dibujos": [89, 90], "apunta": true, "dura": [0.55, 0.85], "tamano": [12, 12], "velocidad": [90, 200], "gravedad": 320.0, "alto": 26.0, "reparte": 10.0},
		{"cantidad": 5, "dibujos": [92], "apunta": true, "dura": [0.6, 0.9], "tamano": [12, 12], "velocidad": [50, 130], "gravedad": 200.0, "alto": 30.0},
		{"cantidad": 6, "dibujos": [22, 23], "dura": [0.45, 0.7], "tamano": [4, 4], "velocidad": [90, 190], "gravedad": 340.0, "alto": 12.0},
	]},
	"derrumbe_lena": {"prioridad": ALTA, "partes": [
		{"cantidad": 8, "dibujos": [80], "fotogramas": 5, "dura": [0.6, 0.85], "tamano": [24, 24], "velocidad": [50, 80], "anillo": true, "desde": 16.0, "aplasta": 0.6},
		{"cantidad": 13, "dibujos": [89, 90], "apunta": true, "dura": [0.55, 0.85], "tamano": [12, 12], "velocidad": [90, 200], "gravedad": 320.0, "alto": 26.0, "reparte": 10.0},
		{"cantidad": 7, "dibujos": [91], "dura": [0.45, 0.7], "tamano": [8, 8], "velocidad": [90, 190], "gravedad": 340.0, "alto": 16.0},
	]},
	"derrumbe_torre": {"prioridad": ALTA, "partes": [
		{"cantidad": 6, "dibujos": [80], "fotogramas": 5, "dura": [0.55, 0.75], "tamano": [24, 24], "velocidad": [35, 60], "anillo": true, "desde": 8.0, "aplasta": 0.6},
		{"cantidad": 7, "dibujos": [89, 90], "apunta": true, "dura": [0.5, 0.75], "tamano": [12, 12], "velocidad": [70, 160], "gravedad": 320.0, "alto": 26.0, "reparte": 10.0},
		{"cantidad": 6, "dibujos": [91], "dura": [0.4, 0.65], "tamano": [8, 8], "velocidad": [80, 180], "gravedad": 340.0, "alto": 18.0},
	]},
	"derrumbe_muralla": {"prioridad": ALTA, "recorre": true, "partes": [
		{"cantidad": 5, "dibujos": [80], "fotogramas": 5, "dura": [0.55, 0.8], "tamano": [24, 24], "velocidad": [15, 35], "aplasta": 0.6, "reparte": 6.0},
		{"cantidad": 7, "dibujos": [90], "apunta": true, "dura": [0.45, 0.7], "tamano": [12, 12], "velocidad": [70, 160], "gravedad": 320.0, "alto": 16.0},
		{"cantidad": 6, "dibujos": [91], "dura": [0.4, 0.6], "tamano": [8, 8], "velocidad": [80, 180], "gravedad": 340.0, "alto": 16.0},
	]},
	"polvo_choza": {"prioridad": BAJA, "cantidad": 10, "dibujos": [80], "fotogramas": 5, "dura": [0.6, 0.9], "tamano": [24, 24], "velocidad": [10, 25],
		"gravedad": -12.0, "alto": 8.0, "reparte": 28.0, "aplasta": 0.6, "retardo": [0.05, 0.75]},
	"polvo_torre": {"prioridad": BAJA, "cantidad": 5, "dibujos": [80], "fotogramas": 5, "dura": [0.55, 0.8], "tamano": [24, 24], "velocidad": [8, 20],
		"gravedad": -12.0, "alto": 8.0, "reparte": 13.0, "aplasta": 0.6, "retardo": [0.05, 0.6]},
	"humo_choza": {"prioridad": BAJA, "cantidad": 11, "dibujos": [85], "fotogramas": 4, "dura": [0.8, 1.2], "tamano": [24, 24], "velocidad": [2, 10],
		"gravedad": -55.0, "alto": 12.0, "reparte": 18.0, "aplasta": 0.5, "retardo": [0.4, 2.0]},
	"humo_torre": {"prioridad": BAJA, "cantidad": 6, "dibujos": [85], "fotogramas": 4, "dura": [0.8, 1.2], "tamano": [24, 24], "velocidad": [2, 8],
		"gravedad": -55.0, "alto": 10.0, "reparte": 7.0, "aplasta": 0.5, "retardo": [0.4, 1.7]},
	"humo_muralla": {"prioridad": BAJA, "recorre": true, "cantidad": 5, "dibujos": [85], "fotogramas": 4, "dura": [0.7, 1.1], "tamano": [24, 24], "velocidad": [2, 8],
		"gravedad": -50.0, "alto": 8.0, "retardo": [0.4, 1.5]},
	"escombros_choza": {"suelo": true, "prioridad": MEDIA, "cantidad": 6, "dibujos": [93, 93, 94], "dura": [9, 12], "tamano": [24, 24], "velocidad": [0, 0],
		"reparte": 24.0, "aplasta": 0.6, "retardo": [0.2, 0.5]},
	"escombros_torre": {"suelo": true, "prioridad": MEDIA, "cantidad": 2, "dibujos": [93, 93, 94], "dura": [9, 12], "tamano": [24, 24], "velocidad": [0, 0],
		"reparte": 8.0, "aplasta": 0.6, "retardo": [0.2, 0.5]},
	"escombros_muralla": {"suelo": true, "prioridad": MEDIA, "recorre": true, "cantidad": 4, "dibujos": [93], "dura": [9, 12], "tamano": [24, 24], "velocidad": [0, 0],
		"reparte": 4.0, "aplasta": 0.6, "retardo": [0.2, 0.5]},
	# ---- La hoguera se apaga: es la derrota ----
	"derrumbe_hoguera": {"prioridad": CRITICA, "partes": [
		{"cantidad": 12, "dibujos": [80], "fotogramas": 5, "dura": [0.7, 1.0], "tamano": [24, 24], "velocidad": [70, 110], "anillo": true, "desde": 28.0, "aplasta": 0.45, "alto": -10.0},
		{"cantidad": 12, "dibujos": [22, 23], "dura": [0.6, 0.9], "tamano": [4, 4], "velocidad": [120, 240], "gravedad": 340.0, "alto": 16.0},
		{"cantidad": 8, "dibujos": [89, 90], "apunta": true, "dura": [0.6, 0.9], "tamano": [12, 12], "velocidad": [90, 200], "gravedad": 320.0, "alto": 24.0, "reparte": 10.0},
		{"cantidad": 14, "dibujos": [36], "dura": [0.8, 1.4], "tamano": [4, 4], "velocidad": [60, 170], "gravedad": 60.0, "alto": 22.0},
	]},
	"humo_hoguera": {"prioridad": MUY_ALTA, "cantidad": 40, "dibujos": [85], "fotogramas": 4, "dura": [1.1, 1.7], "tamano": [24, 24], "velocidad": [2, 14],
		"gravedad": -85.0, "alto": 20.0, "reparte": 11.0, "aplasta": 0.5, "retardo": [0.0, 2.6]},
	"ceniza_hoguera": {"prioridad": MEDIA, "partes": [
		{"cantidad": 18, "dibujos": [36], "dura": [0.9, 1.6], "tamano": [4, 4], "velocidad": [10, 35], "gravedad": -55.0, "alto": 18.0, "reparte": 18.0, "aplasta": 0.6,
			"retardo": [0.1, 2.0], "colores": [Color.WHITE, Color(0.9, 0.6, 0.5)]},
		# La ceniza baja despacio cuando el humo ya ha subido.
		{"cantidad": 22, "dibujos": [95], "dura": [1.4, 2.4], "tamano": [8, 8], "velocidad": [5, 25], "gravedad": 14.0, "alto": 62.0, "reparte": 45.0, "aplasta": 0.7,
			"retardo": [0.6, 2.8], "colores": [Color("a39a98"), Color("6f6769")]},
	]},
	"escombros_hoguera": {"suelo": true, "prioridad": ALTA, "cantidad": 7, "dibujos": [93, 94, 94], "dura": [10, 12], "tamano": [24, 24], "velocidad": [0, 0],
		"reparte": 30.0, "aplasta": 0.6, "retardo": [0.1, 0.4], "colores": [Color("9c8f8c")]},
}
const AVISOS_OBRAS := {
	"mella": {"todos": ["mella_madera"], "campamento": ["mella_choza"], "hoguera": ["mella_hoguera"]},
	"levantar": {"campamento": ["levantar_choza"], "lena": ["levantar_choza"], "trueque": ["levantar_choza"], "trampero": ["levantar_choza"], "torreta": ["levantar_torre"], "puerta": ["levantar_torre"], "muralla": ["levantar_muralla"]},
	"mejorar": {"campamento": ["mejorar_choza"], "lena": ["mejorar_choza"], "torreta": ["mejorar_torre"]},
	"vender": {"torreta": ["vender_torre"], "puerta": ["vender_torre"], "muralla": ["vender_muralla"]},
	"derrumbe": {
		"campamento": ["derrumbe_choza", "polvo_choza", "humo_choza", "escombros_choza"],
		"lena": ["derrumbe_lena", "polvo_choza", "humo_choza", "escombros_choza"],
		"trueque": ["derrumbe_lena", "polvo_choza", "humo_choza", "escombros_choza"],
		"trampero": ["derrumbe_lena", "polvo_choza", "humo_choza", "escombros_choza"],
		"torreta": ["derrumbe_torre", "polvo_torre", "humo_torre", "escombros_torre"],
		"puerta": ["derrumbe_torre", "polvo_torre", "humo_torre", "escombros_torre"],
		"muralla": ["derrumbe_muralla", "humo_muralla", "escombros_muralla"],
		"hoguera": ["derrumbe_hoguera", "humo_hoguera", "ceniza_hoguera", "polvo_choza", "escombros_hoguera"],
	},
}

# ==== MOMENTOS Y AMBIENTE ====
## Avisos: paso (pisada de un animal grande) y momento (inicio, superada, victoria y derrota, en la hoguera, hacia arriba; cada jefe, a sus
## pies al pisar el mapa; entrada, por donde llega la oleada). Los momentos los manda anuncio.gd.
const FICHAS_MOMENTOS := {
	"paso": {"prioridad": MUY_BAJA, "agrupa": 10.0, "cantidad": 2, "dibujos": [102], "fotogramas": 4, "dura": [0.3, 0.45], "tamano": [24, 24], "velocidad": [4, 14], "aplasta": 0.5, "reparte": 4.0, "gravedad": -8.0, "alto": 1.0},
	# El raptor de la tribu, al galope: la nube se queda atras y las patas echan tierra hacia atras.
	"paso_galope": {"prioridad": MUY_BAJA, "agrupa": 10.0, "partes": [
		{"cantidad": 1, "dibujos": [106], "fotogramas": 5, "dura": [0.45, 0.55], "tamano": [24, 24], "velocidad": [10, 20], "abanico": 0.8, "aplasta": 0.5, "reparte": 2.0, "gravedad": -8.0, "alto": 2.0},
		{"cantidad": 2, "dibujos": [102], "fotogramas": 4, "dura": [0.35, 0.5], "tamano": [24, 24], "velocidad": [18, 40], "abanico": 1.2, "aplasta": 0.5, "reparte": 4.0, "gravedad": -8.0, "alto": 1.0},
		{"cantidad": 2, "dibujos": [22, 23], "dura": [0.3, 0.42], "tamano": [4, 4], "velocidad": [50, 100], "abanico": 0.9, "gravedad": 240.0, "alto": 5.0},
	]},
	"paso_jefe": {"prioridad": BAJA, "partes": [
		{"cantidad": 3, "dibujos": [106], "fotogramas": 5, "dura": [0.45, 0.6], "tamano": [24, 24], "velocidad": [6, 16], "aplasta": 0.5, "reparte": 16.0, "gravedad": -8.0, "alto": 2.0},
		{"cantidad": 2, "dibujos": [102], "fotogramas": 4, "dura": [0.35, 0.5], "tamano": [24, 24], "velocidad": [16, 30], "aplasta": 0.5, "reparte": 14.0, "alto": 1.0},
		# Terrones que saltan
		{"cantidad": 1, "dibujos": [111], "dura": [0.35, 0.45], "tamano": [24, 24], "velocidad": [30, 60], "gravedad": 220.0, "alto": 6.0},
	]},
	# Las patas de Sarka: el polvo se abre alrededor de la pisada.
	"paso_sarka": {"prioridad": BAJA, "partes": [
		{"cantidad": 6, "dibujos": [106], "fotogramas": 5, "dura": [0.5, 0.7], "tamano": [24, 24], "velocidad": [26, 36], "anillo": true, "desde": 12.0, "aplasta": 0.55, "reparte": 5.0, "gravedad": -8.0, "alto": 2.0},
		{"cantidad": 2, "dibujos": [102], "fotogramas": 4, "dura": [0.4, 0.55], "tamano": [24, 24], "velocidad": [30, 50], "aplasta": 0.55, "reparte": 14.0, "alto": 1.0},
		{"cantidad": 3, "dibujos": [111], "dura": [0.4, 0.55], "tamano": [24, 24], "velocidad": [50, 100], "gravedad": 220.0, "alto": 8.0},
	]},
	# La llamarada la pone el dibujo de la hoguera: esto son las ascuas que suelta
	"ascuas_inicio": {"prioridad": MUY_ALTA, "cantidad": 26, "dibujos": [96], "fotogramas": 3, "dura": [0.7, 1.4], "tamano": [24, 24], "velocidad": [50, 130], "abanico": 1.6, "gravedad": -26.0, "alto": 20.0, "reparte": 6.0, "retardo": [0.0, 0.7]},
	"ascuas_superada": {"prioridad": MUY_ALTA, "cantidad": 26, "dibujos": [96], "fotogramas": 3, "dura": [1.3, 2.2], "tamano": [24, 24], "velocidad": [20, 70], "abanico": 1.9, "gravedad": -24.0, "alto": 22.0, "reparte": 9.0, "retardo": [0.0, 1.5]},
	# Tres tandas en los 2,2 segundos que hay antes del mural
	"ascuas_victoria": {"prioridad": CRITICA, "partes": [
		{"cantidad": 34, "dibujos": [99], "fotogramas": 3, "dura": [1.0, 1.7], "tamano": [24, 24], "velocidad": [80, 250], "abanico": 2.0, "gravedad": 34.0, "alto": 20.0, "reparte": 5.0, "retardo": [0.0, 0.15]},
		{"cantidad": 34, "dibujos": [99], "fotogramas": 3, "dura": [1.0, 1.7], "tamano": [24, 24], "velocidad": [90, 300], "abanico": 2.4, "gravedad": 34.0, "alto": 20.0, "reparte": 5.0, "retardo": [0.6, 0.75]},
		{"cantidad": 40, "dibujos": [99], "fotogramas": 3, "dura": [1.1, 1.8], "tamano": [24, 24], "velocidad": [100, 350], "abanico": 2.8, "gravedad": 34.0, "alto": 20.0, "reparte": 5.0, "retardo": [1.2, 1.4]},
		{"cantidad": 24, "dibujos": [96], "fotogramas": 3, "dura": [1.0, 1.8], "tamano": [24, 24], "velocidad": [30, 90], "abanico": 1.7, "gravedad": -24.0, "alto": 18.0, "reparte": 9.0, "retardo": [0.0, 1.5]},
	]},
	"polvo_jefe": {"prioridad": ALTA, "partes": [
		{"cantidad": 12, "dibujos": [106], "fotogramas": 5, "dura": [0.6, 0.85], "tamano": [24, 24], "velocidad": [30, 50], "aplasta": 0.55, "anillo": true, "desde": 26.0, "alto": 2.0},
		{"cantidad": 7, "dibujos": [111], "dura": [0.4, 0.65], "tamano": [24, 24], "velocidad": [50, 110], "gravedad": 260.0, "alto": 6.0, "desde": 18.0},
		{"cantidad": 5, "dibujos": [106], "fotogramas": 5, "dura": [0.8, 1.1], "tamano": [24, 24], "velocidad": [6, 16], "aplasta": 0.55, "reparte": 28.0, "gravedad": -10.0, "alto": 4.0, "retardo": [0.12, 0.4]},
	]},
	"polvo_sarka": {"prioridad": ALTA, "partes": [
		{"cantidad": 18, "dibujos": [106], "fotogramas": 5, "dura": [0.7, 0.95], "tamano": [24, 24], "velocidad": [54, 70], "aplasta": 0.6, "anillo": true, "desde": 40.0, "alto": 2.0},
		{"cantidad": 12, "dibujos": [111], "dura": [0.5, 0.8], "tamano": [24, 24], "velocidad": [80, 170], "gravedad": 260.0, "alto": 8.0, "desde": 24.0},
		{"cantidad": 9, "dibujos": [106], "fotogramas": 5, "dura": [0.8, 1.1], "tamano": [24, 24], "velocidad": [6, 16], "aplasta": 0.6, "reparte": 44.0, "gravedad": -10.0, "alto": 4.0, "retardo": [0.12, 0.4]},
	]},
	"polvo_entrada": {"prioridad": MEDIA, "partes": [
		{"cantidad": 9, "dibujos": [106], "fotogramas": 5, "dura": [0.8, 1.2], "tamano": [24, 24], "velocidad": [6, 18], "aplasta": 0.6, "reparte": 30.0, "gravedad": -10.0, "alto": 4.0, "retardo": [0.0, 1.4]},
		{"cantidad": 5, "dibujos": [102], "fotogramas": 4, "dura": [0.5, 0.8], "tamano": [24, 24], "velocidad": [8, 24], "aplasta": 0.6, "reparte": 34.0, "retardo": [0.0, 1.4]},
	]},
}
const AVISOS_MOMENTOS := {
	"paso": {"triceratops": ["paso"], "anquilosaurio": ["paso"], "paquicefalosaurio": ["paso"], "jinete_mamut_1": ["paso"], "bruk": ["paso"], "gorak": ["paso"], "jinete_raptor_1": ["paso_galope"],
		"cuerno_rojo": ["paso_jefe"], "sarka": ["paso_sarka"]},
	"momento": {"inicio": ["ascuas_inicio"], "superada": ["ascuas_superada"], "victoria": ["ascuas_victoria"], "cuerno_rojo": ["polvo_jefe"], "sarka": ["polvo_sarka"], "entrada": ["polvo_entrada"]},
}


static func fichas() -> Dictionary:
	return FICHAS.merged(FICHAS_PODERES).merged(FICHAS_OBRAS).merged(FICHAS_MOMENTOS)


static func avisos() -> Dictionary:
	return AVISOS.merged(AVISOS_PODERES).merged(AVISOS_OBRAS).merged(AVISOS_MOMENTOS)
