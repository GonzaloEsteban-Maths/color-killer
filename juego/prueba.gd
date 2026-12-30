extends Node2D
## Una partida por oleadas: levantar el poblado, desplegar escuadrones y proteger la gran hoguera.

## [velocirraptores, triceratops, entradas]. Provisional: solo usa los dos dinosaurios ya dibujados.
const OLEADAS := [
	[4, 0, [0]], [7, 0, [1]], [10, 0, [0, 1]], [10, 1, [2]], [15, 1, [0, 2]],
	[18, 2, [1, 2]], [24, 2, [0, 1, 2]], [26, 4, [0, 1, 2]], [34, 5, [0, 1, 2]], [45, 8, [0, 1, 2]],
	[48, 9, [0,1,2]], [52, 10, [0,1,2]], [56, 11, [0,1,2]], [60, 12, [0,1,2]], [42, 8, [0,1,2]],
]
var _adelantadas := 0
## Sitio reservado para cada campamento, en el mismo orden que las tarjetas de construccion.
## Se cuenta desde la hoguera.
const SITIOS := [Vector2(-60, -53), Vector2(26, -59), Vector2(79, 3), Vector2(10, 61), Vector2(-70, 26)]

## Cuantas veces mas deprisa que en combate van las tropas entre oleadas: prepararse no es esperar.
const PRISA := 3.0
## Y en combate, lo que se aligeran las tropas para que los refuerzos lleguen a tiempo. Solo el paso: pegan igual.
const PRISA_COMBATE := 1.35

## A esta distancia de un camino, un grupo cuenta como que lo defiende.
const DEFENDIDO := 150.0

## Lo que cambia de un nivel a otro: donde esta la hoguera, el claro y los caminos.
var nivel := Niveles.actual()
var claro: Vector2 = nivel.mapa.centro
var zonas: Array = nivel.mapa.zonas
var rutas: Array = nivel.mapa.rutas
## Los sitios de los campamentos de este mapa, y lo que mide el circulo de su «+».
var sitios: Array = SITIOS
var radio_sitio := 18.0
## La madera y lo que se construye con ella: obras.gd. Nada, si en este mapa no hay madera.
var obras

var cartas := preload("res://juego/bendiciones.gd").new()
var jefa: Unidad
var llamada := 0.0
var hoguera: Edificio
## Combate suelto del modo desarrollador: ni avanza de oleada ni cuenta las bajas.
var ensayo := false
## Como se manda a la tribu: elegir, mover, atacar y girar. Es igual entre oleadas y en combate.
const Ordenes := preload("res://juego/ordenes.gd")
var _ordenes: Ordenes
## El menu del poblado: sale en el mapa, junto a un «+» o una choza.
var menu := preload("res://juego/menu_mapa.gd").new()
## El «+» en el que se ha abierto, o -1.
var _sitio_menu := -1
var construccion
## Donde esta el raton en la ventana.
var _raton := Vector2.ZERO
## El final, pintado en la pared de la cueva.
var mural := preload("res://juego/mural.gd").new()

@onready var ui = $Interfaz
@onready var _unidades: Node2D = $Unidades
@onready var _vidas: Node2D = $Vidas
@onready var suelo: Node2D = $Parcelas
@onready var edificios: Node2D = $Edificios

func _ready() -> void:
	# Al jugar otra vez, que no siga sonando el final de la partida anterior.
	Sonidos.callar_anuncio()
	Relato.borrar()
	$Mapa.texture = nivel.dibujo
	# Hay mapas pintados al doble de detalle: todos ocupan lo mismo. Esos se ven mejor suavizados.
	$Mapa.scale = Vector2.ONE * 960.0 / nivel.dibujo.get_width()
	if nivel.dibujo.get_width() > 960:
		$Mapa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_vidas.draw.connect(_dibujar_vidas)
	suelo.draw.connect(_dibujar_zona)
	ui.iniciar.connect(empezar)
	_ordenes = Ordenes.new(self)
	ui.ordenes = _ordenes
	menu.preparar(self)
	ui.menu = menu
	ui.salida_pedida.connect(_elegir_nivel)
	add_child(cartas)
	ui.bendiciones = cartas
	cartas.preparar(self)
	ui.rondas = OLEADAS.size()
	ui.add_child(mural)
	mural.preparar(self)
	hoguera = Edificio.levantar("hoguera", claro)
	hoguera.caida.connect(_perder.unbind(1))
	edificios.add_child(hoguera)
	ui.hoguera = hoguera
	ui.actualizar("Construye y prepárate")
	if OS.is_debug_build():
		var panel := preload("res://juego/desarrollador.gd").new()
		add_child(panel)
		panel.preparar(self)

func _process(delta: float) -> void:
	_vidas.queue_redraw()
	_ordenes.actualizar()
	ui.bajo_raton = _tropa_en(_punto_raton()) if _raton_en_mapa() else null
	if not ui.activa:
		suelo.queue_redraw()
		_mirar_al_frente(delta)
		return
	var quedan := get_tree().get_node_count_in_group("enemigos")
	if cartas.apuntando == "":
		ui.contar_combate("Enemigos restantes   ·   %d" % quedan)
	if is_instance_valid(jefa) and jefa.vida > 0 and jefa.hielo <= 0:
		llamada -= delta
		if llamada <= 0:
			llamada += 10.0
			for i in 3:
				_enemigo("velocirraptor", jefa.position + Vector2.from_angle(i * TAU / 3) * 24, jefa.ruta).set_meta("ruta",1)
	if quedan == 0:
		_ganar_oleada()

