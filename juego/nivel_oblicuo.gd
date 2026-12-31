extends "res://juego/prueba.gd"
## Los niveles nuevos, la selva y el valle nevado: diez oleadas de manadas y un combate final contra la Matriarca.

## Que mapa es y que numero tiene en niveles.gd. Los cambia la escena de cada nivel.
@export var carpeta := "res://disenos/mapas/selva_oblicua/"
@export var numero := 0
const FIGURAS := {
	"jinete_raptor_1": "res://disenos/unidades/jinete_raptor_1",
	"guardian_hueso_1": "res://disenos/unidades/guardian_hueso_1",
	"guerrero_maza_1": "res://disenos/unidades/guerrero_maza_1",
	"lancero_1": "res://disenos/unidades/lancero_1",
	"arquero_1": "res://disenos/unidades/arquero_1",
	"hechicero_1": "res://disenos/unidades/hechicero_1",
	"jinete_mamut_1": "res://disenos/unidades/jinete_mamut_1",
	"dilofosaurio": "res://disenos/unidades/dilofosaurio",
	"velocirraptor": "res://disenos/unidades/velocirraptor",
	"sarka": "res://disenos/unidades/sarka",
	"triceratops": "res://disenos/unidades/triceratops",
	"cuerno_rojo": "res://disenos/unidades/cuerno_rojo",
	"pterodactilo": "res://disenos/unidades/pterodactilo",
	"gallimimus": "res://disenos/unidades/gallimimus",
	"anquilosaurio": "res://disenos/unidades/anquilosaurio",
	"paquicefalosaurio": "res://disenos/unidades/paquicefalosaurio",
	"hoguera": "res://disenos/edificios/hoguera",
}
## Los heroes que ya tienen dibujos propios. Los demas usan los de una tropa: ver _vestir_heroe.
const HEROES := {"bruk": "res://disenos/unidades/bruk", "ruk": "res://disenos/unidades/ruk",
	"gorak": "res://disenos/unidades/gorak", "zara": "res://disenos/unidades/zara",
	"uma": "res://disenos/unidades/uma"}
## Los lobos que invoca Ruk: son guerreros por dentro.
const LOBO := "res://disenos/unidades/lobo"
const ALTOS_HEROE := {"bruk": 46.0, "ruk": 32.0, "gorak": 32.0, "zara": 28.0, "uma": 28.0}
const ALTO_LOBO := 16.0
## Los campamentos que ya tienen dibujos nuevos, en el orden de las tarjetas.
const CAMPAMENTOS := ["res://disenos/edificios/campamento_guerreros", "res://disenos/edificios/campamento_lanceros",
	"res://disenos/edificios/campamento_lanzapiedras", "res://disenos/edificios/campamento_hechiceros",
	"res://disenos/edificios/campamento_jinetes", "res://disenos/edificios/campamento_guardianes",
	"res://disenos/edificios/campamento_raptores"]
const OBRAS := {"explorador": "res://disenos/edificios/choza_madera", "trueque": "res://disenos/edificios/choza_madera", "trampero": "res://disenos/edificios/choza_madera", "lena": "res://disenos/edificios/choza_madera", "muralla": "res://disenos/edificios/muralla", "puerta": "res://disenos/edificios/puerta", "torreta": "res://disenos/edificios/torreta"}
## Lo que levanta cada uno en pantalla, en unidades del mapa: para pulsar en el cuerpo y poner la barra de vida.
const ALTOS := {"dilofosaurio": 43.0, "jinete_raptor_1": 36.0, "guardian_hueso_1": 24.0, "guerrero_maza_1": 22.0, "lancero_1": 22.0, "arquero_1": 22.0, "hechicero_1": 24.0, "jinete_mamut_1": 38.0, "velocirraptor": 24.0, "triceratops": 46.0, "cuerno_rojo": 57.0, "pterodactilo": 26.0, "gallimimus": 34.0, "anquilosaurio": 32.0, "paquicefalosaurio": 38.0, "sarka": 76.0, "hoguera": 49.0, "campamento": 52.0, "trueque": 52.0, "explorador": 52.0, "trampero": 52.0, "lena": 52.0, "muralla": 22.0, "puerta": 34.0, "torreta": 52.0}
## Aqui los dinosaurios y los edificios son mucho mas grandes que las personas, y ocupan lo que se ve. 12 unidades son un metro:
## un raptor mide 4 m de largo, un triceratops 8 y Cuerno Rojo 10.
const RADIOS := {"dilofosaurio": 16.0, "jinete_raptor_1": 14.0, "velocirraptor": 14.0, "triceratops": 30.0, "cuerno_rojo": 37.0, "anquilosaurio": 32.0, "paquicefalosaurio": 25.0, "sarka": 56.0, "bruk": 27.0, "hoguera": 48.0, "campamento": 28.0, "trueque": 28.0, "explorador": 28.0, "trampero": 28.0, "lena": 28.0}
## Donde van los campamentos, desde la hoguera. Son los mismos SITIOS que limpia modelar_mapa.py. El sexto solo esta en la selva; vale para cualquier choza.
const SITIO_MADERA := Vector2(-132, -4)
const SITIOS_GRANDES := [Vector2(-94, -72), Vector2(38, -102), Vector2(130, -20), Vector2(84, 86), Vector2(-104, 64)]
## Las chozas grandes estan mas separadas y ya no hacen de escudo: las manadas llegan antes a la hoguera. Con esta vida la
## partida cuesta lo mismo que con las chozas juntas y 1000 (medido con audit/simular.gd).
const VIDA_HOGUERA := 1800
## El alcance cubre el poblado y a Cuerno Rojo junto a la choza mas lejana.
const ALCANCE_HOGUERA := 17
## Lo que ocupa un campamento en el suelo.
const PLANTA := Vector2(78, 60)
## Tropas y animales se ven algo mas claros que el suelo, para que destaquen.
const BRILLO_TROPAS := Color(1.2, 1.2, 1.2)
const FASE_JEFA := 11
const RONDA_CUERNO := 5
const RONDA_PTERODACTILO := Manadas.PRIMER_VUELO
const RONDA_GALLIMIMUS := 6
const RONDA_ANQUILOSAURIO := 8
const RONDA_PAQUICEFALOSAURIO := 9
var nombres_rutas: Array
var sorteos := {}
var _valle := {}
const PRIMERA_LLAMADA := 6.0
const ENTRE_LLAMADAS := 12.0
const RAPTORES_POR_LADO := 10
## alturas.png tiene un punto cada 4 unidades del mapa.
const PASO_ALTURAS := 4
## Hasta esta altura el terreno cuenta como llano.
const SUBIDA_LLANO := 3.0
## Lo que sube en alturas.png una meseta entera. Entre las dos es una rampa.
const SUBIDA_MESETA := 51.0
## Si entre dos puntos seguidos de alturas.png hay mas desnivel que este, es una pared.
const ESCALON := 9
## Lo mas que se levanta el suelo en pantalla, en unidades del mapa: dos mesetas.
const SUBIDA_MAXIMA := 52