func _premiar_oleadas() -> String:
	var cantidad := 1 + _adelantadas
	var huesos: int = ui.HUESOS_OLEADA * cantidad + ui.EXTRA_HUESOS * _adelantadas
	var carne: int = ui.CARNE_OLEADA * cantidad + ui.EXTRA_CARNE * _adelantadas
	if cartas.tiene("caza"):
		carne = roundi(carne * 1.15)
	ui.huesos += huesos
	ui.carne += carne
	var madera: int = obras.por_ronda() * cantidad if obras else 0
	ui.madera += madera
	return "+%d huesos · +%d de carne" % [huesos, carne] + (" · +%d de madera" % madera if madera else "")


func _ganar_oleada() -> void:
	if ensayo:
		_terminar("Prueba terminada")
	elif ui.ronda == OLEADAS.size():
		_vencer()
	else:
		ui.ronda += 1
		_anunciar("superada")
		_terminar("¡Victoria! " + _premiar_oleadas())
		if cartas.RONDAS.has(ui.ronda - 1):
			cartas.ofrecer(ui.ronda - 1)

func _anunciar(momento: String) -> void:
	ui.musica.cambiar("oleada" if momento == "inicio" else "gestion", momento)

func _vencer() -> void:
	_anunciar("victoria")
	ui.fin = true
	_terminar("¡Victoria! " + _premiar_oleadas())
	mural.contar(true)

func _perder() -> void:
	_anunciar("derrota")
	ui.fin = true
	Relato.final = _que_falto()
	_terminar("Derrota: se apagó la hoguera")
	mural.contar(false)

## Como estaba todo al apagarse la hoguera.
func _que_falto() -> Dictionary:
	var vida := 0.0
	var enemigos := get_tree().get_nodes_in_group("enemigos")
	for u: Unidad in enemigos:
		vida += u.vida
	var en_reserva := _escuadrones().filter(func(e: Escuadron) -> bool: return not e.caido and not e.desplegado()).size()
	var camino := Relato.brecha()
	return {"quedan": enemigos.size(), "vida": vida, "carne": ui.carne, "reserva": en_reserva,
		"camino": camino, "sin_defensa": camino >= 0 and not _defendido(camino)}

## Si algun grupo tenia su puesto cerca de ese camino.
func _defendido(camino: int) -> bool:
	var puestos := _escuadrones().filter(func(e: Escuadron) -> bool: return e.puesto != Vector2.INF).map(func(e: Escuadron) -> Vector2: return e.puesto)
	puestos.append_array(cartas.heroes.values().map(func(e: Escuadron) -> Vector2: return e.puesto))
	for p: Vector2 in puestos:
		if rutas[camino].any(func(punto: Vector2) -> bool: return punto.distance_to(p) < DEFENDIDO):
			return true
	return false

## Cierra el menu del poblado, pero no suelta a los escuadrones elegidos.
func _cerrar_menu() -> void:
	if construccion:
		construccion.pendiente = null
	menu.hide()
	ui.edificio = null
	ui.mirado = null
	_sitio_menu = -1

func _cancelar() -> void:
	_cerrar_menu()
	_ordenes.soltar()
	cartas.apuntando = ""
	ui.actualizar("Prepara tus defensas")

## Entre oleadas abre el menu de la choza. La hoguera, y todo en combate, solo ensena como esta.
func _elegir_edificio(e: Edificio) -> void:
	_cerrar_menu()
	_ordenes.soltar()
	ui.mirado = e
	if ui.activa or ui.fin or e == hoguera:
		return
	var donde := func() -> Rect2: return get_canvas_transform() * _cuerpo(e)
	if e.tipo == "explorador":
		ui.edificio = e
		menu._abrir(donde, construccion.opciones_explorador.bind(e))
		ui.actualizar("El informe aparece al cerrar el menú")
	elif obras and e.tipo in obras.CHOZAS:
		ui.edificio = e
		menu.servicio(donde, e)
		ui.actualizar(obras.CHOZAS[e.tipo].detalle)
	elif e.tipo == "lena":
		ui.edificio = e
		menu.lena(donde, e)
		ui.actualizar("Construye con madera o mejora la choza")
	elif e.tipo != "campamento":
		ui.edificio = e
		menu.obra(donde, e)
		ui.actualizar("Prepara tus defensas")
	else:
		ui.edificio = e
		menu.choza(donde, e)
		ui.actualizar("Recluta y mejora con carne")

## Si el menu abierto es el de ese edificio.
func _menu_de(e: Edificio) -> bool:
	return menu.visible and _sitio_menu < 0 and ui.edificio == e

func _subir_nivel() -> void:
	var e: Edificio = ui.edificio
	if ui.activa or ui.fin or not is_instance_valid(e) or e.vida <= 0:
		return
	var precio := e.coste_nivel()
	if precio < 0 or ui.carne < precio:
		return
	ui.carne -= precio
	e.subir_nivel()
	Sonidos.sonar(get_tree(), "construir")
	var cabe := _presentar(e.escuadrones[-1])
	_actualizar_poblado()
	ui.actualizar("Escuadrón listo · Elígelo y muévelo con clic derecho" if cabe else "No cabe junto al poblado · Espera en su choza")

## Un escuadron caido se vuelve a comprar por la mitad. Sale de su choza y vuelve a su puesto o, si se lo han quitado, al lado.
func _reponer(e: Escuadron) -> void:
	var precio: int = ui.precio_reponer(e.campamento.indice)
	if ui.activa or ui.fin or not e.caido or ui.carne < precio:
		return
	ui.carne -= precio
	e.caido = false
	Sonidos.sonar(get_tree(), "desplegar")
	var sitio := _sitio_cercano(e, e.puesto, 600.0) if e.puesto.is_finite() else Vector2.INF
	if sitio.is_finite():
		_salir(e, sitio)
	else:
		_presentar(e)
	ui.actualizar("Escuadrón recuperado")

func _mejorar(cual: int) -> void:
	var e: Edificio = ui.edificio
	if ui.activa or ui.fin or not is_instance_valid(e) or e.vida <= 0:
		return
	var precio: int = ui.precio_mejora(e.mejoras[cual])
	if e.mejoras[cual] >= Edificio.MEJORA_MAX or ui.carne < precio:
		return
	ui.carne -= precio
	e.mejoras[cual] += 1
	Sonidos.sonar(get_tree(), "mejorar")
	Efectos.avisar("mejorar", e.tipo, e.position)
	if e.has_meta("figura"):
		e.get_meta("figura").brillar()
	_renovar_aliados()
	ui.actualizar("Tropas mejoradas")

## Va en _input para enterarse aunque el recuadro acabe encima de un panel.
func _input(evento: InputEvent) -> void:
	if evento is InputEventMouse:
		_raton = evento.position
	if _ordenes.arrastre(evento):
		get_viewport().set_input_as_handled()

func _unhandled_input(evento: InputEvent) -> void:
	if cartas.eleccion.visible:
		return
	var derecho: bool = evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_RIGHT
	if cartas.apuntando != "":
		if evento.is_action_pressed("ui_cancel") or derecho:
			cartas.dejar()
			get_viewport().set_input_as_handled()
		elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT and _raton_en_mapa():
			cartas.aplicar(_en_mapa(evento))
		return
	if (construccion and construccion.entrada(evento)) or _atajo(evento) or obras and obras.entrada(evento):
		get_viewport().set_input_as_handled()
		return
	if _ordenes.pulsar(evento):
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("girar"):
		_ordenes.girar(-1 if Input.is_key_pressed(KEY_SHIFT) else 1)
	elif derecho and menu.visible:
		_cerrar_menu()
	# Si no hay nada que soltar, Esc abre los ajustes (ajustes.gd).
	elif evento.is_action_pressed("ui_cancel") and (menu.visible or ui.mirado != null or not _ordenes.seleccion.is_empty()):
		if menu.visible:
			_cerrar_menu()
		else:
			_cancelar()
		get_viewport().set_input_as_handled()

func _punto_raton() -> Vector2:
	return get_canvas_transform().affine_inverse() * _raton

func limites() -> Rect2:
	return Rect2(0, 0, 960, 540)

func dentro_del_mapa(p: Vector2, margen := 0.0) -> bool:
	return Rect2(0, 0, 960, 540).grow(-margen).has_point(p)

func _raton_en_mapa() -> bool:
	return ui.en_mapa(_raton)

func _tropa_en(p: Vector2) -> Unidad:
	for u: Unidad in _unidades.get_children():
		if u.vida > 0 and u.position.distance_to(p) <= u.datos.radio:
			return u
	return null

func _en_mapa(evento: InputEventMouse) -> Vector2:
	return get_canvas_transform().affine_inverse() * evento.position

## Un clic elige lo que haya debajo. En una tropa, su escuadron entero; con Mayusculas, se suma a los elegidos.
func _pinchar(p: Vector2, sumar := false) -> void:
	var sitio := _sitio_en(p)
	if sitio >= 0:
		_abrir_menu(sitio)
		return
	var u := _tropa_en(p)
	var e := _grupo_de(u) if u else null
	if e:
		_cerrar_menu()
		_ordenes.elegir([e], sumar)
		return
	if sumar:
		return
	var edificio := null if u else _edificio_en(p)
	if edificio and not _menu_de(edificio):
		_elegir_edificio(edificio)
		return
	_cancelar()
	ui.mirado = u

func _edificio_en(p: Vector2) -> Edificio:
	for e: Edificio in edificios.get_children():
		if e.vida > 0 and (p.distance_to(claro) < e.datos.radio if e == hoguera else _huella_de(e).has_point(p)):
			return e
	return null

## Lo que ocupa un edificio en el suelo. visto: si se quiere donde se ve.
func _huella_de(e: Edificio, visto := false) -> Rect2:
	var p := _visto(e.position) if visto else e.position
	return obras.hueco_de(e, p) if obras and obras.es_obra(e) else _huella(p)

## Lo que ocupa un campamento: 3 x 3 casillas.
func _huella(p: Vector2) -> Rect2:
	return Rect2(p - Vector2(18, 18), Vector2(36, 36))