## Los enemigos avanzan en filas de esta anchura, repartidos por todo el sendero.
const POR_FILA := 5
const ENTRE_COLUMNAS := 20.0
const ENTRE_FILAS := 40.0
## Los triceratops van detras y de dos en dos: no caben mas.
const ENTRE_GRANDES := Vector2(72, 46)
const VELOCIDAD_MANADA := 2.2
## Columna y retraso de cada uno dentro de su fila: un grupo suelto, no un desfile.
const DESORDEN := [Vector2(2, 0), Vector2(0, 19), Vector2(4, 11), Vector2(1, 6), Vector2(3, 24)]

var _alturas: Image
var _tamano: Vector2
var _piezas: Array
var _apoyos: Dictionary
## Donde estan los dibujos de los arboles y las rocas: algunos mapas usan los de otro.
var _dibujos: String
## Las reglas de la selva: ver niveles.gd.
var _es_selva := false
## El recuadro con las mesetas a las que se sube, si el mapa lo dice.
var _cimas := Rect2()
var _jefe: Unidad
var _tiempo_refuerzos := 0.0
## El titulo de cada oleada y lo que se ve al empezarla, al superarla y al llegar un jefe.
var anuncio
const Manadas := preload("res://juego/manadas_selva.gd")
var manadas: Manadas
## Donde se pueden poner chozas: el suelo llano y sin bosque que rodea la hoguera. Es bastante mayor que el claro, donde no caben
## ni murallas ni torretas.
var zona_obra := PackedVector2Array()
## Lo que no se puede quitar para construir (arboles y rocas) y lo que se aparta solo (matas, tocones y utiles).
var arboles := PackedVector2Array()
var _adornos: Array[Sprite2D] = []
## Por donde andan los dinosaurios. En el valle, tambien la tribu.
var _terreno: Terreno
## En la selva, por donde anda la tribu: el suelo, las rampas y las mesetas despejadas. Los dinosaurios no suben.
var _tribu: Terreno

## Lo que se ha construido en este fotograma.
var _tanda := 0

@onready var _aros: Node2D = $Aros
@onready var _mundo: Node2D = $Mundo
@onready var _sombras: CanvasGroup = $Sombras
@onready var _minimapa: Control = $Mini/Minimapa


func _ready() -> void:
	Niveles.elegido = numero
	nivel = Niveles.actual()
	_es_selva = nivel.get("selva", false)
	if nivel.has("minimapa"):
		ui.minimapa = nivel.minimapa
		_minimapa.size = ui.minimapa
	claro = nivel.mapa.centro
	sitios = SITIOS_GRANDES.duplicate()
	if _es_selva:
		sitios.append(SITIO_MADERA)
		obras = preload("res://juego/obras.gd").new(self)
	radio_sitio = 28.0
	zonas = nivel.mapa.zonas
	_leer_mapa()
	if ResourceLoader.exists(carpeta + "paso.png"):
		_terreno = Terreno.new((load(carpeta + "paso.png") as Texture2D).get_image())
	_alturas = (load(carpeta + "alturas.png") as Texture2D).get_image()
	if _es_selva:
		_preparar_cimas()
	_unidades.child_entered_tree.connect(_vestir)
	edificios.child_entered_tree.connect(_vestir)
	_aros.draw.connect(_dibujar_aros)
	_poner_retratos()
	super()
	if obras:
		ui.ensenar_madera()
	$Mapa.texture = load(carpeta + "suelo.png")
	$Mapa.scale = Vector2.ONE * Figura.ESCALA
	$Mapa.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
	_animar_agua()
	_sombrear()
	_medir_obra()
	_plantar()
	edificios.child_order_changed.connect(_apartar_adornos)
	_dar_vida()
	$Camara.terreno = _tamano
	$Camara.ir_a(claro)
	Efectos.montar(self, _visto, $Mapa, _vidas)
	_minimapa.preparar(self, $Camara, _tamano, _mapa_pequeno())
	ui.rondas = FASE_JEFA
	nombres_rutas = nivel.get("entradas", Manadas.CAMINOS)
	for n in range(1, FASE_JEFA + 1):
		var orden := [0, 1, 2]
		orden.shuffle()
		sorteos[n] = orden
	if _es_selva:
		manadas = Manadas.new(self)
	else:
		for n in range(1, FASE_JEFA):
			_valle[n] = _plan_valle(n)
		_valle[FASE_JEFA] = plan_final()
	ui.fase_extra = true
	construccion = preload("res://juego/construccion.gd").new(self)
	ui.actualizar("Pulsa Construir para empezar")
	# Los dibujos de los dinosaurios son grandes. Se cargan al abrir el mapa, para que la primera oleada no de un tiron.
	for fiera: String in ["velocirraptor", "dilofosaurio", "triceratops", "guardian_hueso_1", "jinete_raptor_1"]:
		Figura._preparar(FIGURAS[fiera])


func _process(delta: float) -> void:
	super(delta)
	if obras:
		obras.actualizar(delta)
	construccion.actualizar()
	if ui.activa and cartas.apuntando == "" and is_instance_valid(_jefe) and _jefe.vida > 0:
		ui.contar_combate("%s  ·  %d / %d PV" % [_jefe.get_meta("nombre"), _jefe.vida, _jefe.datos.vida])
	if ui.activa and ui.ronda == FASE_JEFA and not ensayo:
		_refuerzos_finales(delta)
		if manadas:
			manadas.revisar_jefa(_jefe)
	_aros.queue_redraw()
	if _terreno:
		_alzar_disparos(delta)