func _en_claro(p: Vector2, radio: float) -> bool:
	for zona in zonas:
		if Geometry2D.is_point_in_polygon(p, PackedVector2Array(zona)):
			return true
		for i in zona.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, zona[i-1], zona[i])) < radio:
				return true
	return false

## El «+» libre que hay en ese punto, o -1. Durante la oleada no se construye.
func _sitio_en(p: Vector2) -> int:
	if construccion:
		return -1
	if ui.activa or ui.fin:
		return -1
	for n in sitios.size():
		if _sitio_libre(n) and p.distance_to(claro + sitios[n]) <= radio_sitio + 2:
			return n
	return -1

func _sitio_libre(n: int) -> bool:
	return edificios.get_children().all(func(e: Edificio) -> bool: return e.vida <= 0 or e.position != claro + sitios[n])

## Donde va un campamento comprado en el panel: su sitio de siempre o, si esta ocupado, el primero libre.
func _sitio_para(i: int) -> int:
	if i < sitios.size() and _sitio_libre(i):
		return i
	for n in sitios.size():
		if _sitio_libre(n):
			return n
	return -1

## Lo que se hace con el teclado en el poblado: los numeros eligen fila en el menu abierto, y hay teclas para construir.
func _atajo(evento: InputEvent) -> bool:
	if not evento is InputEventKey or not evento.pressed or evento.echo:
		return false
	if menu.visible:
		var n: int = evento.physical_keycode - (KEY_KP_1 if evento.physical_keycode >= KEY_KP_0 and evento.physical_keycode <= KEY_KP_9 else KEY_1)
		if n == -1 and menu._datos.size() == 10:
			n = 9
		if n >= 0 and n < 10:
			menu.pulsar(n)
			return true
	# Antes que las de construir: la F tambien mejora la torreta senalada cuando no hay nadie elegido.
	if evento.is_action_pressed("formacion") and not menu.visible and not _ordenes.seleccion.is_empty() and _ordenes.disponible():
		_ordenes.formar(-1 if evento.shift_pressed else 1)
		return true
	if evento.is_action_pressed("abrir_solar"):
		_siguiente_solar()
		return true
	return obras != null and obras.atajo(evento)

## Abre el menu del primer sitio libre; con el menu ya abierto, el del siguiente. La camara va si no se ve.
func _siguiente_solar() -> void:
	if construccion:
		construccion.abrir()
		return
	if ui.fin:
		return
	if ui.activa:
		ui.avisar("Se construye entre oleadas")
		return
	if obras and obras.con_plano() and not obras.plano.is_empty():
		ui.avisar("Antes construye o cancela el plano")
		return
	for k in range(1, sitios.size() + 1):
		var n := (_sitio_menu + k) % sitios.size()
		if not _sitio_libre(n):
			continue
		if obras:
			obras.dejar()
		if n != _sitio_menu:
			var donde := _visto(claro + sitios[n])
			if not ui.despejado().grow(-60).has_point(get_canvas_transform() * donde) and has_node("Camara"):
				$Camara.ir_a(donde)
			_abrir_menu(n)
		return
	ui.avisar("No quedan sitios libres")

func _abrir_menu(sitio: int) -> void:
	var otra_vez: bool = menu.visible and sitio == _sitio_menu
	_cancelar()
	if otra_vez:
		return
	ui.actualizar("Elige qué construir · Esc cancela")
	_sitio_menu = sitio
	var medio := Vector2.ONE * radio_sitio
	menu.construir(func() -> Rect2: return get_canvas_transform() * Rect2(_visto(claro + sitios[sitio]) - medio, medio * 2), sitio)

func _construir(i: int, sitio := -1, punto := Vector2.INF) -> void:
	var precio: int = ui.precio_choza(i)
	if ui.activa or ui.fin or ui.huesos < precio or i in ui.construidos or cartas.bloqueada(i):
		return
	if not punto.is_finite():
		if sitio < 0:
			sitio = _sitio_para(i)
		if sitio < 0 or not _sitio_libre(sitio):
			return
		punto = claro + sitios[sitio]
	var nuevo := Edificio.levantar("campamento", punto, i)
	edificios.add_child(nuevo)
	ui.huesos -= precio
	if i not in ui.desbloqueadas:
		ui.desbloqueadas.append(i)
	_actualizar_poblado()
	_elegir_edificio(nuevo)
	Sonidos.sonar(get_tree(), "construir")
	ui.actualizar("Choza lista · Recluta con carne")

## Devuelve por que no cabe ahi el escuadron, o "" si cabe. sin: escuadrones que no cuentan, porque tambien se van a mover.
func _pega_desplegar(e: Escuadron, p: Vector2, sin := []) -> String:
	return _pega_en(e, p, _estorbos(e, p, 0.0, sin))

func _pega_en(e: Escuadron, p: Vector2, estorbos: Array) -> String:
	var radio := _radio_de(e)
	for punto in _huecos(e, p, e.giro):
		if _en_claro(punto, radio) or not Rect2(0,0,960,540).grow(-radio).has_point(punto):
			return "Busca espacio fuera del claro"
		if _ocupado(punto, radio, estorbos):
			return "Busca un sitio libre"
	return ""

func _ocupado(punto: Vector2, radio: float, estorbos: Array) -> bool:
	for u: Unidad in estorbos:
		if u.puesto.distance_to(punto) < radio + u.datos.radio:
			return true
	return false