## Los heroes sin modelo nuevo aun usan los antiguos.
func _poner_retratos() -> void:
	var tropas := load("res://disenos/interfaz/retratos_tropas.png")
	var tiendas := load("res://disenos/interfaz/retratos_campamentos.png")
	ui.retratos_propios[ui.FILA_ENEMIGO.dilofosaurio] = [load("res://disenos/interfaz/retrato_dilofosaurio.png"), 0, 8]
	var fieras := load("res://disenos/interfaz/retratos_fieras.png")
	for i in ui.TIPOS.size():
		ui.retratos_propios[i] = [tropas, i, 8]
		ui.retratos_propios[ui.FILA_CAMPAMENTO + i] = [tiendas, i, 4]
	for i in 6:
		ui.retratos_propios[ui.FILA_MADERA + i] = [load("res://disenos/interfaz/retratos_madera.png"), i, 4]
	ui.retratos_propios[ui.FILA_HOGUERA] = [fieras, 0, 6]
	ui.retratos_propios[ui.FILA_ENEMIGO.velocirraptor] = [fieras, 1, 8]
	ui.retratos_propios[ui.FILA_ENEMIGO.triceratops] = [fieras, 2, 8]
	ui.retratos_propios[ui.FILA_MATRIARCA] = [fieras, 3, 8]
	ui.retratos_propios[ui.FILA_HOGUERA_DEBIL] = [fieras, 4, 6]
	ui.retratos_propios[ui.FILA_HOGUERA_APAGADA] = [fieras, 5, 1]
	ui.retratos_propios[ui.FILA_PTERODACTILO] = [fieras, 6, 8]
	ui.retratos_propios[ui.FILA_GALLIMIMUS] = [fieras, 7, 8]
	ui.retratos_propios[ui.FILA_ANQUILOSAURIO] = [fieras, 8, 8]
	ui.retratos_propios[ui.FILA_PAQUICEFALOSAURIO] = [fieras, 9, 8]
	var heroes := load("res://disenos/interfaz/retratos_heroes.png")
	ui.retratos_propios[ui.fila_heroe("bruk")] = [heroes, 0, 8]
	ui.retratos_propios[ui.fila_heroe("ruk")] = [heroes, 1, 8]
	ui.retratos_propios[ui.FILA_LOBO] = [heroes, 2, 8]
	ui.retratos_propios[ui.fila_heroe("gorak")] = [heroes, 3, 8]
	ui.retratos_propios[ui.fila_heroe("zara")] = [heroes, 4, 8]
	ui.retratos_propios[ui.fila_heroe("uma")] = [heroes, 5, 8]


## El trazado lo calcula disenos/modelos/modelar_mapa.py. El claro es mas ancho que en el modo antiguo: hasta detras de las tiendas.
func _leer_mapa() -> void:
	var mapa: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(carpeta + "mapa.json"))
	_tamano = Vector2(mapa.tamano[0], mapa.tamano[1])
	_piezas = mapa.piezas
	_apoyos = mapa.apoyos
	_dibujos = mapa.get("dibujos", carpeta)
	if mapa.has("despejada"):
		_cimas = Rect2(mapa.despejada[0], mapa.despejada[1], 0, 0).expand(Vector2(mapa.despejada[2], mapa.despejada[3]))
	var centro := Vector2(mapa.centro[0], mapa.centro[1])
	var borde := PackedVector2Array(zonas[0].map(func(p: Vector2) -> Vector2: return (p - claro) * 1.14 + centro))
	for sitio: Vector2 in sitios:
		for k in 8:
			borde.append(centro + sitio + Vector2.from_angle(k * TAU / 8) * PLANTA * 0.6)
	zonas = [Array(Geometry2D.convex_hull(borde))]
	claro = centro
	rutas = mapa.rutas.map(func(ruta: Array) -> Array: return ruta.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])))


## Hasta donde llega la zona de construir, a lo ancho y a lo alto, y lo que se aparta de cada arbol.
const OBRA_LEJOS := Vector2(310, 262)
const OBRA_ARBOL := 30.0
const RAYOS := 72
const GRANDES := ["arbol", "palmera", "pino", "seco", "roca", "pena", "hielo"]


## Desde la hoguera, en cada direccion, hasta que el suelo sube o baja, no se puede pisar o empieza el bosque.
func _medir_obra() -> void:
	var cerca := Rect2(claro - OBRA_LEJOS, OBRA_LEJOS * 2).grow(OBRA_ARBOL)
	for pieza: Dictionary in _piezas:
		var pie := Vector2(pieza.x, pieza.y) * Figura.ESCALA
		if cerca.has_point(pie) and pieza.n.get_slice("_", 0) in GRANDES:
			arboles.append(pie)
	var llega := PackedFloat32Array()
	for k in RAYOS:
		var rumbo := Vector2.from_angle(k * TAU / RAYOS)
		var tope := 1.0 / (rumbo / OBRA_LEJOS).length()
		var d := 60.0
		while d < tope and _vale_para_obra(claro + rumbo * (d + 6.0)):
			d += 6.0
		llega.append(minf(d, tope))
	for k in RAYOS:
		# Sin picos: cada punto, como mucho, a la media de los que tiene al lado.
		var media := (llega[k - 1] + llega[k] + llega[(k + 1) % RAYOS] + llega[k - 2] + llega[(k + 2) % RAYOS]) / 5.0
		zona_obra.append(claro + Vector2.from_angle(k * TAU / RAYOS) * minf(llega[k], media))


func _vale_para_obra(p: Vector2) -> bool:
	if not limites().grow(-24).has_point(p) or not _se_pisa(p) or absf(_subida(p) - _subida(claro)) > 2.0:
		return false
	for pie in arboles:
		if pie.distance_squared_to(p) < OBRA_ARBOL * OBRA_ARBOL:
			return false
	return true


## Las matas y los utiles que quedan debajo de una choza se quitan de en medio, y vuelven si se vende.
func _apartar_adornos() -> void:
	if not is_inside_tree():
		return
	var ocupado: Array[Rect2] = []
	for e: Edificio in edificios.get_children():
		if e.vida > 0 and e != hoguera and not e.is_queued_for_deletion() and not (obras and obras.es_obra(e)):
			ocupado.append(_huella(e.position).grow(4))
	for adorno in _adornos:
		adorno.visible = not ocupado.any(func(r: Rect2) -> bool: return r.has_point(adorno.position))


func _animar_agua() -> void:
	var agua := ShaderMaterial.new()
	agua.shader = preload("res://juego/agua.gdshader")
	if numero == 1:      # el rio del valle esta helado
		agua.set_shader_parameter("brillo", Color("eef7f8"))
		agua.set_shader_parameter("corre", 0.0)
		agua.set_shader_parameter("ritmo", 5.0)
	$Mapa.material = agua