## Las unidades que podrian estorbar a un escuadron colocado a menos de esa distancia de p. Cuenta el puesto al que van.
func _estorbos(e: Escuadron, p: Vector2, lejos: float, sin: Array) -> Array:
	var ancho := 60.0
	for sitio in _huecos(e, Vector2.ZERO, 0.0):
		ancho = maxf(ancho, sitio.length())
	return _unidades.get_children().filter(func(u: Unidad) -> bool:
		var g := _grupo_de(u)
		return g != e and g not in sin and u.puesto.distance_to(p) < lejos + ancho + _radio_de(e) + u.datos.radio)

## Falso si uno de los dos puntos esta en lo alto de una meseta y el otro no.
func _misma_altura(_a: Vector2, _b: Vector2) -> bool:
	return true

## El hueco donde cabe el escuadron mas cerca de p y a su misma altura, en circulos cada vez mayores. Vector2.INF si no hay.
func _sitio_cercano(e: Escuadron, p: Vector2, lejos: float, sin := []) -> Vector2:
	var estorbos := _estorbos(e, p, lejos, sin)
	if _pega_en(e, p, estorbos).is_empty():
		return p
	var paso := 10.0 if lejos <= 150 else 16.0
	var radio := paso
	while radio <= lejos:
		var vueltas := ceili(TAU * radio / paso)
		for k in vueltas:
			var otro := p + Vector2.from_angle(k * TAU / vueltas) * radio
			if _misma_altura(p, otro) and _pega_en(e, otro, estorbos).is_empty():
				return otro
		radio += paso
	return Vector2.INF

## A la salida del poblado, entre los caminos por los que llegan.
func _frente() -> Vector2:
	var suma := Vector2.ZERO
	for ruta: Array in rutas:
		var mejor: Vector2 = ruta[0]
		for p: Vector2 in ruta:
			if absf(p.distance_to(claro) - DEFENDIDO) < absf(mejor.distance_to(claro) - DEFENDIDO):
				mejor = p
		suma += claro.direction_to(mejor)
	return claro + suma.normalized() * DEFENDIDO

## Un escuadron o un heroe recien llegado va al punto de reunion, delante del poblado. Falso si no hay sitio.
func _presentar(e: Escuadron) -> bool:
	var frente := _frente()
	e.forma = []
	e.giro = snappedf(claro.angle_to_point(frente), PI / 4)
	var sitio := _sitio_cercano(e, frente, 600.0)
	if sitio.is_finite():
		_salir(e, sitio)
	return sitio.is_finite()

func _tropas_de(e: Escuadron) -> Array[Unidad]:
	var suyas: Array[Unidad] = []
	for u: Unidad in _unidades.get_children():
		if u.vida > 0 and _grupo_de(u) == e:
			suyas.append(u)
	return suyas

## Si puede ir andando. A las mesetas despejadas de la selva se sube por sus rampas.
func _llega(u: Unidad, p: Vector2) -> bool:
	return not u.terreno or u.terreno.alcanzable(u.position, p)

## Sale de su choza (los heroes, de la hoguera) y va andando a su puesto, tambien si esta en una meseta.
func _salir(e: Escuadron, p: Vector2) -> void:
	_llevar_grupo(e, p)
	var casa := e.campamento if e.campamento else hoguera
	var radio := _radio_de(e)
	var suyas := _tropas_de(e)
	# Por la puerta, que mira hacia abajo. Si ahi hay un barranco, por el lado que se pueda.
	for hacia: Vector2 in [Vector2.DOWN, casa.position.direction_to(p), Vector2.RIGHT, Vector2.LEFT, Vector2.UP]:
		var puerta: Vector2 = casa.position + hacia * (casa.datos.radio + radio + 4)
		var sitios_puerta := range(suyas.size()).map(func(i: int) -> Vector2:
			return puerta + hacia.orthogonal() * (i - (suyas.size() - 1) * 0.5) * radio * 1.6)
		if range(suyas.size()).all(func(i: int) -> bool: return _llega(suyas[i], sitios_puerta[i])):
			for i in suyas.size():
				suyas[i].position = sitios_puerta[i]
				suyas[i].rotation = hacia.angle()
			break
	_andar(e)

## Manda a un escuadron a otro puesto entre oleadas. Va andando; si no hay camino, aparece alli.
func _mandar_grupo(e: Escuadron, p: Vector2) -> void:
	var suyas := _tropas_de(e)
	if suyas.is_empty():
		_salir(e, p)
		return
	var huecos := _huecos(e, p, e.giro)
	for i in suyas.size():
		if not _llega(suyas[i], huecos[i]):
			_llevar_grupo(e, p)
			return
	e.puesto = p
	for i in suyas.size():
		suyas[i].puesto = huecos[i]
	_andar(e)

## Se activan todas, tambien las que ya estan en su puesto: asi se apartan para dejar pasar.
func _andar(e: Escuadron) -> void:
	for u: Unidad in _unidades.get_children():
		u.activa = true
		u.prisa = PRISA
	for u in _tropas_de(e):
		u.ordenar(Unidad.Orden.AUTOMATICA)

## Entre oleadas, quien ha llegado a su puesto se gira hacia donde defiende su escuadron.
func _mirar_al_frente(delta: float) -> void:
	if ui.fin:
		return
	for u: Unidad in _unidades.get_children():
		if u.activa and u.vida > 0 and u._sitio.is_finite() and u.mov.hacia == Vector2.ZERO and _grupo_de(u):
			u.rotation = rotate_toward(u.rotation, _grupo_de(u).giro, Movimiento.VELOCIDAD_GIRO * delta)

## Pone un escuadron en un puesto entre oleadas: sus tropas aparecen ya alli.
func _llevar_grupo(e: Escuadron, p: Vector2) -> void:
	e.puesto = p
	for u: Unidad in _unidades.get_children():
		if _grupo_de(u) == e:
			_unidades.remove_child(u)
			u.queue_free()
	if e.heroe:
		cartas._crear_heroe(e.heroe)
		return
	for j: int in ui.CANTIDADES[e.campamento.indice]:
		_sacar_tropa(e, j)

## El grupo al que se manda al elegir a esta unidad: su escuadron, el heroe solo o, si es un lobo de Ruk, el de Ruk.
func _grupo_de(u: Unidad) -> Escuadron:
	if u.has_meta("escuadron"):
		return u.get_meta("escuadron")
	if u.has_meta("invocado"):
		return cartas.heroes.get("ruk")
	return u.get_meta("heroe") if u.has_meta("heroe") else null

## Si lleva el aro de lo elegido.
func _elegida(u: Unidad) -> bool:
	return _ordenes.seleccion.has(_grupo_de(u)) if u.datos.aliado and _grupo_de(u) else is_same(u, ui.mirado)

## Lo que se ve de una unidad o de un edificio, para pulsarlo o rodearlo con el recuadro.
func _cuerpo(u: Unidad) -> Rect2:
	return Rect2(u.position - Vector2.ONE * u.datos.radio, Vector2.ONE * u.datos.radio * 2)

func _radio_de(e: Escuadron) -> float:
	return Unidad.TIPOS[ui.TIPOS[e.campamento.indice]].radio if e.heroe.is_empty() else 20.0

## Donde pisa cada uno del grupo si su centro esta en p.
func _huecos(e: Escuadron, p: Vector2, giro: float) -> Array[Vector2]:
	var puntos: Array[Vector2] = []
	if not e.heroe.is_empty():
		puntos.append(p)
		return puntos
	for sitio in _forma_de(e):
		puntos.append(p + sitio.rotated(giro))
	return puntos

## El sitio de cada tropa desde el puesto, mirando a la derecha: la formacion que lleva con otros o la suya.
func _forma_de(e: Escuadron) -> Array[Vector2]:
	if not e.forma.is_empty():
		return e.forma
	var cuantas: int = ui.CANTIDADES[e.campamento.indice]
	var suyas := Formaciones.de_uno(cuantas)
	var cual: String = e.formacion if e.formacion in suyas else suyas[0] if suyas else ""
	return Formaciones.solo(cual, cuantas, _radio_de(e))

## Donde se ve en pantalla un punto del mapa. Cambia en los mapas con sitios altos.
func _visto(p: Vector2) -> Vector2:
	return p

func _dibujar_zona() -> void:
	if ui.activa or ui.fin:
		return
	if ui.edificio:
		suelo.draw_rect(_huella_de(ui.edificio, true).grow(3), Color("ffdc82"), false, 2)
	if construccion:
		construccion.dibujar()
		return
	# El campamento que se senala en el menu, en su sitio.
	var senalado: Variant = menu.senalado()
	var destino := _sitio_menu
	if not menu.visible:
		destino = _sitio_en(_punto_raton()) if _raton_en_mapa() else -1
	for n in sitios.size():
		if not _sitio_libre(n):
			continue
		var centro := _visto(claro + sitios[n])
		var elegido := n == destino
		var color := Color("ffdb68") if elegido else Color("e4c594a0")
		if elegido:
			suelo.draw_circle(centro, radio_sitio + 7, Color("ffbf363d"))
		suelo.draw_circle(centro, radio_sitio, Color("382419aa"))
		suelo.draw_circle(centro, radio_sitio, color, false, 3 if elegido else 1)
		if elegido and (senalado is int or senalado is String and senalado in ["lena", "trampero", "trueque"]):
			_dibujar_previa(centro, senalado)
		else:
			suelo.draw_line(centro - Vector2(6,0), centro + Vector2(6,0), color, 3)
			suelo.draw_line(centro - Vector2(0,6), centro + Vector2(0,6), color, 3)

## El campamento que se va a construir, en su sitio.
func _dibujar_previa(centro: Vector2, i: Variant) -> void:
	ui.dibujar_tienda(suelo, centro, i)

func empezar() -> void:
	if cartas.eleccion.visible or cartas.apuntando != "":
		return
	if ui.fin:
		get_tree().reload_current_scene()
		return
	if ui.activa:
		return
	_cerrar_menu()
	if obras:
		obras.dejar()
	_preparar_oleada()
	_apuntar_oleada()
	_lanzar()
	_anunciar("inicio")

func _preparar_oleada() -> void:
	var oleada: Array = OLEADAS[ui.ronda - 1]
	for i: int in oleada[0] + oleada[1]:
		# Los triceratops van detras.
		_llegar("triceratops" if i >= oleada[0] else "velocirraptor", i, oleada[2])
	if ui.ronda == 15:
		_llegar_jefa()