## El suelo del poblado va justo encima del mapa, con la luz de los fuegos, y el humo y lo que vuela, por encima de todo menos de
## las barras de vida.
func _dar_vida() -> void:
	var poblado := preload("res://juego/poblado.gd").new()
	poblado.name = "Poblado"
	poblado.preparar(self, 0 if _es_selva else numero)
	$Mapa.add_sibling(poblado)
	var vida := preload("res://juego/vida_mapa.gd").new()
	vida.name = "VidaMapa"
	vida.preparar(self)
	_mundo.add_sibling(vida)
	var luz := preload("res://juego/luz_fuego.gd").new()
	luz.name = "LuzFuego"
	luz.preparar(self)
	poblado.add_sibling(luz)
	anuncio = preload("res://juego/anuncio.gd").new()
	anuncio.preparar(self)
	ui.add_child(anuncio)
	ui.move_child(anuncio, 0)      # debajo de todo lo demas de la interfaz


## Las sombras del mapa van con las de las tropas: donde se juntan no se oscurece dos veces.
func _sombrear() -> void:
	var s := Sprite2D.new()
	s.texture = load(carpeta + "sombras.png")
	s.centered = false
	s.scale = Vector2.ONE * Figura.ESCALA
	s.modulate = Color.BLACK
	_sombras.add_child(s)


## Arboles, plantas y rocas sueltos, para que las tropas puedan pasar por detras.
func _plantar() -> void:
	for pieza: Dictionary in _piezas:
		var p := Sprite2D.new()
		p.texture = load(_dibujos + pieza.n + ".png")
		p.centered = false
		p.scale = Vector2.ONE * Figura.ESCALA
		p.position = Vector2(pieza.x, pieza.y) * Figura.ESCALA
		p.offset = -Vector2(_apoyos[pieza.n][0], _apoyos[pieza.n][1] + pieza.sube)
		_mundo.add_child(p)
		if p.position not in arboles and Geometry2D.is_point_in_polygon(p.position, zona_obra):
			_adornos.append(p)


## Lo que aun no tiene dibujos nuevos, y solo se puede sacar con el panel de desarrollo, sale con los antiguos.
func _vestir(u: Unidad) -> void:
	u.selva = _es_selva
	if u.selva and u.has_meta("escuadron"):
		if u.tipo == "guerrero_maza_1":
			u.datos.bloqueos = 1
		elif u.tipo == "jinete_mamut_1":
			u.datos.bloqueos = 3
			u.datos.area = 2.5
	if u.get_meta("aspecto", "") == "pterodactilo":
		u.volador = true
		u.en_cima = _en_cima
		u.set_meta("retrato", ui.FILA_PTERODACTILO)
	elif u is Edificio:
		u.en_meseta = _en_cima(u.position)
		u.set_meta("base", _subida(u.position) * Figura.ESCALA)
	else:
		u.terreno = _terreno
		if _tribu and u.datos.aliado:
			u.terreno = _tribu
			u.en_cima = _en_cima
			u.en_meseta = _en_cima(u.position)
		if u.terreno and not u.terreno.se_pisa(u.position):
			u.position = u.terreno.ajustar_salida(u.position)
			u.puesto = u.position
	if u.get_meta("aspecto", "") == "gallimimus":
		u.set_meta("retrato", ui.FILA_GALLIMIMUS)
	elif u.get_meta("aspecto", "") == "anquilosaurio":
		u.set_meta("retrato", ui.FILA_ANQUILOSAURIO)
	elif u.get_meta("aspecto", "") == "paquicefalosaurio":
		u.set_meta("retrato", ui.FILA_PAQUICEFALOSAURIO)
	var talla: float = RADIOS.get(_que_es(u), 0.0)
	if talla:
		u.datos = u.datos.duplicate()
		u.datos.radio = talla
	if u.tipo == "hoguera":
		u.datos.alcance = ALCANCE_HOGUERA
		u.datos.vida = VIDA_HOGUERA
		u.vida = VIDA_HOGUERA
	var dibujos: String = LOBO if u.has_meta("invocado") else FIGURAS.get(u.get_meta("aspecto", u.tipo), "")
	if OBRAS.has(u.tipo):
		dibujos = OBRAS[u.tipo]
	if u.tipo == "campamento" and u.indice < CAMPAMENTOS.size():
		dibujos = CAMPAMENTOS[u.indice]
	if _renovado(u):
		dibujos = HEROES[u.get_meta("id_heroe")]
	if dibujos.is_empty():
		return
	var f := Figura.vestir(u, dibujos, _subida)
	u.set_meta("figura", f)
	if u.tipo == "explorador":
		f.self_modulate = Color("e4b7ed")
	elif u.tipo == "trueque":
		f.self_modulate = Color("ffcb86")
	elif u.tipo == "trampero":
		f.self_modulate = Color("a6cd91")
	if not u is Edificio:
		f.self_modulate = BRILLO_TROPAS
	if u.has_meta("id_heroe"):
		_vestir_heroe(u, f)
	_mundo.add_child(f)
	_sombras.add_child(f.sombra)
	if u.tipo == "muralla":
		var trozos: Array[Vector2] = obras.trozos_de(u)
		f.desvio = trozos[0] - u.position
		for i in range(1, trozos.size()):
			var otra := Figura.vestir(u, dibujos, _subida)
			otra.pieza = i
			otra.desvio = trozos[i] - u.position
			_mundo.add_child(otra)
			_sombras.add_child(otra.sombra)
	if u.tipo in ["hoguera", "torreta"]:
		u.child_entered_tree.connect(f.disparar.unbind(1))
	if u is Edificio and u.tipo != "hoguera" and is_node_ready() and not u.has_meta("ya_estaba"):
		# Lo que se construye a la vez cae pieza a pieza.
		if _tanda == 0:
			_olvidar_tanda.call_deferred()
		for otra: Figura in u.figuras:
			otra.asentar(minf(_tanda * 0.03, 0.5))
		_tanda += 1


func _olvidar_tanda() -> void:
	_tanda = 0


## El nombre con el que se busca su tamano: el del heroe, el del jefe o el de su clase.
func _que_es(u: Unidad) -> String:
	return u.get_meta("id_heroe", u.get_meta("aspecto", u.tipo))


## Si es un heroe con dibujos propios y estan todos hechos.
func _renovado(u: Unidad) -> bool:
	var suyos: String = HEROES.get(u.get_meta("id_heroe", ""), "")
	return not suyos.is_empty() and FileAccess.file_exists(suyos + "/datos.json") and ResourceLoader.exists(suyos + "/morir.png")


## El heroe se ve solo con el dibujo nuevo. Si aun no tiene el suyo, es el de una tropa, tenido de su color.
## Su aro lo pinta _dibujar_aros.
func _vestir_heroe(u: Unidad, f: Figura) -> void:
	if not _renovado(u):
		f.self_modulate = BRILLO_TROPAS * Color.WHITE.lerp(_color_heroe(u), 0.45)
	u.ready.connect(func() -> void:
		u.self_modulate.a = 0.0
		if u.montura:
			u.montura.hide())


func _color_heroe(u: Unidad) -> Color:
	return Color(u.FICHAS[u.get_meta("id_heroe")][6])


func _subida(p: Vector2) -> float:
	var c := (Vector2i(p) / PASO_ALTURAS).clamp(Vector2i.ZERO, _alturas.get_size() - Vector2i.ONE)
	return _alturas.get_pixelv(c).r8


func _preparar_cimas() -> void:
	var llano := Image.create_empty(_alturas.get_width(), _alturas.get_height(), false, Image.FORMAT_L8)
	var tribu := llano.duplicate() as Image
	# En la selva 2 el rio es hondo: nadie lo cruza.
	var rio: Image = (load(carpeta + "agua.png") as Texture2D).get_image() if ResourceLoader.exists(carpeta + "agua.png") else null
	for y in llano.get_height():
		for x in llano.get_width():
			if rio and rio.get_pixel(x, y).r > 0.5:
				continue
			var p := Vector2(x, y) * PASO_ALTURAS + Vector2.ONE * (PASO_ALTURAS / 2)
			var bajo := _subida(p) <= SUBIDA_LLANO
			if bajo:
				llano.set_pixel(x, y, Color.WHITE)
			if (bajo or _despejada(p)) and not _junto_a_pared(x, y):
				tribu.set_pixel(x, y, Color.WHITE)
	_terreno = Terreno.new(llano)
	_terreno.rompe = true
	_tribu = Terreno.new(tribu)


## Las cuatro mesetas entre caminos de modelar_mapa.py, con sus rampas. Las demas tienen bosque.
func _despejada(p: Vector2) -> bool:
	if _cimas.has_area():
		return _cimas.has_point(p)
	return p.x > 375 and p.y > 250 and p.y < 1062 and p.x + p.y < 2937


## Una franja a cada lado de las paredes: asi solo se cambia de altura por las rampas.
func _junto_a_pared(x: int, y: int) -> bool:
	var alto := _alturas.get_pixel(x, y).r8
	for v in range(maxi(y - 1, 0), mini(y + 2, _alturas.get_height())):
		for h in range(maxi(x - 1, 0), mini(x + 2, _alturas.get_width())):
			if absi(_alturas.get_pixel(h, v).r8 - alto) > ESCALON:
				return true
	return false


## En una meseta despejada o subiendo por su rampa: fuera del alcance de los dinosaurios que van a pie.
func _en_cima(p: Vector2) -> bool:
	return _tribu != null and limites().has_point(p) and _despejada(p) and _subida(p) > SUBIDA_LLANO


func _en_rampa(p: Vector2) -> bool:
	return _en_cima(p) and _subida(p) < SUBIDA_MESETA


func _misma_altura(a: Vector2, b: Vector2) -> bool:
	return _en_cima(a) == _en_cima(b)


func _se_pisa(p: Vector2) -> bool:
	return _en_cima(p) or (_terreno.se_pisa(p) if _terreno else _subida(p) <= SUBIDA_LLANO)


func _visto(p: Vector2) -> Vector2:
	return p - Vector2(0, _subida(p) * Figura.ESCALA)


## Un poco transparente, para que no parezca ya construido.
func _dibujar_previa(centro: Vector2, i: Variant) -> void:
	var listo := Figura._preparar(CAMPAMENTOS[i] if i is int else OBRAS[i])
	var dibujo: Texture2D = listo.dibujos.get_frame_texture("reposo_0", 0)
	suelo.draw_texture_rect(dibujo, Rect2(centro - listo.apoyo * Figura.ESCALA, dibujo.get_size() * Figura.ESCALA), false, Color(1, 1, 1, 0.8))


## El punto del mapa que se ve en un sitio de la pantalla. Si hay varios, el de delante, que es el que tapa a los demas.
func _pisado(visto: Vector2) -> Vector2:
	if not _terreno:
		return visto
	if _tribu:
		var cima := visto + Vector2(0, SUBIDA_MESETA * Figura.ESCALA)
		if _en_cima(cima) and not _en_rampa(cima):
			return cima
	for y in range(SUBIDA_MAXIMA, 0, -1):
		if _subida(visto + Vector2(0, y)) * Figura.ESCALA >= y - 0.5:
			return visto + Vector2(0, y)
	return visto


func _punto_raton() -> Vector2:
	return _pisado(super())


func _en_mapa(evento: InputEventMouse) -> Vector2:
	return _pisado(super(evento))


## Las flechas de la hoguera y de las torretas salen de lo alto y bajan hasta el cuerpo de su blanco. Las de las tropas las lleva
## proyectiles.gd.
func _alzar_disparos(delta: float) -> void:
	for e: Edificio in edificios.get_children():
		if e.tipo not in ["hoguera", "torreta"]:
			continue
		for flecha: Node in e.get_children():
			if "alzada" in flecha and is_instance_valid(flecha.objetivo):
				# Tanto como le queda de camino: asi llega justo a la altura del golpe.
				var falta: float = flecha.global_position.distance_to(flecha.objetivo.global_position)
				var paso: float = flecha.VELOCIDAD * delta
				flecha.alzada = lerpf(flecha.alzada, flecha.objetivo.alto_golpe(), clampf(paso / maxf(falta, paso + 0.01), 0.0, 1.0))


## Los reclutas esperan donde siempre, delante de las chozas, aunque ahora la tribu tambien pueda quedarse entre ellas.
func _frente() -> Vector2:
	var p := super()
	var hacia := claro.direction_to(p)
	while _en_claro(p, 36.0):
		p += hacia * 6.0
	return p


## La tribu anda y se queda por todo el poblado, menos encima de la hoguera y de las chozas. Las murallas ya cuentan en _tribu.
func _en_choza(p: Vector2, radio: float) -> bool:
	for e: Edificio in edificios.get_children():
		if e.vida > 0 and not (obras and obras.es_obra(e)) and e.position.distance_to(p) < e.datos.radio + radio:
			return true
	return false


## El grupo entero debe caber sobre la misma superficie.
func _pega_en(e: Escuadron, p: Vector2, estorbos: Array) -> String:
	var radio := _radio_de(e)
	var arriba := _en_cima(p)
	for punto in _huecos(e, p, e.giro):
		if not Rect2(Vector2.ZERO, _tamano).grow(-radio).has_point(punto):
			return "Busca un sitio dentro del mapa"
		if _en_choza(punto, radio):
			return "Deja libre la choza"
		if not _se_pisa(punto) or _en_cima(punto) != arriba:
			return "Busca un terreno llano"
		if _en_rampa(punto):
			return "Deja libre la rampa"
		if obras and obras.en_puerta(punto, radio):
			return "Deja libre la puerta"
		if _ocupado(punto, radio, estorbos):
			return "Busca un sitio libre"
		if _tribu:
			for i in 8:
				var borde := punto + Vector2.RIGHT.rotated(i * TAU / 8) * radio
				if not _tribu.se_pisa(borde) or _en_cima(borde) != arriba:
					return "Deja espacio junto al borde"
	return ""