## desde: la primera unidad que llega con esta oleada, si se ha adelantado y se junta con la anterior.
func _apuntar_oleada(desde := 0) -> void:
	var datos := {"ronda": ui.ronda, "raptores": 0, "pterodactilos": 0, "gallimimus": 0, "anquilosaurios": 0, "paquicefalosaurios": 0, "triceratops": 0, "caminos": {}, "jefe": "", "tribu": [], "heroes": cartas.heroes.keys(), "bajas": 0, "superada": false}
	for u: Unidad in _unidades.get_children().slice(desde):
		if u.datos.aliado:
			continue
		if u.has_meta("nombre"):
			datos.jefe = u.get_meta("nombre")
		else:
			datos["pterodactilos" if u.volador else "gallimimus" if u.datos.get("variante", "") == "veloz" else "anquilosaurios" if u.datos.get("variante", "") == "acorazado" else "paquicefalosaurios" if u.datos.get("variante", "") == "demoledor" else "triceratops" if u.tipo == "triceratops" else "raptores"] += 1
		datos.caminos[u.get_meta("ruta", -1)] = true
	for e: Escuadron in _escuadrones():
		if e.desplegado():
			datos.tribu.append(e.campamento.indice)
	Relato.empezar_oleada(datos, desde > 0)

func _elegir_nivel() -> void:
	Niveles.eligiendo = true
	Transicion.ir(get_tree(), "res://juego/menu.tscn")

## Donde se abre la luz al entrar: en la gran hoguera.
func foco() -> Vector2:
	return get_canvas_transform() * _visto(claro)

func _llegar_jefa() -> void:
	var ruta: Array[Vector2] = []
	ruta.assign(rutas[1])
	jefa = _enemigo("velocirraptor", ruta[0], ruta)
	jefa.set_meta("ruta",1)
	jefa.datos = jefa.datos.duplicate()
	jefa.datos.vida = roundi(2000 * nivel.vida)
	jefa.vida = jefa.datos.vida
	jefa.datos.radio = 23.0
	jefa.scale = Vector2.ONE * 1.5
	jefa.self_modulate = Color("ff856b")
	jefa.set_meta("nombre","Matriarca raptor")
	jefa.set_meta("retrato",ui.FILA_MATRIARCA)
	llamada = 10.0

## El dinosaurio numero i de una oleada, repartido en filas entre los caminos por los que llega.
func _llegar(tipo: String, i: int, caminos: Array) -> void:
	var ruta: Array[Vector2] = []
	ruta.assign(rutas[caminos[i % caminos.size()]])
	var salida: Vector2 = ruta.pop_front()
	var fuera := ruta[0].direction_to(salida)
	var fila: int = i / caminos.size()
	var donde := salida + fuera * fila * 28 + fuera.orthogonal() * (fila % 3 - 1) * 10
	_enemigo(tipo, donde, ruta).set_meta("ruta", caminos[i % caminos.size()])


func _lanzar() -> void:
	hoguera.activa = true
	hoguera._espera = 0.0
	for u: Unidad in _unidades.get_children():
		u.activa = true
		u.prisa = PRISA_COMBATE if u.datos.aliado else 1.0
		if u.datos.aliado and u.tipo != Unidad.GUARDIAN:
			u.rotation = claro.angle_to_point(u.position)
	_armar_torretas(true)
	ui.activa = true
	suelo.queue_redraw()
	Engine.time_scale = ui.velocidad
	ui.actualizar("¡Atacan los dinosaurios!")


func _armar_torretas(si: bool) -> void:
	for e: Edificio in edificios.get_children():
		if e.tipo == "torreta":
			e.activa = si
			e._espera = 0.0

func _terminar(texto: String) -> void:
	hoguera.activa = false
	_armar_torretas(false)
	Engine.time_scale = 1.0
	if ui.activa and not ensayo:
		_contar_bajas()
	ensayo = false
	ui.activa = false
	cartas.finalizar()
	if ui.fin:
		# El campo se queda como estaba hasta que lo cuente la pared.
		for u: Unidad in _unidades.get_children():
			u.activa = false
	else:
		_colocar_aliados.call_deferred()
	ui.actualizar.call_deferred(texto)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

## Un escuadron que cae entero hay que volver a comprarlo; si queda alguien, se repone gratis.
func _contar_bajas() -> void:
	var vivos := {}
	var bajas := 0
	for u: Unidad in _unidades.get_children():
		if u.vida > 0 and u.has_meta("escuadron"):
			vivos[u.get_meta("escuadron")] = vivos.get(u.get_meta("escuadron"), 0) + 1
	for e: Escuadron in _escuadrones():
		if e.desplegado():
			bajas += maxi(0, ui.CANTIDADES[e.campamento.indice] - vivos.get(e, 0))
	Relato.acabar_oleada(hoguera.vida > 0, bajas)
	for e: Escuadron in _escuadrones():
		if e.desplegado() and not vivos.has(e):
			e.caido = true
			e.experiencia = floori(e.experiencia * 0.25) if cartas.tiene("espiritu") else 0

## Cuenta a la interfaz que campamentos siguen en pie y que escuadrones tienen.
func _actualizar_poblado() -> void:
	ui.escuadrones = _escuadrones()
	ui.construidos.clear()
	for e: Edificio in edificios.get_children():
		if e.tipo == "campamento" and e.vida > 0:
			ui.construidos[e.indice] = e