func empezar() -> void:
	if not ui.activa:
		super()
		return
	if ensayo or ui.fin or not ui.puede_adelantar or cartas.eleccion.visible or cartas.apuntando != "":
		return
	if get_tree().get_node_count_in_group("enemigos") == 0:
		return
	# Solo se activa la nueva manada. Se mantienen los ataques, bajas y ordenes en curso.
	var desde := _unidades.get_child_count()
	ui.ronda += 1
	_adelantadas += 1
	_preparar_oleada()
	_apuntar_oleada(desde)
	for i in range(desde, _unidades.get_child_count()):
		var enemigo: Unidad = _unidades.get_child(i)
		enemigo.activa = true
	ui.actualizar("¡Llega otra manada!")
	anuncio.momento("inicio")


func _anunciar(momento: String) -> void:
	super(momento)
	anuncio.momento(momento)


func prevision(n: int) -> Array:
	return manadas.planes[n] if manadas else _valle[n]


func plan_final() -> Array:
	var filas := []
	for i in 3:
		var camino: int = sorteos[FASE_JEFA][i]
		var texto := "Sarka" if i == 0 else "%d raptores a los %d s y cada %d s" % [RAPTORES_POR_LADO, PRIMERA_LLAMADA, ENTRE_LLAMADAS]
		filas.append({"camino": camino, "texto": "%s · %s" % [nombres_rutas[camino], texto]})
	return filas


func _plan_valle(n: int) -> Array:
	var datos: Array = OLEADAS[n - 1]
	var cantidad: int = datos[2].size()
	var filas := []
	for j in cantidad:
		var camino: int = sorteos[n][j]
		var nombre: String = nombres_rutas[camino]
		if n in Manadas.AVALANCHAS:
			filas.append(Manadas.avalancha(n, camino, Manadas.AVALANCHAS[n], nombre))
			continue
		var partes := PackedStringArray()
		var cuentas := {}
		for i in range(j, datos[0] + datos[1], cantidad):
			var tipo := "raptores"
			if i >= datos[0]:
				tipo = "Cuerno Rojo" if n == RONDA_CUERNO and i == datos[0] else "triceratops"
			elif _vuela(n, i, cantidad):
				tipo = "pterodáctilos"
			cuentas[tipo] = cuentas.get(tipo, 0) + 1
		for tipo: String in cuentas:
			partes.append("%d %s" % [cuentas[tipo], tipo])
		filas.append({"camino": camino, "texto": "%s · %s" % [nombre, " · ".join(partes)]})
	return filas


func _vuela(n: int, i: int, cantidad: int) -> bool:
	return n >= RONDA_PTERODACTILO and (i / cantidad + i % cantidad) % 3 == 0


func _preparar_oleada() -> void:
	# No se puede saltar la eleccion de carta, y la jefa llega sola.
	ui.puede_adelantar = ui.ronda < FASE_JEFA - 1 and not cartas.RONDAS.has(ui.ronda)
	if ui.puede_adelantar:
		_adelantar_jefe(ui.ronda + 1)
	if manadas and not ensayo:
		manadas.lanzar(ui.ronda)
	elif not ensayo and ui.ronda in Manadas.AVALANCHAS:
		Manadas.lanzar_filas(self, prevision(ui.ronda))
	elif ui.ronda == FASE_JEFA:
		_llegar_jefa()
	elif not ensayo:
		var datos: Array = OLEADAS[ui.ronda - 1]
		var entradas := prevision(ui.ronda).map(func(f): return f.camino)
		for i in datos[0] + datos[1]:
			_llegar("triceratops" if i >= datos[0] else "velocirraptor", i, entradas)
	else:
		super()


## Un jefe: con nombre, su vida encima y un dibujo hecho a su tamano. Nunca se estira el de otro.
func _destacar(u: Unidad, nombre: String, vida: int) -> void:
	_jefe = u
	u.set_meta("nombre", nombre)
	u.datos = u.datos.duplicate()
	u.datos.vida = roundi(vida * nivel.vida)
	u.vida = u.datos.vida


func _radio_de(e: Escuadron) -> float:
	return RADIOS.get(e.heroe, super(e))

func _llegar_jefa() -> void:
	_tiempo_refuerzos = PRIMERA_LLAMADA
	var ruta: Array[Vector2] = []
	var entrada: int = sorteos[FASE_JEFA][0]
	ruta.assign(rutas[entrada])
	var salida: Vector2 = ruta.pop_front()
	var matriarca := _enemigo("velocirraptor", salida, ruta, "sarka")
	matriarca.puede_correr = true
	matriarca.set_meta("ruta", entrada)
	matriarca.set_meta("retrato", ui.FILA_MATRIARCA)
	matriarca.set_meta("rango", "Jefa final")
	_destacar(matriarca, "Sarka, la Matriarca", 8000)
	matriarca.datos.velocidad = 1.2
	matriarca.datos.dano = 60


## La primera tanda sale aunque nadie haya herido a Sarka. Al caer, solo quedan los que ya salieron.
func _refuerzos_finales(delta: float) -> void:
	if not is_instance_valid(_jefe) or _jefe.vida <= 0 or ui.fin:
		return
	_tiempo_refuerzos -= delta
	if _tiempo_refuerzos > 0:
		return
	_tiempo_refuerzos += ENTRE_LLAMADAS
	var laterales: Array = sorteos[FASE_JEFA].slice(1)
	for camino in laterales:
		for i in RAPTORES_POR_LADO:
			var u := _formar("velocirraptor", i, [camino], RAPTORES_POR_LADO, 0, false)
			u.demora = i * Manadas.PASO_RAPTOR
			u.activa = true
	if not Relato.oleadas.is_empty() and Relato.oleadas[-1].ronda == FASE_JEFA:
		Relato.oleadas[-1].raptores += 2 * RAPTORES_POR_LADO
		for camino in laterales:
			Relato.oleadas[-1].caminos[camino] = true


## En manada: varias filas a lo ancho del sendero. Cada dinosaurio sigue su propia linea, paralela a la del centro.
## Cuerno Rojo va solo, por el centro.
func _llegar(tipo: String, i: int, caminos: Array) -> void:
	var oleada: Array = OLEADAS[ui.ronda - 1]
	var es_cuerno: bool = ui.ronda == RONDA_CUERNO and tipo == "triceratops" and i == oleada[0] and not ensayo
	# En el valle se alternan las columnas para que los voladores salgan por varios caminos.
	var vuelo: bool = not ensayo and tipo == "velocirraptor" and _vuela(ui.ronda, i, caminos.size())
	var u := _formar(tipo, i, caminos, oleada[0], oleada[1], es_cuerno, "pterodactilo" if vuelo else "")
	if vuelo:
		Manadas.aplicar_variante(u, "cazador", nivel)


func _formar(tipo: String, i: int, caminos: Array, pequenos: int, grandes: int, es_cuerno: bool, aspecto := "") -> Unidad:
	var camino: Array = rutas[caminos[i % caminos.size()]]
	var k: int = i / caminos.size()
	var fila := k / POR_FILA
	var sitio: Vector2 = DESORDEN[(k + fila * 2) % POR_FILA]
	var lado := (sitio.x - (POR_FILA - 1) / 2.0) * ENTRE_COLUMNAS + sin(i * 2.4) * 4.0
	var atras := fila * ENTRE_FILAS + sitio.y
	if tipo == "triceratops":
		var delante := 0.0
		if i >= pequenos and not ensayo:
			k = (i - pequenos) / caminos.size()
			delante = ceilf(float(pequenos) / caminos.size() / POR_FILA) * ENTRE_FILAS + 20.0 if pequenos else 0.0
		lado = 0.0 if es_cuerno else (k % 2 - 0.5) * ENTRE_GRANDES.y
		atras = delante + k / 2 * ENTRE_GRANDES.x + k % 2 * 16.0
	if not ensayo and (manadas or ui.ronda in Manadas.AVALANCHAS):
		# La demora marca la salida en la selva y en las avalanchas del valle. Conservamos la columna de cada animal.
		atras = 0.0
	var ruta: Array[Vector2] = []
	for n in camino.size():
		var avance: Vector2 = camino[maxi(n - 1, 0)].direction_to(camino[mini(n + 1, camino.size() - 1)])
		# Al llegar al poblado se juntan hacia la hoguera.
		ruta.append(camino[n] + avance.orthogonal() * lado * clampf((camino.size() - 1 - n) / 6.0, 0.0, 1.0))
	var salida: Vector2 = ruta.pop_front()
	var fuera := ruta[0].direction_to(salida)
	var enemigo := _enemigo(tipo, salida + fuera * atras, ruta, "cuerno_rojo" if es_cuerno else aspecto)
	enemigo.puede_correr = true
	if nivel.has("ritmo"):
		enemigo.datos = enemigo.datos.duplicate()
		enemigo.datos.carrera = 134.0 * nivel.ritmo
	enemigo.set_meta("ruta", caminos[i % caminos.size()])
	# En oleadas mixtas todos mantienen el mismo paso sin cambiar los datos compartidos.
	if ui.ronda == FASE_JEFA:
		return enemigo
	if pequenos > 0 and grandes > 0:
		enemigo.datos = enemigo.datos.duplicate()
		enemigo.datos.velocidad = VELOCIDAD_MANADA
	if es_cuerno:
		_destacar(enemigo, "Cuerno Rojo", 800)
		enemigo.set_meta("rango", "Minijefe")
		enemigo.datos.multiplicador_embestida = 3
	return enemigo


func _ganar_oleada() -> void:
	if ensayo or ui.ronda < FASE_JEFA:
		super()
		_adelantar_jefe(ui.ronda)
		return
	_vencer()


func _terminar(texto: String) -> void:
	_adelantadas = 0
	ui.puede_adelantar = false
	super(texto)


## Los dibujos de un jefe, del pterodactilo, del gallimimus, del anquilosaurio y del paquicefalosaurio se cargan en segundo plano antes de que lleguen, para que no den un tiron.
func _adelantar_jefe(ronda: int) -> void:
	var llegan := {"cuerno_rojo": RONDA_CUERNO, "pterodactilo": RONDA_PTERODACTILO, "gallimimus": RONDA_GALLIMIMUS, "anquilosaurio": RONDA_ANQUILOSAURIO, "paquicefalosaurio": RONDA_PAQUICEFALOSAURIO, "sarka": FASE_JEFA}
	for cual: String in llegan:
		if llegan[cual] == ronda:
			Figura.adelantar(FIGURAS[cual])


## El suelo con sus arboles y rocas, reducido para el minimapa a los pixeles de la interfaz.
func _mapa_pequeno() -> Image:
	var foto: Image = $Mapa.texture.get_image()
	foto.convert(Image.FORMAT_RGBA8)
	if obras:
		obras.leer_agua(foto)
	for p in _mundo.get_children():
		if p is Sprite2D:
			var pieza: Image = p.texture.get_image()
			pieza.convert(Image.FORMAT_RGBA8)
			foto.blend_rect(pieza, Rect2i(Vector2i.ZERO, pieza.get_size()), Vector2i(p.position / Figura.ESCALA + p.offset))
	foto.convert(Image.FORMAT_RGB8)      # el suelo marca el agua con la transparencia
	foto.resize(int(_minimapa.size.x) / 2, int(_minimapa.size.y) / 2, Image.INTERPOLATE_TRILINEAR)
	return foto

func limites() -> Rect2:
	return Rect2(Vector2.ZERO, _tamano)


func dentro_del_mapa(p: Vector2, margen := 0.0) -> bool:
	return Rect2(Vector2.ZERO, _tamano).grow(-margen).has_point(p) and (margen == 0 or _se_pisa(p))


## Se puede pulsar en los pies, como siempre, o en el cuerpo. Si hay varios, gana el que esta delante.
func _tropa_en(p: Vector2) -> Unidad:
	var visto := _visto(p) if _terreno else p
	var mejor: Unidad = null
	for u: Unidad in _unidades.get_children():
		if u.vida > 0 and (u.position.distance_to(p) <= u.datos.radio or _cuerpo(u).has_point(visto)):
			if mejor == null or u.position.y > mejor.position.y:
				mejor = u
	return mejor


func _edificio_en(p: Vector2) -> Edificio:
	for e: Edificio in edificios.get_children():
		if e.vida > 0 and _cuerpo(e).has_point(_visto(p) if _terreno else p):
			return e
	return super(p)