## Los escuadrones de todos los campamentos en pie.
func _escuadrones() -> Array[Escuadron]:
	var todos: Array[Escuadron] = []
	for e: Edificio in edificios.get_children():
		if e.vida > 0:
			todos.append_array(e.escuadrones)
	return todos

## Entre oleadas las tropas vuelven a su puesto, curadas, y los campamentos se reparan. La hoguera no.
func _colocar_aliados() -> void:
	for u in _unidades.get_children():
		_unidades.remove_child(u)
		u.queue_free()
	for e: Edificio in edificios.get_children():
		if e == hoguera:
			continue
		if e.vida > 0:
			e.vida = e.datos.vida
		else:
			edificios.remove_child(e)
			e.queue_free()
	for e in _escuadrones():
		if e.desplegado():
			for j: int in ui.CANTIDADES[e.campamento.indice]:
				_sacar_tropa(e, j)
	cartas.recrear_heroes()
	_actualizar_poblado()

## Rehace las tropas entre oleadas, con sus mejoras nuevas, sin que cambien de sitio aunque vayan de camino.
func _renovar_aliados() -> void:
	var antes := {}
	var andando := false
	for e: Escuadron in _escuadrones() + cartas.heroes.values():
		antes[e] = _tropas_de(e).map(func(u: Unidad) -> Array: return [u.position, u.rotation])
	for u: Unidad in _unidades.get_children():
		andando = andando or u.activa
	_colocar_aliados()
	for e: Escuadron in antes:
		var suyas := _tropas_de(e)
		if suyas.size() == antes[e].size():
			for i in suyas.size():
				suyas[i].position = antes[e][i][0]
				suyas[i].rotation = antes[e][i][1]
	if andando:
		for u: Unidad in _unidades.get_children():
			u.activa = true
			u.prisa = PRISA


func _sacar_tropa(e: Escuadron, j: int) -> void:
	_crear_tropa(e, _huecos(e, e.puesto, e.giro)[j])

func _crear_tropa(e: Escuadron, punto: Vector2) -> Unidad:
	var i := e.campamento.indice
	var u := Unidad.crear(ui.TIPOS[i], punto)
	e.campamento.mejorar_tropa(u)
	cartas.bonificar(u)
	u.set_meta("escuadron", e)
	u.datos.vida_base = u.datos.vida
	u.datos.dano_base = u.datos.dano
	e.ascenso.connect(u.aplicar_rango)
	_unidades.add_child(u)
	u.rotation = e.giro      # al entrar en la escena, todas miran a la derecha
	u.aplicar_rango()
	u.ascendida.connect(celebrar.bind(u))      # despues: aparecer ya ascendida no se celebra
	return u

## Tambien lo usan los heroes.
func celebrar(u: Unidad) -> void:
	Ascenso.mostrar(u, _vidas, _pies, _alto(u))

func _pies(u: Unidad) -> Vector2:
	return u.position

func _alto(u: Unidad) -> float:
	return u.datos.radio


func _enemigo(tipo: String, donde: Vector2, ruta: Array[Vector2], aspecto := "") -> Unidad:
	var u := Unidad.crear(tipo, donde)
	# El nivel elige el dibujo al entrar la unidad en la escena.
	if not aspecto.is_empty():
		u.set_meta("aspecto", aspecto)
	u.ruta = ruta.duplicate()
	if nivel.vida != 1.0:
		u.datos = u.datos.duplicate()
		u.datos.vida = roundi(u.datos.vida * nivel.vida)
		u.vida = u.datos.vida
	_unidades.add_child(u)
	return u


func _dibujar_vidas() -> void:
	_ordenes.dibujar(_vidas)
	# Un aro alrededor de lo elegido.
	for u: Unidad in _unidades.get_children():
		if u.vida > 0 and _elegida(u):
			_vidas.draw_arc(u.position, u.datos.radio + 2, 0, TAU, 24, Color("9dff8a") if u.datos.aliado else Color("ff7a5c"), 1.5)
	for u: Unidad in _unidades.get_children() + edificios.get_children():
		# La vida de la hoguera se ve siempre: si se apaga, se pierde.
		if u != hoguera and (u.vida <= 0 or u.vida >= u.datos.vida):
			continue
		var ancho: float = u.datos.radio * 1.4
		var esquina := u.position + Vector2(-ancho / 2, -u.datos.radio - 8)
		_vidas.draw_rect(Rect2(esquina - Vector2.ONE, Vector2(ancho + 2, 4)), Color("1d1520"))
		_vidas.draw_rect(Rect2(esquina, Vector2(ancho * maxf(0, u.vida) / u.datos.vida, 2)), Color("7fd15a") if u.datos.aliado else Color("e0533d"))
	if ui.activa or ui.fin:
		return
	# Flechas rojas: por donde llegara la siguiente oleada.
	for i: int in OLEADAS[ui.ronda - 1][2]:
		var ruta: Array = rutas[i]
		var borde: Vector2 = ruta[5]
		var hacia := borde.direction_to(ruta[7])
		var lado := hacia.orthogonal() * 8
		_vidas.draw_colored_polygon([borde + hacia * 32, borde + lado, borde - lado], Color("e0533d"))