func _cuerpo(u: Unidad) -> Rect2:
	var medio: float = PLANTA.x * 0.4 if u.tipo in ["campamento", "lena", "trueque", "trampero", "explorador"] else u.datos.radio * 0.8
	var alto := _alto(u)
	return Rect2(_pies(u) - Vector2(medio, alto) - u.medio_largo, Vector2(medio * 2, alto) + u.medio_largo * 2)


## Quien vuela se ve por encima del suelo que tiene debajo.
func _alto(u: Unidad) -> float:
	return _talla(u) + (u.get_meta("figura").vuelo * Figura.ESCALA if u.volador else 0.0)


func _talla(u: Unidad) -> float:
	if u.has_meta("invocado"):
		return ALTO_LOBO
	return ALTOS_HEROE.get(u.get_meta("id_heroe", ""), ALTOS.get(_que_es(u), u.datos.radio)) + (4.0 * u.mejoras[0] if u.tipo == "torreta" else 0.0)


## Donde se ven los pies: en una meseta, mas arriba.
func _pies(u: Unidad) -> Vector2:
	return _visto(u.position)


func _huella(p: Vector2) -> Rect2:
	return Rect2(p - Vector2(PLANTA.x / 2, PLANTA.y * 0.56), PLANTA)

func _dibujar_aros() -> void:
	for u: Unidad in _unidades.get_children():
		if u.vida > 0 and u.has_meta("id_heroe"):
			_aros.draw_arc(_pies(u), u.datos.radio + 5, 0, TAU, 32, _color_heroe(u), 2)
		if u.vida > 0 and _elegida(u):
			var color := Color("9dff8a") if u.datos.aliado else Color("ff7a5c")
			_aros.draw_circle(_pies(u), u.datos.radio + 2, Color(color, 0.22))
			_aros.draw_arc(_pies(u), u.datos.radio + 2, 0, TAU, 32, Piezas.TINTA, 5)
			_aros.draw_arc(_pies(u), u.datos.radio + 2, 0, TAU, 32, color, 3)


## Como en prueba.gd, pero con la barra encima de la cabeza y sin los aros, que van bajo los pies.
func _dibujar_vidas() -> void:
	_ordenes.dibujar(_vidas)
	if obras:
		obras.dibujar(_vidas)
	for u: Unidad in _unidades.get_children() + edificios.get_children():
		if u == _jefe and u.vida > 0:
			_dibujar_jefe(u)
			continue
		# Lo que le han quitado con algo que aun va por el aire no baja hasta que llega.
		var vida: float = maxf(0.0, u.vida) + (u.figuras[0].pendiente if u.figuras else 0.0)
		if u != hoguera and (vida <= 0 or vida >= u.datos.vida):
			continue
		var ancho: float = u.datos.radio * 1.4 + u.medio_largo.x
		var esquina := (_pies(u) - Vector2(ancho / 2, _alto(u) + 7 + u.medio_largo.y)).round()
		_vidas.draw_rect(Rect2(esquina - Vector2.ONE, Vector2(ancho + 2, 4)), Color("1d1520"))
		_vidas.draw_rect(Rect2(esquina, Vector2(ancho * vida / u.datos.vida, 2)), Color("7fd15a") if u.datos.aliado else Color("e0533d"))
	if ui.activa or ui.fin:
		return
	if not construccion.informe.visible:
		return
	var entradas := prevision(ui.ronda).map(func(f): return f.camino)
	var pulso := 0.5 - 0.5 * cos(TAU * Time.get_ticks_msec() / 1200.0)
	for i: int in entradas:
		var ruta: Array = rutas[i]
		var hacia: Vector2 = ruta[5].direction_to(ruta[7])
		_dibujar_huella(_visto(ruta[6]), hacia, pulso)


## Aviso de la proxima oleada. Los tres dedos apuntan hacia el poblado.
const HUELLA := [
	Vector2(-17, -4), Vector2(-13, -9), Vector2(-5, -12),
	Vector2(6, -15), Vector2(13, -14), Vector2(2, -6),
	Vector2(15, -3), Vector2(21, 0), Vector2(15, 3),
	Vector2(2, 6), Vector2(13, 14), Vector2(6, 15),
	Vector2(-5, 12), Vector2(-13, 9), Vector2(-17, 4), Vector2(-17, -4)
]


func _dibujar_huella(pie: Vector2, hacia: Vector2, pulso: float) -> void:
	var escala := clampf(1.0 / $Camara.zoom.x, 0.85, 1.6)
	var centro := pie + Vector2.UP * (24.0 + 5.0 * pulso) * escala
	_vidas.draw_set_transform(pie, 0, Vector2(1, 0.26) * escala)
	_vidas.draw_circle(Vector2.ZERO, 15.0 - 2.0 * pulso, Color("24161399"))
	_vidas.draw_set_transform(centro, hacia.angle(), Vector2.ONE * escala * (0.94 + 0.12 * pulso))
	for radio in range(31, 15, -3):
		_vidas.draw_circle(Vector2.ZERO, radio, Color(1, 0.15, 0.04, 0.025 + pulso * 0.045))
	_vidas.draw_colored_polygon(HUELLA, Color("e74722").lerp(Color("ff8136"), pulso))
	_vidas.draw_polyline(HUELLA, Color("451719"), 3.0, true)
	_vidas.draw_polyline([Vector2(-13, -3), Vector2(-10, -6), Vector2(-4, -8), Vector2(3, -11)], Color("ffe198"), 2.0, true)
	_vidas.draw_set_transform(Vector2.ZERO)


func _dibujar_jefe(u: Unidad) -> void:
	var escala: float = 1.0 / $Camara.zoom.x
	_vidas.draw_set_transform(_pies(u) - Vector2(0, _alto(u) + 12 * escala), 0, Vector2.ONE * escala)
	var ancho := 230 if u.tipo == "velocirraptor" else 180
	var caja := Rect2(-ancho / 2.0, -46, ancho, 54)
	_vidas.draw_style_box(Piezas.estilo("fila"), caja)
	_vidas.draw_string_outline(Piezas.TITULOS, Vector2(caja.position.x, -23), u.get_meta("nombre"), HORIZONTAL_ALIGNMENT_CENTER, ancho, 17, 4, Piezas.TINTA)
	_vidas.draw_string(Piezas.TITULOS, Vector2(caja.position.x, -23), u.get_meta("nombre"), HORIZONTAL_ALIGNMENT_CENTER, ancho, 17, Piezas.CREMA)
	ui._barra(_vidas, Rect2(caja.position.x + 16, -14, ancho - 32, 8), u.vida / u.datos.vida, Color("d63830"))
	_vidas.draw_set_transform(Vector2.ZERO)

